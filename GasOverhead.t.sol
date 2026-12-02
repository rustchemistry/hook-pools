// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test, console2} from "forge-std/Test.sol";
import {Deployers} from "@uniswap/v4-core/test/utils/Deployers.sol";
import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {LPFeeLibrary} from "v4-core/libraries/LPFeeLibrary.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {Currency} from "v4-core/types/Currency.sol";
import {HookMiner} from "v4-periphery-test/shared/HookMiner.sol";
import {OracleGuardHook} from "../src/hooks/OracleGuardHook.sol";
import {OracleRegistry} from "../src/oracle/OracleRegistry.sol";
import {SessionRegistry} from "../src/sessions/SessionRegistry.sol";
import {MockAggregator} from "./mocks/MockAggregator.sol";

/// Rough swap gas: same swap in a plain pool vs a guarded pool. Uses mock feeds,
/// so real Chainlink reads (proxy + aggregator) will cost more than this.
contract GasOverheadTest is Test, Deployers {
    function test_gasOverhead() public {
        vm.warp(1_800_000_000);
        deployFreshManagerAndRouters();
        deployMintAndApprove2Currencies();

        OracleRegistry reg = new OracleRegistry(address(this));
        SessionRegistry ses = new SessionRegistry(address(this));
        MockAggregator f0 = new MockAggregator(8);
        MockAggregator f1 = new MockAggregator(8);
        f0.set(1e8, block.timestamp);
        f1.set(1e8, block.timestamp);
        reg.setFeed(Currency.unwrap(currency0), f0, 3_900);
        reg.setFeed(Currency.unwrap(currency1), f1, 3_900);

        uint160 flags = uint160(Hooks.BEFORE_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG | Hooks.AFTER_SWAP_FLAG);
        bytes memory args = abi.encode(address(manager), address(reg), address(ses), uint256(120), uint24(500), uint24(5_000), uint24(10_000), uint24(20_000), uint256(50));
        (, bytes32 salt) = HookMiner.find(address(this), flags, type(OracleGuardHook).creationCode, args);
        OracleGuardHook hook = new OracleGuardHook{salt: salt}(IPoolManager(address(manager)), reg, ses, 120, 500, 5_000, 10_000, 20_000, 50);

        (PoolKey memory plain,) =
            initPoolAndAddLiquidity(currency0, currency1, IHooks(address(0)), 3000, SQRT_PRICE_1_1);
        (PoolKey memory guarded,) = initPoolAndAddLiquidity(
            currency0, currency1, IHooks(address(hook)), LPFeeLibrary.DYNAMIC_FEE_FLAG, SQRT_PRICE_1_1
        );

        // warm both pools once so we compare steady-state swaps
        swap(plain, true, -1e14, ZERO_BYTES);
        swap(guarded, true, -1e14, ZERO_BYTES);

        uint256 g = gasleft();
        swap(plain, true, -1e15, ZERO_BYTES);
        uint256 plainGas = g - gasleft();
        g = gasleft();
        swap(guarded, true, -1e15, ZERO_BYTES);
        uint256 guardedGas = g - gasleft();

        console2.log("plain swap gas:  ", plainGas);
        console2.log("guarded swap gas:", guardedGas);
        console2.log("overhead:        ", guardedGas - plainGas);
    }
}
