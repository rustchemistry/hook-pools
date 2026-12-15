# SDK guide

## Preview a swap fee

```ts
import { swapFee, DEFAULT_GUARD_CONFIG } from '@hookpools/sdk';

// pool prices token0 1% above the oracle, user sells token0 (toward the oracle), market open
swapFee(100n, true, true, DEFAULT_GUARD_CONFIG); // 5_500n = 0.55%
```

## Will this swap revert?

```ts
import { previewSwap } from '@hookpools/sdk';

const v = previewSwap({ sqrtBefore, sqrtAfter, sqrtOracle, zeroForOne: true, open: true, config });
if (!v.ok) console.log(v.reason); // DeviationTooHigh | TradeTooLargeWhileClosed
```

`sqrtAfter` comes from a quoter or a simulation. `previewSwap` covers one swap; the contract also counts every swap in the same transaction while the market is closed.

## Read a deployed guard

```ts
const client = createHookClient({ rpcUrl, hook, oracleRegistry, sessionRegistry });
const cfg = await client.guardConfig();
const dev = await client.deviationBps(poolKey);
```

No addresses exist yet. Deploy the contracts on an anvil mainnet fork from the main repo and pass those.

## Quotes

```ts
const q = await quoteBest(ETH, USDC, 10n ** 18n);
q.best.source;   // 'kyberswap' | 'velora'
minOut(q.best.amountOut, 50); // 0.5% slippage
```
