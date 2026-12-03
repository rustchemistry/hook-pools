# @hookpools/sdk

| Module | Mirrors |
| --- | --- |
| `math/deviation` | `OracleGuardHook.deviationFromSqrt` |
| `math/fee` | `OracleGuardHook.swapFee` |
| `math/sqrtPrice` | `OracleGuardHook._oracleSqrt` |
| `sessions` | `SessionRegistry.isOpen` |
| `oracle` | `OracleRegistry.tryPriceUsd` status codes |
| `guard` | Would a swap pass `afterSwap`? |
| `router` | KyberSwap + Velora quotes, best output wins |
| `client` | Reads hook and registry state through viem |

All on-chain values are `bigint`. Fees are in hundredths of a bip (1_000_000 = 100%); deviations are in bps.
