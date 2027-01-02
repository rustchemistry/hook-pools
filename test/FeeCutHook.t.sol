// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {HookTest} from "./utils/HookTest.sol";
import {FeeCutHook} from "../src/hooks/FeeCutHook.sol";
import {Currency} from "v4-core/types/Currency.sol";

contract FeeCutHookTest is HookTest {
    FeeCutHook hook;
    address treasury = address(0x7EA5);

    function setUp() public override {
        super.setUp();
        uint160 flags = Hooks.AFTER_SWAP_FLAG | Hooks.AFTER_SWAP_RETURNS_DELTA_FLAG;
        hook = FeeCutHook(deployHook("FeeCutHook.sol", abi.encode(manager, treasury, uint256(30)), flags));
        key = newPool(address(hook), false);
    }

    function test_exactInputTakesFromOutput() public {
        uint256 before = currency1.balanceOfSelf();
        swap(key, true, -1e15, ZERO_BYTES);
        uint256 received = currency1.balanceOfSelf() - before;
        uint256 fee = currency1.balanceOf(treasury);
        assertEq(fee, (received + fee) * 30 / 10_000);
        assertGt(fee, 0);
    }

    function test_exactOutputAddsToInput() public {
        swap(key, true, 1e15, ZERO_BYTES);
        assertGt(currency0.balanceOf(treasury), 0);
    }

    function testFuzz_hookKeepsNothing(uint256 amount, bool zeroForOne) public {
        amount = bound(amount, 1, 1e16);
        swap(key, zeroForOne, -int256(amount), ZERO_BYTES);
        assertEq(currency0.balanceOf(address(hook)), 0);
        assertEq(currency1.balanceOf(address(hook)), 0);
    }
}
