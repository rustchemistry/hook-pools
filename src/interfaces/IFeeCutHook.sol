// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {PoolId} from "v4-core/types/PoolId.sol";

interface IFeeCutHook {
    event FeeTaken(PoolId indexed id, address indexed currency, uint256 amount);

    function treasury() external view returns (address);
    function feeBps() external view returns (uint256);
}
