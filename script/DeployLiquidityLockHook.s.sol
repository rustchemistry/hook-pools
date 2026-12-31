// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Hooks} from "v4-core/libraries/Hooks.sol";
import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {HookDeployer} from "./base/HookDeployer.sol";
import {LiquidityLockHook} from "../src/hooks/LiquidityLockHook.sol";

/// Env: POOL_MANAGER, LOCK_PERIOD
contract DeployLiquidityLockHook is HookDeployer {
    function run() external returns (address) {
        bytes memory args = abi.encode(IPoolManager(vm.envAddress("POOL_MANAGER")), vm.envUint("LOCK_PERIOD"));
        uint160 flags = uint160(Hooks.AFTER_ADD_LIQUIDITY_FLAG | Hooks.BEFORE_REMOVE_LIQUIDITY_FLAG);
        return _deploy(flags, type(LiquidityLockHook).creationCode, args);
    }
}
