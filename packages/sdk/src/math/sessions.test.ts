import { describe, expect, it } from 'vitest';
import { NYSE_WINTER } from '../src/constants';
import { checkSchedule, isOpen, nextChange } from '../src/sessions';

// Timestamps from contracts/test/OracleGuardHook.t.sol
const MON_15_00_UTC = 1794841200; // 2026-11-16, 10:00 New York
const SAT_15_00_UTC = 1795273200; // 2026-11-21

describe('sessions', () => {
  it('is open on Monday 10:00 New York', () => expect(isOpen(NYSE_WINTER, MON_15_00_UTC)).toBe(true));
  it('is closed on Saturday', () => expect(isOpen(NYSE_WINTER, SAT_15_00_UTC)).toBe(false));
  it('is closed before 9:30', () => expect(isOpen(NYSE_WINTER, MON_15_00_UTC - 3600)).toBe(false));
  it('treats no schedule as 24/7', () => expect(isOpen(null, SAT_15_00_UTC)).toBe(true));

  it('finds the close on Monday at 16:00 New York', () => {
    expect(nextChange(NYSE_WINTER, MON_15_00_UTC)).toBe(MON_15_00_UTC + 6 * 3600);
  });

  it('validates schedules', () => {
    expect(checkSchedule(NYSE_WINTER)).toBeNull();
    expect(checkSchedule({ ...NYSE_WINTER, days: 0 })).not.toBeNull();
  });
});
