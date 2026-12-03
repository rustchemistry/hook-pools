import { describe, expect, it } from 'vitest';
import { deviationFromSqrt, formatBps } from '../src/math/deviation';
import { sqrt } from '../src/math/sqrtPrice';

const Q96 = 1n << 96n;
// sqrtPriceX96 for a price of p (scaled by 1e6)
const sp = (pTimes1e6: bigint) => sqrt((pTimes1e6 * (Q96 * Q96)) / 1_000_000n);

describe('deviationFromSqrt', () => {
  it('is zero for equal prices', () => {
    expect(deviationFromSqrt(Q96, Q96)).toBe(0n);
  });

  it('measures +1% and -1% in price, not in sqrt', () => {
    expect(deviationFromSqrt(sp(1_010_000n), Q96)).toBeGreaterThanOrEqual(99n);
    expect(deviationFromSqrt(sp(1_010_000n), Q96)).toBeLessThanOrEqual(100n);
    expect(deviationFromSqrt(sp(990_000n), Q96)).toBeLessThanOrEqual(-99n);
  });

  it('saturates at 1e14 bps', () => {
    expect(deviationFromSqrt(Q96 * 10n ** 12n, 1n)).toBe(10n ** 14n);
  });

  it('formats bps', () => {
    expect(formatBps(125n)).toBe('1.25%');
    expect(formatBps(-5n)).toBe('-0.05%');
  });
});
