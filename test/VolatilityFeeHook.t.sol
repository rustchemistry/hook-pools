// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {HookTest} from "./utils/HookTest.sol";
import {VolatilityFeeHook} from "../src/hooks/VolatilityFeeHook.sol";

contract VolatilityFeeHookTest is HookTest {
    using PoolIdLibrary for PoolKey;

    VolatilityFeeHook hook;
    PoolId id;

    function setUp() public override {
        super.setUp();
        uint160 flags = Hooks.BEFORE_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG;
        hook = VolatilityFeeHook(deployHook("VolatilityFeeHook.sol", abi.encode(manager), flags));
        key = newPool(address(hook), true);
        id = key.toId();
        vm.roll(100);
    }

    function test_firstSwapOfBlockPaysBase() public view {
        assertEq(hook.currentFee(id), hook.BASE_FEE());
    }

    function test_feeRisesAfterAMoveAndResetsNextBlock() public {
        swap(key, true, -1e16, ZERO_BYTES);
        assertGt(hook.currentFee(id), hook.BASE_FEE());
        vm.roll(101);
        assertEq(hook.currentFee(id), hook.BASE_FEE());
    }
}
