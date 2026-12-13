config.tsimport { readFileSync } from 'node:fs';
import type { Address, PoolKey } from '@hookpools/sdk';

export interface KeeperConfig {
  rpcUrl: string;
  hook: Address;
  oracleRegistry: Address;
  sessionRegistry: Address;
  pools: PoolKey[];
  webhookUrl: string | null;
  intervalMs: number;
  /** Warn when |deviation| passes this share of maxDeviationBps. */
  warnShare: number;
  /** Warn when a feed will be stale within this many seconds. */
  staleWarnSeconds: number;
}

function need(name: string): string {
  const v = process.env[name];
  if (!v) throw new Error(`missing env ${name}`);
  return v;
}

export function loadConfig(): KeeperConfig {
  return {
    rpcUrl: need('RPC_URL'),
    hook: need('HOOK') as Address,
    oracleRegistry: need('ORACLE_REGISTRY') as Address,
    sessionRegistry: need('SESSION_REGISTRY') as Address,
    pools: JSON.parse(readFileSync(process.env.POOLS ?? 'pools.json', 'utf8')),
    webhookUrl: process.env.WEBHOOK_URL ?? null,
    intervalMs: Number(process.env.INTERVAL_MS ?? 60_000),
    warnShare: Number(process.env.WARN_SHARE ?? 0.75),
    staleWarnSeconds: Number(process.env.STALE_WARN_SECONDS ?? 600),
  };
}
