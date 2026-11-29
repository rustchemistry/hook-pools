// Live check of the Hook Router quote module against the real aggregator APIs.
// node --experimental-strip-types scripts/quote-check.mjs
import { NATIVE, quoteBest, edgeBps } from '../src/app/router/quote.ts';

const T = {
  ETH: { address: NATIVE, decimals: 18, symbol: 'ETH' },
  USDC: { address: '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48', decimals: 6, symbol: 'USDC' },
  WBTC: { address: '0x2260FAC5E5542a773Aa44fBCfeDf7C193bc2C599', decimals: 8, symbol: 'WBTC' },
  PEPE: { address: '0x6982508145454Ce325dDbE47a25d4ec3d2311933', decimals: 18, symbol: 'PEPE' },
  LINK: { address: '0x514910771AF9Ca656af840dff83E8264EcF986CA', decimals: 18, symbol: 'LINK' },
};
const trades = [
  ['ETH', 'USDC', 1],
  ['ETH', 'USDC', 100],
  ['USDC', 'WBTC', 10_000],
  ['USDC', 'PEPE', 5_000],
  ['ETH', 'LINK', 1],
];
const units = (x, d) => (BigInt(Math.round(x * 1e6)) * 10n ** BigInt(d)) / 1_000_000n;
const fmt = (raw, d) => (Number(raw) / 10 ** d).toPrecision(8);

for (const [a, b, x] of trades) {
  const label = `${x} ${a} -> ${b}`.padEnd(22);
  try {
    const q = await quoteBest(T[a], T[b], units(x, T[a].decimals), { kyberClientId: process.env.KYBER_CLIENT_ID ?? 'test-client' });
    const others = q.quotes.slice(1).map((o) => `${o.source} ${fmt(o.amountOut, T[b].decimals)}`).join(', ');
    const errs = q.errors.map((e) => `${e.source} failed (${e.message})`).join(', ');
    const edge = edgeBps(q);
    console.log(
      `${label} best: ${q.best.source} ${fmt(q.best.amountOut, T[b].decimals)} ${T[b].symbol} in ${q.best.ms}ms` +
        (others ? ` | ${others}` : '') +
        (edge !== null ? ` | edge ${edge} bps` : '') +
        (errs ? ` | ${errs}` : ''),
    );
  } catch (e) {
    console.log(`${label} ${e.message}`);
  }
}
