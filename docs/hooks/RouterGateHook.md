# RouterGateHook

Only approved routers can swap.

## How it works

The pool admin calls `setRouter`. `beforeSwap` checks `sender`.

**Permissions:** `BEFORE_INITIALIZE`, `BEFORE_SWAP`

## Limits

- Gates routers, not end users.
- Approving a public router opens the pool to everyone using it.

## Try it

```
forge test --mc RouterGateHookTest -vv
POOL_MANAGER=... forge script script/DeployRouterGateHook.s.sol --rpc-url $RPC_URL --broadcast
```

Source: [`src/hooks/RouterGateHook.sol`](../../src/hooks/RouterGateHook.sol). Not audited, not deployed.
