// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {TickDistance} from "../../src/libraries/TickDistance.sol";

contract TickDistanceTest is Test {
    function testFuzz_symmetric(int24 a, int24 b) public pure {
        assertEq(TickDistance.between(a, b), TickDistance.between(b, a));
    }

    function test_extremesDoNotOverflow() public pure {
        assertEq(TickDistance.between(type(int24).min, type(int24).max), 2 ** 24 - 1);
    }
}
