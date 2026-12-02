// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Script, console2} from "forge-std/Script.sol";
import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {LPFeeLibrary} from "v4-core/libraries/LPFeeLibrary.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {Currency} from "v4-core/types/Currency.sol";
import {OracleGuardHook} from "../src/hooks/OracleGuardHook.sol";
import {PoolSetup, IPositionManagerMin} from "./lib/PoolSetup.sol";

/// forge script script/CreateGuardedPool.s.sol --rpc-url $RPC_URL --broadcast
/// Creates a guarded pool at the oracle price and adds the first liquidity around it.
/// Needs POOL_MANAGER, POSITION_MANAGER, HOOK, TOKEN0, TOKEN1 (TOKEN0 < TOKEN1), TICK_SPACING,
/// AMOUNT0, AMOUNT1 (raw units) and RANGE_TICKS. Not run against a live chain yet.
contract CreateGuardedPool is Script {
    function run() external {
        IPoolManager manager = IPoolManager(vm.envAddress("POOL_MANAGER"));
        IPositionManagerMin posm = IPositionManagerMin(vm.envAddress("POSITION_MANAGER"));
        OracleGuardHook hook = OracleGuardHook(vm.envAddress("HOOK"));
        address t0 = vm.envAddress("TOKEN0");
        address t1 = vm.envAddress("TOKEN1");
        require(t0 < t1, "TOKEN0 must sort before TOKEN1");

        PoolKey memory key = PoolKey({
            currency0: Currency.wrap(t0),
            currency1: Currency.wrap(t1),
            fee: LPFeeLibrary.DYNAMIC_FEE_FLAG,
            tickSpacing: int24(int256(vm.envUint("TICK_SPACING"))),
            hooks: IHooks(address(hook))
        });
        // Start exactly at the oracle price; the hook refuses anything outside its band anyway.
        uint160 sqrtPrice = hook.oracleSqrtPriceX96(key);

        vm.startBroadcast();
        manager.initialize(key, sqrtPrice);
        PoolSetup.approveForPositionManager(key.currency0, address(posm));
        PoolSetup.approveForPositionManager(key.currency1, address(posm));
        (uint256 id, uint128 liq, int24 lower, int24 upper) = PoolSetup.mintAround(
            posm,
            key,
            sqrtPrice,
            int24(int256(vm.envUint("RANGE_TICKS"))),
            vm.envUint("AMOUNT0"),
            vm.envUint("AMOUNT1"),
            msg.sender
        );
        vm.stopBroadcast();

        console2.log("position id", id);
        console2.log("liquidity", liq);
        console2.log("tick lower", lower);
        console2.log("tick upper", upper);
    }
}
