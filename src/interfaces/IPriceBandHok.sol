// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PoolId} from "v4-core/types/PoolId.sol";

interface IPriceBandHook {
    error MoveTooLarge(uint256 ticks, uint256 limit);

    function anchor(PoolId id) external view returns (uint64 blockNumber, int24 tick);
}
