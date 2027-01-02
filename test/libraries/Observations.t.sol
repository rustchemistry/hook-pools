// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {Observations} from "../../src/libraries/Observations.sol";

contract ObservationsTest is Test {
    using Observations for Observations.Ring;

    Observations.Ring ring;

    function testFuzz_constantTickAveragesToItself(int24 tick, uint16 gap) public {
        tick = int24(bound(tick, -887_272, 887_272));
        vm.assume(gap > 1);
        ring.init(1000);
        ring.write(1000 + uint32(gap), tick);
        assertEq(ring.consult(1000 + uint32(gap), gap / 2, tick), tick);
    }

    function test_bufferWrapsAndKeepsRecentHistory() public {
        ring.init(0);
        for (uint32 t = 1; t <= 300; t++) {
            ring.write(t, 7);
        }
        assertEq(ring.count, Observations.SIZE);
        assertEq(ring.consult(300, 100, 7), 7);
    }
}
