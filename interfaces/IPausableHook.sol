// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PoolId} from "v4-core/types/PoolId.sol";

interface IPausableHook {
    error PoolPaused();

    event PausedSet(PoolId indexed id, bool paused);

    function setPaused(PoolId id, bool value) external;
    function paused(PoolId id) external view returns (bool);
}
