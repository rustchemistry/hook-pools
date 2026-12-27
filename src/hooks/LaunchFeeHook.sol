// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";
import {Hooks} from "v4-core/libraries/Hooks.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "v4-core/types/PoolId.sol";
import {LPFeeLibrary} from "v4-core/libraries/LPFeeLibrary.sol";
import {SwapParams} from "v4-core/types/PoolOperation.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "v4-core/types/BeforeSwapDelta.sol";
import {BaseHook} from "../base/BaseHook.sol";
import {FeeMath} from "../libraries/FeeMath.sol";
import {ILaunchFeeHook} from "../interfaces/ILaunchFeeHook.sol";

/// @title LaunchFeeHook
/// @notice High fee right after launch that decays linearly to the normal fee. Makes sniping the
///         first blocks expensive.
contract LaunchFeeHook is BaseHook, ILaunchFeeHook {
    using PoolIdLibrary for PoolKey;

    error BadConfig();

    uint24 public immutable startFee;
    uint24 public immutable endFee;
    uint256 public immutable duration;

    mapping(PoolId => uint256) public launchedAt;

    constructor(IPoolManager m, uint24 _startFee, uint24 _endFee, uint256 _duration) BaseHook(m) {
        if (_endFee > _startFee || _startFee > LPFeeLibrary.MAX_LP_FEE || _duration == 0) revert BadConfig();
        startFee = _startFee;
        endFee = _endFee;
        duration = _duration;
    }

    function getHookPermissions() public pure override returns (Hooks.Permissions memory p) {
        p.beforeInitialize = true;
        p.beforeSwap = true;
    }

    function currentFee(PoolId id) public view returns (uint24) {
        return FeeMath.linearDecay(startFee, endFee, block.timestamp - launchedAt[id], duration);
    }

    function _beforeInitialize(address, PoolKey calldata key, uint160) internal override returns (bytes4) {
        if (!LPFeeLibrary.isDynamicFee(key.fee)) revert MustUseDynamicFee();
        launchedAt[key.toId()] = block.timestamp;
        return this.beforeInitialize.selector;
    }

    function _beforeSwap(address, PoolKey calldata key, SwapParams calldata, bytes calldata)
        internal
        view
        override
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        uint24 fee = currentFee(key.toId()) | LPFeeLibrary.OVERRIDE_FEE_FLAG;
        return (this.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, fee);
    }
}
