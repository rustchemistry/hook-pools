// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Hooks} from "v4-core/libraries/Hooks.sol";
import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {HookDeployer} from "./base/HookDeployer.sol";
import {LaunchFeeHook} from "../src/hooks/LaunchFeeHook.sol";

/// Env: POOL_MANAGER, START_FEE, END_FEE, DURATION
contract DeployLaunchFeeHook is HookDeployer {
    function run() external returns (address) {
        bytes memory args = abi.encode(
            IPoolManager(vm.envAddress("POOL_MANAGER")),
            uint24(vm.envUint("START_FEE")),
            uint24(vm.envUint("END_FEE")),
            vm.envUint("DURATION")
        );
        uint160 flags = uint160(Hooks.BEFORE_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG);
        return _deploy(flags, type(LaunchFeeHook).creationCode, args);
    }
}
