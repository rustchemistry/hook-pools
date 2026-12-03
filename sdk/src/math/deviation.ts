  const CAP = 100_000_000_000_000n; // 1e14 bps, same saturation as the contract

function mulDiv(a: bigint, b: bigint, d: bigint): bigint {
  return (a * b) / d;
}

/**
 * (price - reference) / reference in bps, from two sqrtPriceX96 values.
 * Port of OracleGuardHook.deviationFromSqrt; truncates the same way.
 */
export function deviationFromSqrt(sqrtPrice: bigint, sqrtRef: bigint): bigint {
  if (sqrtRef <= 0n) throw new Error('sqrtRef must be > 0');
  const sp = sqrtPrice;
  const sr = sqrtRef;
  const diff = sp > sr ? sp - sr : sr - sp;
  const r = mulDiv(diff, 100_000_000n, sr);
  let dev = r > 10n ** 18n ? CAP : mulDiv(r, sp + sr, sr) / 10_000n;
  if (dev > CAP) dev = CAP;
  return sp >= sr ? dev : -dev;
}

export const abs = (x: bigint) => (x < 0n ? -x : x);

/** Basis points as a percent string, e.g. 125n -> "1.25%". */
export function formatBps(bps: bigint): string {
  const sign = bps < 0n ? '-' : '';
  const a = abs(bps);
  return `${sign}${a / 100n}.${(a % 100n).toString().padStart(2, '0')}%`;
}
