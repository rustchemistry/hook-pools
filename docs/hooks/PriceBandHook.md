# PriceBandHook

A per-block circuit breaker on price moves.

## How it works

The tick at the first swap of a block is the anchor. Any swap ending more than `MAX_TICKS` away reverts.

**Permissions:** `BEFORE_SWAP`, `AFTER_SWAP`

## Limits

- A real market move must also wait: at most `MAX_TICKS` per block.
- Removing liquidity can make later swaps hit the band sooner.

## Try it

```
forge test --mc PriceBandHookTest -vv
POOL_MANAGER=... MAX_TICKS=... forge script script/DeployPriceBandHook.s.sol --rpc-url $RPC_URL --broadcast
```

Source: [`src/hooks/PriceBandHook.sol`](../../src/hooks/PriceBandHook.sol). Not audited, not deployed.
