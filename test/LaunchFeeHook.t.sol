// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {HookTest} from "./utils/HookTest.sol";
import {LaunchFeeHook} from "../src/hooks/LaunchFeeHook.sol";

contract LaunchFeeHookTest is HookTest {
    using PoolIdLibrary for PoolKey;

    LaunchFeeHook hook;
    PoolId id;

    function setUp() public override {
        super.setUp();
        uint160 flags = Hooks.BEFORE_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG;
        bytes memory args = abi.encode(manager, uint24(100_000), uint24(3_000), uint256(1 hours));
        hook = LaunchFeeHook(deployHook("LaunchFeeHook.sol", args, flags));
        key = newPool(address(hook), true);
        id = key.toId();
    }

    function test_feeDecays() public {
        assertEq(hook.currentFee(id), 100_000);
        skip(30 minutes);
        assertEq(hook.currentFee(id), 51_500);
        skip(30 minutes);
        assertEq(hook.currentFee(id), 3_000);
        skip(365 days);
        assertEq(hook.currentFee(id), 3_000);
    }

    function test_earlySwapGetsLess() public {
        int128 early = swap(key, true, -1e15, ZERO_BYTES).amount1();
        skip(2 hours);
        int128 late = swap(key, true, -1e15, ZERO_BYTES).amount1();
        assertLt(early, late);
    }
}
