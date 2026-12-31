// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IHooks} from "v4-core/interfaces/IHooks.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {HookTest} from "./utils/HookTest.sol";
import {LiquidityLockHook} from "../src/hooks/LiquidityLockHook.sol";
import {ILiquidityLockHook} from "../src/interfaces/ILiquidityLockHook.sol";
import {ModifyLiquidityParams} from "v4-core/types/PoolOperation.sol";

contract LiquidityLockHookTest is HookTest {
    LiquidityLockHook hook;
    uint256 addedAt;

    function setUp() public override {
        super.setUp();
        uint160 flags = Hooks.AFTER_ADD_LIQUIDITY_FLAG | Hooks.BEFORE_REMOVE_LIQUIDITY_FLAG;
        hook = LiquidityLockHook(deployHook("LiquidityLockHook.sol", abi.encode(manager, uint256(1 days)), flags));
        addedAt = block.timestamp;
        key = newPool(address(hook), false);
    }

    function test_cannotRemoveEarly() public {
        expectHookRevert(
            address(hook),
            IHooks.beforeRemoveLiquidity.selector,
            abi.encodeWithSelector(ILiquidityLockHook.PositionLocked.selector, addedAt + 1 days)
        );
        modifyLiquidityRouter.modifyLiquidity(key, REMOVE_LIQUIDITY_PARAMS, ZERO_BYTES);
    }

    function test_removeAfterLock() public {
        skip(1 days);
        modifyLiquidityRouter.modifyLiquidity(key, REMOVE_LIQUIDITY_PARAMS, ZERO_BYTES);
    }

    function test_feeCollectionIsAlwaysAllowed() public {
        ModifyLiquidityParams memory p = LIQUIDITY_PARAMS;
        p.liquidityDelta = 0;
        modifyLiquidityRouter.modifyLiquidity(key, p, ZERO_BYTES);
    }
}
