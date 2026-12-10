import { QUOTERS, QUOTE_DEFAULTS, type Quote, type QuoteError, type QuoteOptions, type Token } from './quote';

export type BestQuote = { best: Quote; quotes: Quote[]; errors: QuoteError[] };

export class NoQuoteError extends Error {
  constructor(public errors: QuoteError[]) {
    super('No aggregator returned a quote: ' + errors.map((e) => `${e.source}: ${e.message}`).join('; '));
  }
}

/** Orders quotes by output, largest first. */
export function rankQuotes(quotes: Quote[]): Quote[] {
  return [...quotes].sort((a, b) => (b.amountOut > a.amountOut ? 1 : b.amountOut < a.amountOut ? -1 : 0));
}

/** Asks every source in parallel; resolves with the largest output or throws NoQuoteError. */
export async function quoteBest(tokenIn: Token, tokenOut: Token, amountIn: bigint, o: QuoteOptions = {}): Promise<BestQuote> {
  if (amountIn <= 0n) throw new Error('amountIn must be > 0');
  if (tokenIn.address.toLowerCase() === tokenOut.address.toLowerCase()) throw new Error('same token');
  const sources = o.sources ?? QUOTE_DEFAULTS.sources;
  const settled = await Promise.allSettled(sources.map((s) => QUOTERS[s](tokenIn, tokenOut, amountIn, o)));

  const quotes: Quote[] = [];
  const errors: QuoteError[] = [];
  settled.forEach((r, i) => {
    if (r.status === 'fulfilled') quotes.push(r.value);
    else errors.push({ source: sources[i], message: r.reason instanceof Error ? r.reason.message : String(r.reason) });
  });
  if (quotes.length === 0) throw new NoQuoteError(errors);
  const ranked = rankQuotes(quotes);
  return { best: ranked[0], quotes: ranked, errors };
}

/** Best vs runner-up, in bps of the runner-up. */
export function edgeBps(q: { quotes: Quote[] }): number | null {
  if (q.quotes.length < 2) return null;
  const [a, b] = q.quotes;
  return Number(((a.amountOut - b.amountOut) * 1_000_000n) / b.amountOut) / 100;
}

/** Minimum output after slippage, slippage in bps. */
export function minOut(amountOut: bigint, slippageBps: number): bigint {
  return (amountOut * BigInt(10_000 - slippageBps)) / 10_000n;
}
