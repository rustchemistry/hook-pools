// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Owned} from "solmate/src/auth/Owned.sol";

/// @title SessionRegistry
/// @notice Weekly trading hours of the market behind a token (e.g. NYSE for a tokenized stock).
/// @dev A token without a schedule trades 24/7 (ETH, USDC, ...).
///      v1 is a plain weekly schedule with a fixed UTC offset. It does not know about daylight
///      saving time or holidays yet: the offset has to be updated by the owner when the clocks
///      change, and holidays look like normal trading days.
contract SessionRegistry is Owned {
    struct Schedule {
        uint32 open; // seconds after local midnight, inclusive
        uint32 close; // seconds after local midnight, exclusive
        int32 utcOffset; // seconds, e.g. -5h for New York in winter
        uint8 days_; // bit 0 = Monday ... bit 6 = Sunday
        bool set;
    }

    error InvalidSchedule();

    event ScheduleSet(address indexed token, uint32 open, uint32 close, int32 utcOffset, uint8 days_);
    event ScheduleCleared(address indexed token);

    uint32 internal constant DAY = 86_400;

    mapping(address token => Schedule) public schedules;

    constructor(address owner_) Owned(owner_) {}

    function setSchedule(address token, uint32 open, uint32 close, int32 utcOffset, uint8 days_) external onlyOwner {
        if (open >= close || close > DAY || days_ == 0 || days_ > 0x7f) revert InvalidSchedule();
        if (utcOffset < -14 hours || utcOffset > 14 hours) revert InvalidSchedule();
        schedules[token] = Schedule(open, close, utcOffset, days_, true);
        emit ScheduleSet(token, open, close, utcOffset, days_);
    }

    function clearSchedule(address token) external onlyOwner {
        delete schedules[token];
        emit ScheduleCleared(token);
    }

    /// @notice Whether the token's underlying market is open at `timestamp`. No schedule = always open.
    function isOpen(address token, uint256 timestamp) public view returns (bool) {
        Schedule memory s = schedules[token];
        if (!s.set) return true;
        uint256 local = uint256(int256(timestamp) + s.utcOffset);
        // 1970-01-01 was a Thursday, so day 0 is index 3 when Monday is 0.
        uint256 weekday = (local / DAY + 3) % 7;
        if (s.days_ & (1 << weekday) == 0) return false;
        uint256 t = local % DAY;
        return t >= s.open && t < s.close;
    }

    function isOpenNow(address token) external view returns (bool) {
        return isOpen(token, block.timestamp);
    }
}
