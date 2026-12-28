// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {LPFeeLibrary} from "v4-core/libraries/LPFeeLibrary.sol";
import {StateLibrary} from "v4-core/libraries/StateLibrary.sol";
import {SwapParams} from "v4-core/types/PoolOperation.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "v4-core/types/BeforeSwapDelta.sol";
import {BaseHook} from "../base/BaseHook.sol";
import {FeeMath} from "../libraries/FeeMath.sol";
import {TickDistance} from "../libraries/TickDistance.sol";
import {IVolatilityFeeHook} from "../interfaces/IVolatilityFeeHook.sol";

/// @title VolatilityFeeHook
/// @notice Fee grows with how far the price has moved since the first swap of the current block.
/// @dev The first swap of a block always pays the base fee.
contract VolatilityFeeHook is BaseHook, IVolatilityFeeHook {
    using PoolIdLibrary for PoolKey;
    using StateLibrary for IPoolManager;

    uint24 public constant BASE_FEE = 500;
    uint24 public constant FEE_PER_TICK = 20;
    uint24 public constant MAX_FEE = 20_000;

    struct Ref {
        uint64 blockNumber;
        int24 tick;
    }

    mapping(PoolId => Ref) private refs;

    constructor(IPoolManager m) BaseHook(m) {}

    function getHookPermissions() public pure override returns (Hooks.Permissions memory p) {
        p.beforeInitialize = true;
        p.beforeSwap = true;
    }

    function referenceTick(PoolId id) external view returns (int24) {
        return refs[id].tick;
    }

    function currentFee(PoolId id) public view returns (uint24) {
        Ref memory r = refs[id];
        if (r.blockNumber != block.number) return BASE_FEE;
        (, int24 tick,,) = poolManager.getSlot0(id);
        return FeeMath.cappedLinear(BASE_FEE, FEE_PER_TICK, TickDistance.between(tick, r.tick), MAX_FEE);
    }

    function _beforeInitialize(address, PoolKey calldata key, uint160) internal view override returns (bytes4) {
        if (!LPFeeLibrary.isDynamicFee(key.fee)) revert MustUseDynamicFee();
        return this.beforeInitialize.selector;
    }

    function _beforeSwap(address, PoolKey calldata key, SwapParams calldata, bytes calldata)
        internal
        override
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        PoolId id = key.toId();
        uint24 fee = currentFee(id);
        if (refs[id].blockNumber != block.number) {
            (, int24 tick,,) = poolManager.getSlot0(id);
            refs[id] = Ref(uint64(block.number), tick);
        }
        return (this.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, fee | LPFeeLibrary.OVERRIDE_FEE_FLAG);
    }
}
