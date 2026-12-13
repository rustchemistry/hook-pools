import { createHookClient } from '@hookpools/sdk';
import { Alerter } from './alerts.ts';
import { checkDeviation, checkOracles, checkSessions } from './checks.ts';
import { loadConfig } from './config.ts';
import { log } from './log.ts';

const cfg = loadConfig();
const client = createHookClient(cfg);
const alerter = new Alerter(cfg.webhookUrl);

const guard = await client.guardConfig();
log('info', 'keeper started', { pools: cfg.pools.length, guard });

async function tick() {
  try {
    const alerts = [
      ...(await checkOracles(client, cfg.pools, cfg, new Map())),
      ...(await checkDeviation(client, cfg.pools, guard, cfg)),
      ...(await checkSessions(client, cfg.pools)),
    ];
    await alerter.update(alerts);
    log('info', 'tick', { alerts: alerts.length });
  } catch (e) {
    log('error', 'tick failed', { error: String(e) });
  }
}

await tick();
setInterval(tick, cfg.intervalMs);
