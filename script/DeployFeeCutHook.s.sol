// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Hooks} from "v4-core/libraries/Hooks.sol";
import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {HookDeployer} from "./base/HookDeployer.sol";
import {FeeCutHook} from "../src/hooks/FeeCutHook.sol";

/// Env: POOL_MANAGER, TREASURY, FEE_BPS
contract DeployFeeCutHook is HookDeployer {
    function run() external returns (address) {
        bytes memory args =
            abi.encode(IPoolManager(vm.envAddress("POOL_MANAGER")), vm.envAddress("TREASURY"), vm.envUint("FEE_BPS"));
        uint160 flags = uint160(Hooks.AFTER_SWAP_FLAG | Hooks.AFTER_SWAP_RETURNS_DELTA_FLAG);
        return _deploy(flags, type(FeeCutHook).creationCode, args);
    }
}
