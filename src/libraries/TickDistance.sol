// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title TickDistance
/// @notice Absolute distance between two ticks. One tick is about one basis point of price.
library TickDistance {
    function between(int24 a, int24 b) internal pure returns (uint256) {
        int256 d = int256(a) - int256(b);
        return uint256(d >= 0 ? d : -d);
    }
}
