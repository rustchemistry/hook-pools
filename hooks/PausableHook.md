# PausableHook

Lets the pool admin pause swaps and new liquidity.

## How it works

`setPaused` flips one flag per pool. Removal has no permission bit, so it can never be blocked.

**Permissions:** `BEFORE_INITIALIZE`, `BEFORE_ADD_LIQUIDITY`, `BEFORE_SWAP`

## Limits

- Traders must trust the admin not to pause at a bad moment.

## Try it

```
forge test --mc PausableHookTest -vv
POOL_MANAGER=... forge script script/DeployPausableHook.s.sol --rpc-url $RPC_URL --broadcast
```

Source: [`src/hooks/PausableHook.sol`](../../src/hooks/PausableHook.sol). Not audited, not deployed.
