// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {HookTest} from "./utils/HookTest.sol";
import {PriceBandHook} from "../src/hooks/PriceBandHook.sol";

contract PriceBandHookTest is HookTest {
    PriceBandHook hook;

    function setUp() public override {
        super.setUp();
        uint160 flags = Hooks.BEFORE_SWAP_FLAG | Hooks.AFTER_SWAP_FLAG;
        hook = PriceBandHook(deployHook("PriceBandHook.sol", abi.encode(manager, uint256(50)), flags));
        key = newPool(address(hook), false);
        vm.roll(100);
    }

    function test_smallSwapPasses() public {
        swap(key, true, -1e15, ZERO_BYTES);
    }

    function test_largeSwapReverts() public {
        // The exact tick depends on liquidity, so only the revert itself is checked here.
        vm.expectRevert();
        swap(key, true, -1e18, ZERO_BYTES);
    }

    function test_splittingInsideABlockDoesNotHelp() public {
        bool reverted;
        for (uint256 i; i < 40 && !reverted; i++) {
            try this.sell(1e16) {}
            catch {
                reverted = true;
            }
        }
        assertTrue(reverted);
        vm.roll(101);
        this.sell(1e15);
    }

    function sell(uint256 amount) external {
        require(msg.sender == address(this));
        swap(key, true, -int256(amount), ZERO_BYTES);
    }
}
