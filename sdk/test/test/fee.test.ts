import { describe, expect, it } from 'vitest';
import { DEFAULT_GUARD_CONFIG as C } from '../src/constants';
import { checkGuardConfig, formatFee, swapFee } from '../src/math/fee';

// Expected values copied from contracts/test/OracleGuardHook.t.sol in the main repo.
describe('swapFee', () => {
  it('charges the base fee with no deviation', () => {
    expect(swapFee(0n, true, true, C)).toBe(500n);
    expect(swapFee(0n, false, true, C)).toBe(500n);
  });

  it('charges more toward the oracle', () => {
    expect(swapFee(100n, true, true, C)).toBe(500n + 100n * 50n);
    expect(swapFee(-100n, false, true, C)).toBe(500n + 100n * 50n);
  });

  it('charges the base fee away from the oracle', () => {
    expect(swapFee(100n, false, true, C)).toBe(500n);
    expect(swapFee(-100n, true, true, C)).toBe(500n);
  });

  it('caps at maxFee', () => {
    expect(swapFee(10_000n, true, true, C)).toBe(C.maxFee);
  });

  it('doubles only the base part while closed', () => {
    expect(swapFee(100n, true, false, C)).toBe(1_000n + 100n * 50n);
  });
});

describe('config', () => {
  it('accepts the test config', () => expect(checkGuardConfig(C)).toEqual([]));
  it('rejects slope >= 1x', () => expect(checkGuardConfig({ ...C, feeSlopeBps: 10_000n })).toHaveLength(1));
  it('formats', () => expect(formatFee(500n)).toBe('0.05%'));
});
