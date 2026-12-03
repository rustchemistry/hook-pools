  export type Address = `0x${string}`;

/** Constructor parameters of OracleGuardHook. */
export interface GuardConfig {
  /** Allowed pool vs oracle distance, bps. */
  maxDeviationBps: bigint;
  /** Hundredths of a bip (500 = 0.05%). */
  baseFee: bigint;
  /** Extra fee per bp of deviation toward the oracle, bps (5_000 = 0.5x). */
  feeSlopeBps: bigint;
  /** Hundredths of a bip. */
  maxFee: bigint;
  /** Base fee multiplier while the market is closed, bps (20_000 = 2x). */
  closedFeeMultiplierBps: bigint;
  /** Max price move per transaction while closed, bps. */
  closedMaxMoveBps: bigint;
}

/** SessionRegistry.Schedule */
export interface Schedule {
  /** Seconds after local midnight, inclusive. */
  open: number;
  /** Seconds after local midnight, exclusive. */
  close: number;
  /** Seconds east of UTC. */
  utcOffset: number;
  /** Bit 0 = Monday ... bit 6 = Sunday. */
  days: number;
}

export interface PoolKey {
  currency0: Address;
  currency1: Address;
  fee: number;
  tickSpacing: number;
  hooks: Address;
}
