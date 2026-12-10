import { abs, deviationFromSqrt } from './math/deviation';
import { swapFee } from './math/fee';
import type { GuardConfig } from './types';

export type GuardVerdict =
  | { ok: true; fee: bigint; deviationAfter: bigint }
  | { ok: false; reason: 'DeviationTooHigh' | 'TradeTooLargeWhileClosed'; fee: bigint; deviationAfter: bigint };

/**
 * Predicts whether a swap passes the hook, given the pool price before and after it.
 * Mirrors beforeSwap + afterSwap for a single swap in a transaction.
 */
export function previewSwap(args: {
  sqrtBefore: bigint;
  sqrtAfter: bigint;
  sqrtOracle: bigint;
  zeroForOne: boolean;
  open: boolean;
  config: GuardConfig;
}): GuardVerdict {
  const { sqrtBefore, sqrtAfter, sqrtOracle, zeroForOne, open, config } = args;
  const before = deviationFromSqrt(sqrtBefore, sqrtOracle);
  const after = deviationFromSqrt(sqrtAfter, sqrtOracle);
  const fee = swapFee(before, zeroForOne, open, config);

  if (abs(after) > config.maxDeviationBps && abs(after) >= abs(before)) {
    return { ok: false, reason: 'DeviationTooHigh', fee, deviationAfter: after };
  }
  if (!open && abs(deviationFromSqrt(sqrtAfter, sqrtBefore)) > config.closedMaxMoveBps) {
    return { ok: false, reason: 'TradeTooLargeWhileClosed', fee, deviationAfter: after };
  }
  return { ok: true, fee, deviationAfter: after };
}
