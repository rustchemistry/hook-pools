// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PoolId} from "v4-core/types/PoolId.sol";

interface ITwapHook {
    function consult(PoolId id, uint32 secondsAgo) external view returns (int24 meanTick);
    function observationCount(PoolId id) external view returns (uint16);
}
