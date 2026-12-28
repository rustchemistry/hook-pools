# VolatilityFeeHook

A fee that rises when the price moves within a block.

## How it works

The first swap of a block stores the tick. Later swaps pay 0.05% plus 0.002% per tick moved, up to 2%. Needs a dynamic-fee pool.

**Permissions:** `BEFORE_INITIALIZE`, `BEFORE_SWAP`

## Limits

- The first swap of a block always pays the base fee, however large.
- Resets every block, so it does not see slow moves.

## Try it

```
forge test --mc VolatilityFeeHookTest -vv
POOL_MANAGER=... forge script script/DeployVolatilityFeeHook.s.sol --rpc-url $RPC_URL --broadcast
```

Source: [`src/hooks/VolatilityFeeHook.sol`](../../src/hooks/VolatilityFeeHook.sol). Not audited, not deployed.
