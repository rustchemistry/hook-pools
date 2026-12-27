// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {HookTest} from "./utils/HookTest.sol";
import {DirectionalFeeHook} from "../src/hooks/DirectionalFeeHook.sol";
import {IDirectionalFeeHook} from "../src/interfaces/IDirectionalFeeHook.sol";

contract DirectionalFeeHookTest is HookTest {
    using PoolIdLibrary for PoolKey;

    DirectionalFeeHook hook;
    PoolId id;

    function setUp() public override {
        super.setUp();
        uint160 flags = Hooks.BEFORE_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG;
        hook = DirectionalFeeHook(deployHook("DirectionalFeeHook.sol", abi.encode(manager), flags));
        key = newPool(address(hook), true);
        id = key.toId();
    }

    function test_defaults() public view {
        (uint24 a, uint24 b) = hook.fees(id);
        assertEq(a, 3_000);
        assertEq(b, 3_000);
    }

    function test_higherFeeOneWay() public {
        hook.setFees(id, 50_000, 100);
        int128 sell = swap(key, true, -1e15, ZERO_BYTES).amount1();
        int128 buy = swap(key, false, -1e15, ZERO_BYTES).amount0();
        assertLt(sell, buy);
    }

    function test_feeIsCapped() public {
        vm.expectRevert(abi.encodeWithSelector(IDirectionalFeeHook.FeeTooHigh.selector, 50_001));
        hook.setFees(id, 50_001, 0);
    }
}
