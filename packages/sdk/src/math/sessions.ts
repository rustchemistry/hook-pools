import { DAY } from './constants';
import type { Schedule } from './types';

/**
 * Whether a market is open at `timestamp` (unix seconds).
 * Port of SessionRegistry.isOpen. `null` schedule = always open.
 */
export function isOpen(schedule: Schedule | null, timestamp: number): boolean {
  if (!schedule) return true;
  const local = timestamp + schedule.utcOffset;
  // 1970-01-01 was a Thursday: day 0 is index 3 when Monday is 0
  const weekday = (Math.floor(local / DAY) + 3) % 7;
  if ((schedule.days & (1 << weekday)) === 0) return false;
  const t = ((local % DAY) + DAY) % DAY;
  return t >= schedule.open && t < schedule.close;
}

/** Next timestamp at which the open/closed state changes, searching up to 8 days ahead. */
export function nextChange(schedule: Schedule | null, from: number): number | null {
  if (!schedule) return null;
  const start = isOpen(schedule, from);
  const step = 60;
  for (let t = from + step; t <= from + 8 * DAY; t += step) {
    if (isOpen(schedule, t) !== start) return t - (t % step);
  }
  return null;
}

/** Validates like SessionRegistry.setSchedule. */
export function checkSchedule(s: Schedule): string | null {
  if (s.open >= s.close || s.close > DAY) return 'open must be before close, within one day';
  if (s.days === 0 || s.days > 0x7f) return 'days must be a 7-bit mask';
  if (Math.abs(s.utcOffset) > 14 * 3600) return 'utcOffset out of range';
  return null;
}
