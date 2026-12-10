/** OracleRegistry.Status */
export enum OracleStatus {
  Ok = 0,
  NotSet = 1,
  BadAnswer = 2,
  Stale = 3,
  FromFuture = 4,
}

export const ORACLE_STATUS_TEXT: Record<OracleStatus, string> = {
  [OracleStatus.Ok]: 'ok',
  [OracleStatus.NotSet]: 'no feed configured',
  [OracleStatus.BadAnswer]: 'feed returned zero or negative price',
  [OracleStatus.Stale]: 'feed is older than maxAge',
  [OracleStatus.FromFuture]: 'feed timestamp is in the future',
};

export interface OraclePrice {
  status: OracleStatus;
  /** USD, 18 decimals. */
  price: bigint;
  updatedAt: number;
}

/** Seconds until a feed becomes stale, or 0 if it already is. */
export function secondsUntilStale(updatedAt: number, maxAge: number, now = Math.floor(Date.now() / 1000)): number {
  return Math.max(0, updatedAt + maxAge - now);
}

export function formatUsd(price18: bigint, digits = 2): string {
  const whole = price18 / 10n ** 18n;
  const frac = (price18 % 10n ** 18n).toString().padStart(18, '0').slice(0, digits);
  return `$${whole.toLocaleString('en-US')}${digits ? '.' + frac : ''}`;
}
