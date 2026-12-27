// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {FeeMath} from "../../src/libraries/FeeMath.sol";

contract FeeMathTest is Test {
    function testFuzz_decayStaysBetweenEndAndStart(uint24 start, uint24 end, uint256 elapsed, uint32 duration)
        public
        pure
    {
        start = uint24(bound(start, 0, 1_000_000));
        end = uint24(bound(end, 0, start));
        vm.assume(duration > 0);
        uint24 fee = FeeMath.linearDecay(start, end, elapsed, duration);
        assertGe(fee, end);
        assertLe(fee, start);
    }

    function testFuzz_cappedLinearNeverExceedsCap(uint24 base, uint32 slope, uint32 units, uint24 cap) public pure {
        assertLe(FeeMath.cappedLinear(base, slope, units, cap), cap);
    }
}
