// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {SwapParams} from "v4-core/types/PoolOperation.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "v4-core/types/BeforeSwapDelta.sol";
import {BaseHook} from "../base/BaseHook.sol";
import {PoolAdmin} from "../base/PoolAdmin.sol";
import {IRouterGateHook} from "../interfaces/IRouterGateHook.sol";

/// @title RouterGateHook
/// @notice Only routers approved by the pool admin can swap.
/// @dev A hook sees the contract that called the PoolManager, not the end user. This gates routers;
///      it is not a per-user allowlist. An approved public router lets anyone through.
contract RouterGateHook is BaseHook, PoolAdmin, IRouterGateHook {
    using PoolIdLibrary for PoolKey;

    mapping(PoolId => mapping(address => bool)) public allowed;

    constructor(IPoolManager m) BaseHook(m) {}

    function getHookPermissions() public pure override returns (Hooks.Permissions memory p) {
        p.beforeInitialize = true;
        p.beforeSwap = true;
    }

    function setRouter(PoolId id, address router, bool value) external onlyPoolAdmin(id) {
        allowed[id][router] = value;
        emit RouterSet(id, router, value);
    }

    function _beforeInitialize(address sender, PoolKey calldata key, uint160) internal override returns (bytes4) {
        _setPoolAdmin(key.toId(), sender);
        return this.beforeInitialize.selector;
    }

    function _beforeSwap(address sender, PoolKey calldata key, SwapParams calldata, bytes calldata)
        internal
        view
        override
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        if (!allowed[key.toId()][sender]) revert RouterNotAllowed(sender);
        return (this.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, 0);
    }
}
