// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {SwapParams, ModifyLiquidityParams} from "v4-core/types/PoolOperation.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "v4-core/types/BeforeSwapDelta.sol";
import {BaseHook} from "../base/BaseHook.sol";
import {PoolAdmin} from "../base/PoolAdmin.sol";
import {IPausableHook} from "../interfaces/IPausableHook.sol";

/// @title PausableHook
/// @notice The pool admin can pause swaps and new liquidity. Removing liquidity is never paused.
contract PausableHook is BaseHook, PoolAdmin, IPausableHook {
    using PoolIdLibrary for PoolKey;

    mapping(PoolId => bool) public paused;

    constructor(IPoolManager m) BaseHook(m) {}

    function getHookPermissions() public pure override returns (Hooks.Permissions memory p) {
        p.beforeInitialize = true;
        p.beforeAddLiquidity = true;
        p.beforeSwap = true;
    }

    function setPaused(PoolId id, bool value) external onlyPoolAdmin(id) {
        paused[id] = value;
        emit PausedSet(id, value);
    }

    function _beforeInitialize(address sender, PoolKey calldata key, uint160) internal override returns (bytes4) {
        _setPoolAdmin(key.toId(), sender);
        return this.beforeInitialize.selector;
    }

    function _beforeAddLiquidity(address, PoolKey calldata key, ModifyLiquidityParams calldata, bytes calldata)
        internal
        view
        override
        returns (bytes4)
    {
        if (paused[key.toId()]) revert PoolPaused();
        return this.beforeAddLiquidity.selector;
    }

    function _beforeSwap(address, PoolKey calldata key, SwapParams calldata, bytes calldata)
        internal
        view
        override
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        if (paused[key.toId()]) revert PoolPaused();
        return (this.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, 0);
    }
}
