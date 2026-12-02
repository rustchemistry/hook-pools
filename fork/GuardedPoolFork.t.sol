// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test, Vm, console2} from "forge-std/Test.sol";
import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {LPFeeLibrary} from "v4-core/libraries/LPFeeLibrary.sol";
import {TickMath} from "v4-core/libraries/TickMath.sol";
import {StateLibrary} from "v4-core/libraries/StateLibrary.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {Currency} from "v4-core/types/Currency.sol";
import {SwapParams} from "v4-core/types/PoolOperation.sol";
import {PoolSwapTest} from "v4-core/test/PoolSwapTest.sol";
import {HookMiner} from "v4-periphery-test/shared/HookMiner.sol";
import {OracleGuardHook} from "../../src/hooks/OracleGuardHook.sol";
import {OracleRegistry, IAggregatorV3} from "../../src/oracle/OracleRegistry.sol";
import {SessionRegistry} from "../../src/sessions/SessionRegistry.sol";
import {PoolSetup, IPositionManagerMin} from "../../script/lib/PoolSetup.sol";

interface IERC20 {
    function approve(address, uint256) external returns (bool);
    function balanceOf(address) external view returns (uint256);
}

/// Everything real except the hook and registries: Uniswap v4 PoolManager + PositionManager,
/// Permit2, Chainlink ETH/USD and USDC/USD, mainnet USDC and WETH.
/// Runs only with ETH_RPC_URL set.
contract GuardedPoolForkTest is Test {
    using PoolIdLibrary for PoolKey;
    using StateLibrary for IPoolManager;

    IPoolManager constant MANAGER = IPoolManager(0x000000000004444c5dc75cB358380D2e3dE08A90);
    IPositionManagerMin constant POSM = IPositionManagerMin(0xbD216513d74C8cf14cf4747E6AaA6420FF64ee9e);
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant ETH_USD = 0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419;
    address constant USDC_USD = 0x8fFfFfd4AfB6115b954Bd326cbe7B4BA576818f6;

    OracleGuardHook hook;
    PoolSwapTest router;

    function test_fork_createGuardedPoolAddLiquidityAndSwap() public {
        string memory rpc = vm.envOr("ETH_RPC_URL", string(""));
        if (bytes(rpc).length == 0) {
            vm.skip(true);
            return;
        }
        vm.createSelectFork(rpc);
        console2.log("fork block", block.number);

        // --- deploy the guard
        OracleRegistry reg = new OracleRegistry(address(this));
        reg.setFeed(WETH, IAggregatorV3(ETH_USD), 3_900); // ~1h heartbeat
        reg.setFeed(USDC, IAggregatorV3(USDC_USD), 90_000); // ~24h heartbeat
        SessionRegistry ses = new SessionRegistry(address(this));
        uint160 flags = uint160(Hooks.BEFORE_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG | Hooks.AFTER_SWAP_FLAG);
        bytes memory args = abi.encode(MANAGER, reg, ses, uint256(120), uint24(500), uint24(5_000), uint24(10_000), uint24(20_000), uint256(50));
        (, bytes32 salt) = HookMiner.find(address(this), flags, type(OracleGuardHook).creationCode, args);
        hook = new OracleGuardHook{salt: salt}(MANAGER, reg, ses, 120, 500, 5_000, 10_000, 20_000, 50);

        // --- USDC/WETH guarded pool, created at the Chainlink price
        PoolKey memory key = PoolKey(
            Currency.wrap(USDC), Currency.wrap(WETH), LPFeeLibrary.DYNAMIC_FEE_FLAG, 10, IHooks(address(hook))
        );
        uint160 sqrtPrice = hook.oracleSqrtPriceX96(key);

        // a start price 2% off the oracle is refused
        vm.expectRevert();
        MANAGER.initialize(key, uint160(uint256(sqrtPrice) * 101 / 100));

        MANAGER.initialize(key, sqrtPrice);
        assertEq(hook.deviationBps(key), 0, "starts at the oracle price");
        console2.log("ETH/USD from Chainlink (8 dec):", reg.priceUsd(WETH) / 1e10);

        // --- first liquidity: 100k USDC + 40 WETH, about +-5% around the price
        deal(USDC, address(this), 100_000e6);
        deal(WETH, address(this), 40e18);
        PoolSetup.approveForPositionManager(key.currency0, address(POSM));
        PoolSetup.approveForPositionManager(key.currency1, address(POSM));
        (uint256 id, uint128 liq, int24 lower, int24 upper) =
            PoolSetup.mintAround(POSM, key, sqrtPrice, 500, 100_000e6, 40e18, address(this));
        assertGt(liq, 0);
        assertEq(MANAGER.getLiquidity(key.toId()), liq, "pool holds exactly our liquidity");
        console2.log("position id:", id);
        console2.log("USDC used:", 100_000e6 - IERC20(USDC).balanceOf(address(this)));
        console2.log("WETH used (1e18):", 40e18 - IERC20(WETH).balanceOf(address(this)));
        console2.log("tick lower:", lower);
        console2.log("tick upper:", upper);

        // --- a plain pool with the same liquidity, for the gas comparison
        PoolKey memory plain = PoolKey(Currency.wrap(USDC), Currency.wrap(WETH), 499, 10, IHooks(address(0)));
        MANAGER.initialize(plain, sqrtPrice);
        deal(USDC, address(this), 200_000e6);
        deal(WETH, address(this), 80e18);
        PoolSetup.mintAround(POSM, plain, sqrtPrice, 500, 100_000e6, 40e18, address(this));

        // --- swaps: 1,000 USDC -> WETH in each pool (second swap of each, so both are warm)
        router = new PoolSwapTest(MANAGER);
        IERC20(USDC).approve(address(router), type(uint256).max);
        IERC20(WETH).approve(address(router), type(uint256).max);
        _swap(plain, 1_000e6);
        _swap(key, 1_000e6);

        vm.recordLogs();
        uint256 g = gasleft();
        _swap(plain, 1_000e6);
        uint256 plainGas = g - gasleft();
        g = gasleft();
        _swap(key, 1_000e6);
        uint256 guardedGas = g - gasleft();

        console2.log("deviation after swaps (bps):", hook.deviationBps(key));
        console2.log("plain swap gas:  ", plainGas);
        console2.log("guarded swap gas:", guardedGas);
        console2.log("overhead:        ", guardedGas - plainGas);
    }

    function _swap(PoolKey memory k, uint256 usdcIn) private {
        router.swap(
            k,
            SwapParams({zeroForOne: true, amountSpecified: -int256(usdcIn), sqrtPriceLimitX96: TickMath.MIN_SQRT_PRICE + 1}),
            PoolSwapTest.TestSettings(false, false),
            ""
        );
    }

    function onERC721Received(address, address, uint256, bytes calldata) external pure returns (bytes4) {
        return this.onERC721Received.selector;
    }
}
