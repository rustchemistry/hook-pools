import {
  abs,
  formatBps,
  nextChange,
  ORACLE_STATUS_TEXT,
  OracleStatus,
  secondsUntilStale,
  type GuardConfig,
  type HookClient,
  type PoolKey,
} from '@hookpools/sdk';
import type { Alert } from './alerts.ts';
import type { KeeperConfig } from './config.ts';

const label = (k: PoolKey) => `${k.currency0.slice(0, 8)}/${k.currency1.slice(0, 8)}`;

export async function checkOracles(client: HookClient, pools: PoolKey[], cfg: KeeperConfig, maxAges: Map<string, number>): Promise<Alert[]> {
  const tokens = [...new Set(pools.flatMap((p) => [p.currency0, p.currency1]))];
  const alerts: Alert[] = [];
  for (const token of tokens) {
    const p = await client.price(token);
    if (p.status !== OracleStatus.Ok) {
      alerts.push({ key: `oracle:${token}`, level: 'error', text: `oracle ${token}: ${ORACLE_STATUS_TEXT[p.status as OracleStatus]}, swaps revert` });
      continue;
    }
    const left = secondsUntilStale(p.updatedAt, maxAges.get(token) ?? 3600);
    if (left < cfg.staleWarnSeconds) {
      alerts.push({ key: `stale:${token}`, level: 'warn', text: `oracle ${token} goes stale in ${left}s` });
    }
  }
  return alerts;
}

export async function checkDeviation(client: HookClient, pools: PoolKey[], guard: GuardConfig, cfg: KeeperConfig): Promise<Alert[]> {
  const warnAt = BigInt(Math.floor(Number(guard.maxDeviationBps) * cfg.warnShare));
  const alerts: Alert[] = [];
  for (const pool of pools) {
    const dev = await client.deviationBps(pool);
    if (abs(dev) >= warnAt) {
      const level = abs(dev) > guard.maxDeviationBps ? 'error' : 'warn';
      alerts.push({ key: `dev:${label(pool)}`, level, text: `pool ${label(pool)} is ${formatBps(dev)} from oracle (band ${formatBps(guard.maxDeviationBps)})` });
    }
  }
  return alerts;
}

export async function checkSessions(client: HookClient, pools: PoolKey[]): Promise<Alert[]> {
  const now = Math.floor(Date.now() / 1000);
  const alerts: Alert[] = [];
  for (const token of new Set(pools.flatMap((p) => [p.currency0, p.currency1]))) {
    const s = await client.schedule(token);
    const change = nextChange(s, now);
    if (change !== null && change - now <= 15 * 60) {
      alerts.push({ key: `session:${token}:${change}`, level: 'warn', text: `market for ${token} changes state in ${Math.round((change - now) / 60)} min` });
    }
  }
  return alerts;
}
