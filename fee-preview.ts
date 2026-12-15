// Fee table for a range of deviations, using the contract test-suite parameters.
import { DEFAULT_GUARD_CONFIG, formatFee, swapFee } from '@hookpools/sdk';

console.log('dev bps | toward, open | away, open | toward, closed');
for (const dev of [0n, 25n, 50n, 100n, 120n, 500n, 2_000n]) {
  const row = [
    swapFee(dev, true, true, DEFAULT_GUARD_CONFIG),
    swapFee(dev, false, true, DEFAULT_GUARD_CONFIG),
    swapFee(dev, true, false, DEFAULT_GUARD_CONFIG),
  ].map(formatFee);
  console.log(`${dev.toString().padStart(7)} | ${row.join(' | ')}`);
}
