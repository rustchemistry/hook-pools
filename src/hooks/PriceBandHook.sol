// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {StateLibrary} from "v4-core/libraries/StateLibrary.sol";
import {BalanceDelta} from "v4-core/types/BalanceDelta.sol";
import {SwapParams} from "v4-core/types/PoolOperation.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "v4-core/types/BeforeSwapDelta.sol";
import {BaseHook} from "../base/BaseHook.sol";
import {TickDistance} from "../libraries/TickDistance.sol";
import {IPriceBandHook} from "../interfaces/IPriceBandHook.sol";

/// @title PriceBandHook
/// @notice Circuit breaker: the price may move at most `maxTicks` from where the block started.
contract PriceBandHook is BaseHook, IPriceBandHook {
    using PoolIdLibrary for PoolKey;
    using StateLibrary for IPoolManager;

    struct Anchor {
        uint64 blockNumber;
        int24 tick;
    }

    uint256 public immutable maxTicks;

    mapping(PoolId => Anchor) public anchor;

    constructor(IPoolManager m, uint256 _maxTicks) BaseHook(m) {
        maxTicks = _maxTicks;
    }

    function getHookPermissions() public pure override returns (Hooks.Permissions memory p) {
        p.beforeSwap = true;
        p.afterSwap = true;
    }

    function _beforeSwap(address, PoolKey calldata key, SwapParams calldata, bytes calldata)
        internal
        override
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        PoolId id = key.toId();
        if (anchor[id].blockNumber != block.number) {
            (, int24 tick,,) = poolManager.getSlot0(id);
            anchor[id] = Anchor(uint64(block.number), tick);
        }
        return (this.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, 0);
    }

    function _afterSwap(address, PoolKey calldata key, SwapParams calldata, BalanceDelta, bytes calldata)
        internal
        view
        override
        returns (bytes4, int128)
    {
        PoolId id = key.toId();
        (, int24 tick,,) = poolManager.getSlot0(id);
        uint256 moved = TickDistance.between(tick, anchor[id].tick);
        if (moved > maxTicks) revert MoveTooLarge(moved, maxTicks);
        return (this.afterSwap.selector, 0);
    }
}
