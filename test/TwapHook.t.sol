// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {HookTest} from "./utils/HookTest.sol";
import {TwapHook} from "../src/hooks/TwapHook.sol";
import {Observations} from "../src/libraries/Observations.sol";

contract TwapHookTest is HookTest {
    using PoolIdLibrary for PoolKey;

    TwapHook hook;
    PoolId id;

    function setUp() public override {
        super.setUp();
        vm.warp(1_000_000);
        uint160 flags = Hooks.AFTER_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG;
        hook = TwapHook(deployHook("TwapHook.sol", abi.encode(manager), flags));
        key = newPool(address(hook), false);
        id = key.toId();
    }

    function test_flatPriceAveragesZero() public {
        skip(1 hours);
        assertEq(hook.consult(id, 1 hours), 0);
    }

    function test_averageFollowsTheMove() public {
        skip(100);
        swap(key, true, -1e16, ZERO_BYTES); // price moves down
        skip(100);
        int24 recent = hook.consult(id, 100);
        int24 whole = hook.consult(id, 200);
        assertLt(recent, 0);
        assertGt(whole, recent);
    }

    function test_oneObservationPerBlock() public {
        skip(10);
        swap(key, true, -1e15, ZERO_BYTES);
        swap(key, true, -1e15, ZERO_BYTES);
        assertEq(hook.observationCount(id), 2);
    }

    function test_windowOlderThanHistoryReverts() public {
        skip(10);
        vm.expectRevert(Observations.TooOld.selector);
        hook.consult(id, 11);
    }
}
