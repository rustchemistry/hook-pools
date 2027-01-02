// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {StateLibrary} from "v4-core/libraries/StateLibrary.sol";
import {SwapParams, ModifyLiquidityParams} from "v4-core/types/PoolOperation.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "v4-core/types/BeforeSwapDelta.sol";
import {BaseHook} from "../base/BaseHook.sol";
import {Observations} from "../libraries/Observations.sol";
import {ITwapHook} from "../interfaces/ITwapHook.sol";

/// @title TwapHook
/// @notice Records the pool's tick over time so others can read a time-weighted average.
/// @dev At most one observation per block, taken before the first swap. The buffer holds 128, so the
///      reachable window depends on how often the pool trades. Thin pools are cheap to manipulate.
contract TwapHook is BaseHook, ITwapHook {
    using PoolIdLibrary for PoolKey;
    using StateLibrary for IPoolManager;
    using Observations for Observations.Ring;

    mapping(PoolId => Observations.Ring) private rings;

    constructor(IPoolManager m) BaseHook(m) {}

    function getHookPermissions() public pure override returns (Hooks.Permissions memory p) {
        p.afterInitialize = true;
        p.beforeSwap = true;
    }

    function observationCount(PoolId id) external view returns (uint16) {
        return rings[id].count;
    }

    function consult(PoolId id, uint32 secondsAgo) external view returns (int24) {
        (, int24 tick,,) = poolManager.getSlot0(id);
        return rings[id].consult(uint32(block.timestamp), secondsAgo, tick);
    }

    function _afterInitialize(address, PoolKey calldata key, uint160, int24) internal override returns (bytes4) {
        rings[key.toId()].init(uint32(block.timestamp));
        return this.afterInitialize.selector;
    }

    function _beforeSwap(address, PoolKey calldata key, SwapParams calldata, bytes calldata)
        internal
        override
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        PoolId id = key.toId();
        (, int24 tick,,) = poolManager.getSlot0(id);
        rings[id].write(uint32(block.timestamp), tick);
        return (this.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, 0);
    }
}
