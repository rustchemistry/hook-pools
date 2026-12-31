// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PoolId} from "v4-core/types/PoolId.sol";

interface ILiquidityLockHook {
    error PositionLocked(uint256 unlockAt);

    event Locked(PoolId indexed id, bytes32 indexed position, uint256 unlockAt);

    function unlockAt(PoolId id, address owner, int24 lower, int24 upper, bytes32 salt) external view returns (uint256);
}
