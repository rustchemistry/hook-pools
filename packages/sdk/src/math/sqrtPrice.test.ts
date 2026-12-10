import { describe, expect, it } from 'vitest';
import { oracleSqrtPriceX96, sqrt, sqrtPriceToPrice } from '../src/math/sqrtPrice';

const E18 = 10n ** 18n;

describe('sqrtPrice', () => {
  it('floors integer roots', () => {
    expect(sqrt(0n)).toBe(0n);
    expect(sqrt(15n)).toBe(3n);
    expect(sqrt(16n)).toBe(4n);
  });

  it('prices ETH in USDC with mixed decimals', () => {
    // token0 = USDC (6), token1 = WETH (18): 1 USDC = 1/3000 ETH
    const s = oracleSqrtPriceX96(1n * E18, 3000n * E18, 6, 18);
    expect(sqrtPriceToPrice(s, 6, 18)).toBeCloseTo(1 / 3000, 8);
  });

  it('uses the high branch for large prices', () => {
    const s = oracleSqrtPriceX96(10n ** 30n * E18, 1n * E18, 0, 18);
    expect(s > 0n).toBe(true);
  });
});
