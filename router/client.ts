import { createPublicClient, http, type PublicClient } from 'viem';
import { mainnet } from 'viem/chains';
import { oracleGuardHookAbi, oracleRegistryAbi, sessionRegistryAbi } from './abis';
import type { OraclePrice } from './oracle';
import type { Address, GuardConfig, PoolKey, Schedule } from './types';

export interface HookClientOptions {
  rpcUrl: string;
  hook: Address;
  oracleRegistry: Address;
  sessionRegistry: Address;
}

export interface HookClient {
  rpc: PublicClient;
  guardConfig(): Promise<GuardConfig>;
  deviationBps(key: PoolKey): Promise<bigint>;
  marketOpen(key: PoolKey): Promise<boolean>;
  price(token: Address): Promise<OraclePrice>;
  schedule(token: Address): Promise<Schedule | null>;
}

/** Read-only access to a deployed Oracle Guard. Hook Pools is not deployed yet: use a local fork. */
export function createHookClient(o: HookClientOptions): HookClient {
  const rpc = createPublicClient({ chain: mainnet, transport: http(o.rpcUrl) });

  async function guardConfig(): Promise<GuardConfig> {
    const read = (functionName: 'maxDeviationBps' | 'baseFee' | 'feeSlopeBps' | 'maxFee' | 'closedFeeMultiplierBps' | 'closedMaxMoveBps') =>
      rpc.readContract({ address: o.hook, abi: oracleGuardHookAbi, functionName }).then((v) => BigInt(v));
    const [maxDeviationBps, baseFee, feeSlopeBps, maxFee, closedFeeMultiplierBps, closedMaxMoveBps] = await Promise.all([
      read('maxDeviationBps'), read('baseFee'), read('feeSlopeBps'), read('maxFee'), read('closedFeeMultiplierBps'), read('closedMaxMoveBps'),
    ]);
    return { maxDeviationBps, baseFee, feeSlopeBps, maxFee, closedFeeMultiplierBps, closedMaxMoveBps };
  }

  async function deviationBps(key: PoolKey): Promise<bigint> {
    return rpc.readContract({ address: o.hook, abi: oracleGuardHookAbi, functionName: 'deviationBps', args: [key] });
  }

  async function marketOpen(key: PoolKey): Promise<boolean> {
    return rpc.readContract({ address: o.hook, abi: oracleGuardHookAbi, functionName: 'marketOpen', args: [key] });
  }

  async function price(token: Address): Promise<OraclePrice> {
    const [status, p, updatedAt] = await rpc.readContract({
      address: o.oracleRegistry,
      abi: oracleRegistryAbi,
      functionName: 'tryPriceUsd',
      args: [token],
    });
    return { status, price: p, updatedAt: Number(updatedAt) };
  }

  async function schedule(token: Address): Promise<Schedule | null> {
    const [open, close, utcOffset, days, set] = await rpc.readContract({
      address: o.sessionRegistry,
      abi: sessionRegistryAbi,
      functionName: 'schedules',
      args: [token],
    });
    return set ? { open, close, utcOffset, days } : null;
  }

  return { rpc: rpc as PublicClient, guardConfig, deviationBps, marketOpen, price, schedule };
}
