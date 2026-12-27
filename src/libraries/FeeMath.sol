// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title FeeMath
/// @notice Fee helpers. Fees are in hundredths of a bip: 3000 = 0.30%, 1_000_000 = 100%.
library FeeMath {
    /// @notice Value going linearly from `start` down to `end` over `duration` seconds.
    function linearDecay(uint24 start, uint24 end, uint256 elapsed, uint256 duration) internal pure returns (uint24) {
        if (elapsed >= duration) return end;
        return uint24(start - (uint256(start - end) * elapsed) / duration);
    }

    /// @notice `base + slope * units`, never above `cap`.
    function cappedLinear(uint24 base, uint256 slope, uint256 units, uint24 cap) internal pure returns (uint24) {
        uint256 fee = base + slope * units;
        return fee > cap ? cap : uint24(fee);
    }
}
