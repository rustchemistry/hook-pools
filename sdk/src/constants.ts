import type { Address, GuardConfig } from './types';

export const CHAIN_ID = 1;
export const NATIVE: Address = '0xEeeeeEeeeEeEeeEeEeEeeEEEeeeeEeeeeeeeEEeE';
export const WETH: Address = '0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2';
export const USDC: Address = '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48';

/** v4 dynamic fee flag for PoolKey.fee. */
export const DYNAMIC_FEE_FLAG = 0x800000;

/** Hook Pools contracts. Empty until deployed. */
export const ADDRESSES: Record<'oracleGuardHook' | 'oracleRegistry' | 'sessionRegistry' | 'hookRouter', Address | null> = {
  oracleGuardHook: null,
  oracleRegistry: null,
  sessionRegistry: null,
  hookRouter: null,
};

/** Parameters used by the contract test suite. Not a deployed configuration. */
export const DEFAULT_GUARD_CONFIG: GuardConfig = {
  maxDeviationBps: 120n,
  baseFee: 500n,
  feeSlopeBps: 5_000n,
  maxFee: 10_000n,
  closedFeeMultiplierBps: 20_000n,
  closedMaxMoveBps: 50n,
};

export const DAY = 86_400;
export const WEEKDAYS = 0b0011111;

/** NYSE regular hours in New York winter time (UTC-5). */
export const NYSE_WINTER = { open: 9.5 * 3600, close: 16 * 3600, utcOffset: -5 * 3600, days: WEEKDAYS };
