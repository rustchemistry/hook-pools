// Quotes from two public aggregators. Same logic as the Hook Pools app (src/app/router/quote.ts).
import { CHAIN_ID } from '../constants';

export type Token = { address: string; decimals: number; symbol?: string };
export type Source = 'kyberswap' | 'velora';

export type Quote = { source: Source; amountIn: bigint; amountOut: bigint; route: unknown; ms: number };
export type QuoteError = { source: Source; message: string };
export type QuoteOptions = { kyberClientId?: string; timeoutMs?: number; sources?: Source[] };

export const QUOTE_DEFAULTS = { kyberClientId: 'hook-pools', timeoutMs: 4000, sources: ['kyberswap', 'velora'] as Source[] };

async function getJson(url: string, init: RequestInit, timeoutMs: number) {
  const res = await fetch(url, { ...init, signal: AbortSignal.timeout(timeoutMs) });
  const body = await res.json().catch(() => null);
  if (!res.ok) throw new Error(`HTTP ${res.status}${body?.message ? ` ${body.message}` : ''}`);
  return body;
}

export async function quoteKyber(tokenIn: Token, tokenOut: Token, amountIn: bigint, o: QuoteOptions = {}): Promise<Quote> {
  const t = Date.now();
  const q = new URLSearchParams({ tokenIn: tokenIn.address, tokenOut: tokenOut.address, amountIn: amountIn.toString() });
  const j = await getJson(
    `https://aggregator-api.kyberswap.com/ethereum/api/v1/routes?${q}`,
    { headers: { 'x-client-id': o.kyberClientId ?? QUOTE_DEFAULTS.kyberClientId } },
    o.timeoutMs ?? QUOTE_DEFAULTS.timeoutMs,
  );
  const s = j?.data?.routeSummary;
  if (!s?.amountOut) throw new Error(j?.message || 'no route');
  return { source: 'kyberswap', amountIn, amountOut: BigInt(s.amountOut), route: j.data, ms: Date.now() - t };
}

export async function quoteVelora(tokenIn: Token, tokenOut: Token, amountIn: bigint, o: QuoteOptions = {}): Promise<Quote> {
  const t = Date.now();
  const q = new URLSearchParams({
    srcToken: tokenIn.address,
    destToken: tokenOut.address,
    srcDecimals: String(tokenIn.decimals),
    destDecimals: String(tokenOut.decimals),
    amount: amountIn.toString(),
    side: 'SELL',
    network: String(CHAIN_ID),
    version: '6.2',
  });
  const j = await getJson(`https://api.paraswap.io/prices?${q}`, {}, o.timeoutMs ?? QUOTE_DEFAULTS.timeoutMs);
  const r = j?.priceRoute;
  if (!r?.destAmount) throw new Error(j?.error || 'no route');
  return { source: 'velora', amountIn, amountOut: BigInt(r.destAmount), route: r, ms: Date.now() - t };
}

export const QUOTERS: Record<Source, typeof quoteKyber> = { kyberswap: quoteKyber, velora: quoteVelora };
