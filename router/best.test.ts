import { describe, expect, it } from 'vitest';
import { edgeBps, minOut, rankQuotes } from '../src/router/best';
import type { Quote } from '../src/router/quote';

const q = (source: Quote['source'], amountOut: bigint): Quote => ({ source, amountIn: 1n, amountOut, route: null, ms: 0 });

describe('router', () => {
  it('ranks by output', () => {
    expect(rankQuotes([q('velora', 100n), q('kyberswap', 101n)])[0].source).toBe('kyberswap');
  });

  it('computes the edge in bps', () => {
    expect(edgeBps({ quotes: [q('kyberswap', 10_010n), q('velora', 10_000n)] })).toBe(10);
    expect(edgeBps({ quotes: [q('velora', 1n)] })).toBeNull();
  });

  it('applies slippage', () => {
    expect(minOut(10_000n, 50)).toBe(9_950n);
  });
});
