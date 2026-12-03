import type { GuardConfig } from '../types';
import { abs } from './deviation';

/**
 * Fee the hook charges for a swap, in hundredths of a bip.
 * Port of OracleGuardHook.swapFee.
 *
 * @param dev        pool deviation from the oracle before the swap, bps
 * @param zeroForOne swap direction (selling currency0 lowers its price)
 * @param open       whether the market behind both tokens is open
 */
export function swapFee(dev: bigint, zeroForOne: boolean, open: boolean, c: GuardConfig): bigint {
  const towardOracle = zeroForOne ? dev > 0n : dev < 0n;
  let fee = open ? c.baseFee : (c.baseFee * c.closedFeeMultiplierBps) / 10_000n;
  if (towardOracle) fee += (abs(dev) * c.feeSlopeBps) / 100n;
  return fee > c.maxFee ? c.maxFee : fee;
}

/** Fee in hundredths of a bip as a percent string: 500n -> "0.05%". */
export function formatFee(fee: bigint): string {
  return `${(Number(fee) / 10_000).toFixed(4).replace(/0+$/, '').replace(/\.$/, '')}%`;
}

/** Validates a config the way the hook constructor does. */
export function checkGuardConfig(c: GuardConfig): string[] {
  const problems: string[] = [];
  if (c.feeSlopeBps >= 10_000n) problems.push('feeSlopeBps must be < 10_000');
  if (c.baseFee > c.maxFee) problems.push('baseFee must be <= maxFee');
  if (c.maxFee > 1_000_000n) problems.push('maxFee must be <= 1_000_000');
  if (c.closedFeeMultiplierBps < 10_000n) problems.push('closedFeeMultiplierBps must be >= 10_000');
  if (c.closedMaxMoveBps === 0n) problems.push('closedMaxMoveBps must be > 0');
  return problems;
}
