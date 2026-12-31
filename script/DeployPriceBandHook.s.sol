// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Hooks} from "v4-core/libraries/Hooks.sol";
import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {HookDeployer} from "./base/HookDeployer.sol";
import {PriceBandHook} from "../src/hooks/PriceBandHook.sol";

/// Env: POOL_MANAGER, MAX_TICKS
contract DeployPriceBandHook is HookDeployer {
    function run() external returns (address) {
        bytes memory args = abi.encode(IPoolManager(vm.envAddress("POOL_MANAGER")), vm.envUint("MAX_TICKS"));
        uint160 flags = uint160(Hooks.BEFORE_SWAP_FLAG | Hooks.AFTER_SWAP_FLAG);
        return _deploy(flags, type(PriceBandHook).creationCode, args);
    }
}
