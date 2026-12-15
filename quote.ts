// npx tsx examples/quote.ts
import { edgeBps, NATIVE, quoteBest, USDC } from '@hookpools/sdk';

const q = await quoteBest({ address: NATIVE, decimals: 18 }, { address: USDC, decimals: 6 }, 10n ** 18n);
console.log(`1 ETH -> ${Number(q.best.amountOut) / 1e6} USDC via ${q.best.source}`);
console.log(`edge over runner-up: ${edgeBps(q) ?? 'n/a'} bps`);
