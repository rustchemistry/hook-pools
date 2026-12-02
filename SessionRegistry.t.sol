// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {SessionRegistry} from "../src/sessions/SessionRegistry.sol";

contract SessionRegistryTest is Test {
    SessionRegistry s;
    address constant STOCK = address(0xA11);
    address constant ETH = address(0xE7);

    // NYSE regular hours, New York winter time (UTC-5), Monday-Friday
    uint32 constant OPEN = 9.5 hours;
    uint32 constant CLOSE = 16 hours;
    int32 constant NY = -5 hours;
    uint8 constant WEEKDAYS = 0x1f;

    function setUp() public {
        s = new SessionRegistry(address(this));
        s.setSchedule(STOCK, OPEN, CLOSE, NY, WEEKDAYS);
    }

    function test_tokenWithoutScheduleIsAlwaysOpen() public view {
        assertTrue(s.isOpen(ETH, 1795273200)); // Saturday
    }

    function test_mondayMorning() public view {
        assertFalse(s.isOpen(STOCK, 1794839340), "Mon 09:29 NY");
        assertTrue(s.isOpen(STOCK, 1794839400), "Mon 09:30 NY: open is inclusive");
        assertTrue(s.isOpen(STOCK, 1794841200), "Mon 10:00 NY");
    }

    function test_closeIsExclusive() public view {
        assertTrue(s.isOpen(STOCK, 1794862740), "Mon 15:59 NY");
        assertFalse(s.isOpen(STOCK, 1794862800), "Mon 16:00 NY");
    }

    /// Monday 04:00 UTC is still Sunday 23:00 in New York: the weekday comes from local time.
    function test_dayIsTakenFromLocalTime() public {
        assertFalse(s.isOpen(STOCK, 1794801600));
        // and the same UTC moment with a +0 offset is Monday, but before the open
        s.setSchedule(STOCK, 0, CLOSE, 0, WEEKDAYS);
        assertTrue(s.isOpen(STOCK, 1794801600));
    }

    function test_fridayCloseIntoWeekend() public view {
        assertTrue(s.isOpen(STOCK, 1795208340), "Fri 15:59 NY");
        assertFalse(s.isOpen(STOCK, 1795208400), "Fri 16:00 NY");
        assertFalse(s.isOpen(STOCK, 1795273200), "Sat 10:00 NY");
    }

    /// Every Saturday and Sunday is closed, whatever the week and time.
    function testFuzz_weekendAlwaysClosed(uint256 week, uint256 secondOfWeekend) public view {
        week = bound(week, 0, 5_000); // ~95 years from the first Saturday below
        secondOfWeekend = bound(secondOfWeekend, 0, 2 days - 1);
        uint256 firstSaturdayNY = 1795237200; // 2026-11-21 00:00 in New York
        assertFalse(s.isOpen(STOCK, firstSaturdayNY + week * 7 days + secondOfWeekend));
    }

    /// Weekdays: open exactly for the 6.5 hours between 9:30 and 16:00.
    function testFuzz_weekdayHours(uint256 week, uint256 day, uint256 sec) public view {
        week = bound(week, 0, 5_000);
        day = bound(day, 0, 4);
        sec = bound(sec, 0, 1 days - 1);
        uint256 mondayNY = 1794805200; // 2026-11-16 00:00 in New York
        bool expected = sec >= OPEN && sec < CLOSE;
        assertEq(s.isOpen(STOCK, mondayNY + week * 7 days + day * 1 days + sec), expected);
    }

    function test_rejectsBadSchedules() public {
        vm.expectRevert(SessionRegistry.InvalidSchedule.selector);
        s.setSchedule(STOCK, CLOSE, OPEN, NY, WEEKDAYS); // open after close
        vm.expectRevert(SessionRegistry.InvalidSchedule.selector);
        s.setSchedule(STOCK, OPEN, 1 days + 1, NY, WEEKDAYS);
        vm.expectRevert(SessionRegistry.InvalidSchedule.selector);
        s.setSchedule(STOCK, OPEN, CLOSE, NY, 0); // no trading days
        vm.expectRevert(SessionRegistry.InvalidSchedule.selector);
        s.setSchedule(STOCK, OPEN, CLOSE, 15 hours, WEEKDAYS);
    }

    function test_onlyOwner() public {
        vm.prank(address(0xBEEF));
        vm.expectRevert("UNAUTHORIZED");
        s.setSchedule(STOCK, OPEN, CLOSE, NY, WEEKDAYS);
    }

    function test_clearMakesItAlwaysOpenAgain() public {
        s.clearSchedule(STOCK);
        assertTrue(s.isOpen(STOCK, 1795273200));
    }
}
