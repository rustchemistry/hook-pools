// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PoolId} from "v4-core/types/PoolId.sol";

interface IRouterGateHook {
    error RouterNotAllowed(address router);

    event RouterSet(PoolId indexed id, address indexed router, bool allowed);

    function setRouter(PoolId id, address router, bool allowed) external;
    function allowed(PoolId id, address router) external view returns (bool);
}
