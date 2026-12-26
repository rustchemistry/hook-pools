// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {HookTest} from "./utils/HookTest.sol";
import {RouterGateHook} from "../src/hooks/RouterGateHook.sol";
import {IRouterGateHook} from "../src/interfaces/IRouterGateHook.sol";

contract RouterGateHookTest is HookTest {
    using PoolIdLibrary for PoolKey;

    RouterGateHook hook;
    PoolId id;

    function setUp() public override {
        super.setUp();
        uint160 flags = Hooks.BEFORE_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG;
        hook = RouterGateHook(deployHook("RouterGateHook.sol", abi.encode(manager), flags));
        key = newPool(address(hook), false);
        id = key.toId();
    }

    function test_unknownRouterIsBlocked() public {
        expectHookRevert(
            address(hook),
            IHooks.beforeSwap.selector,
            abi.encodeWithSelector(IRouterGateHook.RouterNotAllowed.selector, address(swapRouter))
        );
        swap(key, true, -1e15, ZERO_BYTES);
    }

    function test_approvedRouterSwaps() public {
        hook.setRouter(id, address(swapRouter), true);
        swap(key, true, -1e15, ZERO_BYTES);
    }
}
