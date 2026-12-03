const Q96 = 1n << 96n;
const Q192 = 1n << 192n;

/** Integer square root (floor), like FixedPointMathLib.sqrt. */
export function sqrt(x: bigint): bigint {
  if (x < 0n) throw new Error('negative');
  if (x < 2n) return x;
  let z = x;
  let y = (x >> 1n) + 1n;
  while (y < z) {
    z = y;
    y = (x / y + y) >> 1n;
  }
  return z;
}

/**
 * Oracle price of currency0 in currency1 as sqrtPriceX96.
 * Port of OracleGuardHook._oracleSqrt, including its two branches.
 *
 * @param usd0 USD price of currency0, 18 decimals (OracleRegistry.tryPriceUsd)
 * @param usd1 USD price of currency1, 18 decimals
 */
export function oracleSqrtPriceX96(usd0: bigint, usd1: bigint, decimals0: number, decimals1: number): bigint {
  const num = usd0 * 10n ** BigInt(decimals1);
  const den = usd1 * 10n ** BigInt(decimals0);
  return num < den << 64n ? sqrt((num * Q192) / den) : sqrt((num * Q96) / den) << 48n;
}

/** sqrtPriceX96 -> human price of token0 in token1, as a float. For display only. */
export function sqrtPriceToPrice(sqrtPriceX96: bigint, decimals0: number, decimals1: number): number {
  const p = Number(sqrtPriceX96) / Number(Q96);
  return p * p * 10 ** (decimals0 - decimals1);
}

/** Human price of token0 in token1 -> sqrtPriceX96. For scripts; loses precision past ~15 digits. */
export function priceToSqrtPriceX96(price: number, decimals0: number, decimals1: number): bigint {
  const raw = price * 10 ** (decimals1 - decimals0);
  return BigInt(Math.floor(Math.sqrt(raw) * 2 ** 48)) << 48n;
}
