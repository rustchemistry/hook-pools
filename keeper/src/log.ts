type Level = 'info' | 'warn' | 'error';

export function log(level: Level, msg: string, data?: Record<string, unknown>) {
  const line = { t: new Date().toISOString(), level, msg, ...data };
  (level === 'error' ? console.error : console.log)(JSON.stringify(line, (_, v) => (typeof v === 'bigint' ? v.toString() : v)));
}
