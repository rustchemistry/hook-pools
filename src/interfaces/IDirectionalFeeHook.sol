// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PoolId} from "v4-core/types/PoolId.sol";

interface IDirectionalFeeHook {
    error MustUseDynamicFee();
    error FeeTooHigh(uint24 fee);

    event FeesSet(PoolId indexed id, uint24 zeroForOne, uint24 oneForZero);

    function setFees(PoolId id, uint24 zeroForOne, uint24 oneForZero) external;
    function fees(PoolId id) external view returns (uint24 zeroForOne, uint24 oneForZero);
}
