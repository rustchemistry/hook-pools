// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {HookTest} from "./utils/HookTest.sol";
import {PausableHook} from "../src/hooks/PausableHook.sol";
import {IPausableHook} from "../src/interfaces/IPausableHook.sol";

contract PausableHookTest is HookTest {
    using PoolIdLibrary for PoolKey;

    PausableHook hook;
    PoolId id;

    function setUp() public override {
        super.setUp();
        uint160 flags = Hooks.BEFORE_INITIALIZE_FLAG | Hooks.BEFORE_ADD_LIQUIDITY_FLAG | Hooks.BEFORE_SWAP_FLAG;
        hook = PausableHook(deployHook("PausableHook.sol", abi.encode(manager), flags));
        key = newPool(address(hook), false);
        id = key.toId();
    }

    function test_pauseStopsSwaps() public {
        hook.setPaused(id, true);
        expectHookRevert(
            address(hook), IHooks.beforeSwap.selector, abi.encodeWithSelector(IPausableHook.PoolPaused.selector)
        );
        swap(key, true, -1e15, ZERO_BYTES);
    }

    function test_removalWorksWhilePaused() public {
        hook.setPaused(id, true);
        modifyLiquidityRouter.modifyLiquidity(key, REMOVE_LIQUIDITY_PARAMS, ZERO_BYTES);
    }

    function test_unpauseResumes() public {
        hook.setPaused(id, true);
        hook.setPaused(id, false);
        swap(key, true, -1e15, ZERO_BYTES);
    }
}
