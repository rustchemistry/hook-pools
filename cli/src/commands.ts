import {
  DEFAULT_GUARD_CONFIG,
  edgeBps,
  formatFee,
  isOpen,
  nextChange,
  NATIVE,
  NYSE_WINTER,
  quoteBest,
  swapFee,
  USDC,
  WETH,
  type Token,
} from '@hookpools/sdk';

const TOKENS: Record<string, Token> = {
  ETH: { address: NATIVE, decimals: 18, symbol: 'ETH' },
  WETH: { address: WETH, decimals: 18, symbol: 'WETH' },
  USDC: { address: USDC, decimals: 6, symbol: 'USDC' },
};

function units(amount: string, decimals: number): bigint {
  const [w, f = ''] = amount.split('.');
  return BigInt(w + f.padEnd(decimals, '0').slice(0, decimals));
}

function human(raw: bigint, decimals: number): string {
  const s = raw.toString().padStart(decimals + 1, '0');
  return `${s.slice(0, -decimals)}.${s.slice(-decimals).slice(0, 6)}`;
}

export async function quote(inSym: string, outSym: string, amount: string) {
  const tIn = TOKENS[inSym.toUpperCase()];
  const tOut = TOKENS[outSym.toUpperCase()];
  if (!tIn || !tOut) throw new Error(`known tokens: ${Object.keys(TOKENS).join(', ')}`);
  const q = await quoteBest(tIn, tOut, units(amount, tIn.decimals));
  for (const x of q.quotes) console.log(`${x.source.padEnd(10)} ${human(x.amountOut, tOut.decimals)} ${tOut.symbol}  (${x.ms} ms)`);
  for (const e of q.errors) console.log(`${e.source.padEnd(10)} error: ${e.message}`);
  const edge = edgeBps(q);
  console.log(`best: ${q.best.source}${edge !== null ? `, +${edge} bps over runner-up` : ''}`);
}

export function fee(devBps: string, side: string, market: string) {
  const f = swapFee(BigInt(devBps), side === 'sell', market === 'open', DEFAULT_GUARD_CONFIG);
  console.log(`fee: ${formatFee(f)} (${f} hundredths of a bip), test-suite config`);
}

export function hours(market: string) {
  if (market !== 'nyse') throw new Error('only "nyse" for now');
  const now = Math.floor(Date.now() / 1000);
  const open = isOpen(NYSE_WINTER, now);
  const next = nextChange(NYSE_WINTER, now);
  console.log(`NYSE (winter hours, no holidays): ${open ? 'open' : 'closed'}`);
  if (next) console.log(`${open ? 'closes' : 'opens'} at ${new Date(next * 1000).toISOString()}`);
}
