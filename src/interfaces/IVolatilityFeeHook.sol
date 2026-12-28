// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PoolId} from "v4-core/types/PoolId.sol";

interface IVolatilityFeeHook {
    error MustUseDynamicFee();

    function currentFee(PoolId id) external view returns (uint24);
    function referenceTick(PoolId id) external view returns (int24);
}
