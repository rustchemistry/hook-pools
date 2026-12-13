import { log } from './log.ts';

export interface Alert {
  key: string;
  level: 'warn' | 'error';
  text: string;
}

/** Sends each alert once until it clears, so a stuck pool doesn't post every minute. */
export class Alerter {
  private active = new Set<string>();

  constructor(private webhookUrl: string | null) {}

  async update(alerts: Alert[]) {
    const now = new Set(alerts.map((a) => a.key));
    for (const a of alerts) {
      if (this.active.has(a.key)) continue;
      this.active.add(a.key);
      await this.send(`${a.level === 'error' ? '🔴' : '🟡'} ${a.text}`);
    }
    for (const k of [...this.active]) {
      if (!now.has(k)) {
        this.active.delete(k);
        await this.send(`🟢 resolved: ${k}`);
      }
    }
  }

  private async send(text: string) {
    log('warn', text);
    if (!this.webhookUrl) return;
    try {
      await fetch(this.webhookUrl, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ content: text, text }),
      });
    } catch (e) {
      log('error', 'webhook failed', { error: String(e) });
    }
  }
}
