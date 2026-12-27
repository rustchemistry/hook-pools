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
import {PoolAdmin} from "../base/PoolAdmin.sol";
import {IDirectionalFeeHook} from "../interfaces/IDirectionalFeeHook.sol";

/// @title DirectionalFeeHook
/// @notice Separate fee for each swap direction, set by the pool admin and capped.
contract DirectionalFeeHook is BaseHook, PoolAdmin, IDirectionalFeeHook {
    using PoolIdLibrary for PoolKey;

    uint24 public constant MAX_FEE = 50_000; // 5%
    uint24 public constant DEFAULT_FEE = 3_000;

    struct Fees {
        uint24 zeroForOne;
        uint24 oneForZero;
    }

    mapping(PoolId => Fees) public fees;

    constructor(IPoolManager m) BaseHook(m) {}

    function getHookPermissions() public pure override returns (Hooks.Permissions memory p) {
        p.beforeInitialize = true;
        p.beforeSwap = true;
    }

    function setFees(PoolId id, uint24 zeroForOne, uint24 oneForZero) external onlyPoolAdmin(id) {
        if (zeroForOne > MAX_FEE) revert FeeTooHigh(zeroForOne);
        if (oneForZero > MAX_FEE) revert FeeTooHigh(oneForZero);
        fees[id] = Fees(zeroForOne, oneForZero);
        emit FeesSet(id, zeroForOne, oneForZero);
    }

    function _beforeInitialize(address sender, PoolKey calldata key, uint160) internal override returns (bytes4) {
        if (!LPFeeLibrary.isDynamicFee(key.fee)) revert MustUseDynamicFee();
        PoolId id = key.toId();
        _setPoolAdmin(id, sender);
        fees[id] = Fees(DEFAULT_FEE, DEFAULT_FEE);
        return this.beforeInitialize.selector;
    }

    function _beforeSwap(address, PoolKey calldata key, SwapParams calldata params, bytes calldata)
        internal
        view
        override
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        Fees memory f = fees[key.toId()];
        uint24 fee = params.zeroForOne ? f.zeroForOne : f.oneForZero;
        return (this.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, fee | LPFeeLibrary.OVERRIDE_FEE_FLAG);
    }
}
