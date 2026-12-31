// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title Observations
/// @notice Ring buffer of cumulative ticks, enough to compute a time-weighted average tick.
library Observations {
    error TooOld();
    error EmptyWindow();

    uint16 internal constant SIZE = 128;

    struct Observation {
        uint32 timestamp;
        int56 tickCumulative;
    }

    struct Ring {
        Observation[SIZE] data;
        uint16 index;
        uint16 count;
    }

    function init(Ring storage r, uint32 time) internal {
        r.data[0] = Observation(time, 0);
        r.index = 0;
        r.count = 1;
    }

    /// @notice Accumulates `tick` (the tick in force since the last observation). One write per block.
    function write(Ring storage r, uint32 time, int24 tick) internal {
        Observation memory last = r.data[r.index];
        if (last.timestamp == time) return;
        uint16 next = (r.index + 1) % SIZE;
        r.data[next] = Observation(time, last.tickCumulative + int56(tick) * int56(uint56(time - last.timestamp)));
        r.index = next;
        if (r.count < SIZE) r.count++;
    }

    /// @notice Cumulative tick at `target`. `tick` is the current tick, used after the newest entry.
    /// @dev Between two entries the tick was constant, so linear interpolation is exact.
    function cumulativeAt(Ring storage r, uint32 target, int24 tick) internal view returns (int56) {
        Observation memory newer = r.data[r.index];
        if (target >= newer.timestamp) {
            return newer.tickCumulative + int56(tick) * int56(uint56(target - newer.timestamp));
        }
        for (uint16 i = 1; i < r.count; i++) {
            Observation memory older = r.data[(r.index + SIZE - i) % SIZE];
            if (older.timestamp <= target) {
                int56 rate =
                    (newer.tickCumulative - older.tickCumulative) / int56(uint56(newer.timestamp - older.timestamp));
                return older.tickCumulative + rate * int56(uint56(target - older.timestamp));
            }
            newer = older;
        }
        revert TooOld();
    }

    function consult(Ring storage r, uint32 time, uint32 secondsAgo, int24 tick) internal view returns (int24) {
        if (secondsAgo == 0) revert EmptyWindow();
        int56 delta = cumulativeAt(r, time, tick) - cumulativeAt(r, time - secondsAgo, tick);
        return int24(delta / int56(uint56(secondsAgo)));
    }
}
