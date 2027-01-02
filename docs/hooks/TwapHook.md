# TwapHook

A time-weighted average tick others can read.

## How it works

One observation per block, taken before the first swap, in a 128-slot ring buffer.

**Permissions:** `AFTER_INITIALIZE`, `BEFORE_SWAP`

## Limits

- History length depends on how often the pool trades.
- Do not use a thin pool as a price source for anything valuable.

## Try it

```
forge test --mc TwapHookTest -vv
POOL_MANAGER=... forge script script/DeployTwapHook.s.sol --rpc-url $RPC_URL --broadcast
```

Source: [`src/hooks/TwapHook.sol`](../../src/hooks/TwapHook.sol). Not audited, not deployed.
