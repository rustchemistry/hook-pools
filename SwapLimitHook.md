# SwapLimitHook

Caps the size of a single swap.

## How it works

The pool admin calls `setLimit`. `beforeSwap` reverts with `SwapTooLarge` above it. 0 means no limit.

**Permissions:** `BEFORE_INITIALIZE`, `BEFORE_SWAP`

## Limits

- Per swap, not per transaction: a trader can split.
- The limit is in raw units of the specified token.

## Try it

```
forge test --mc SwapLimitHookTest -vv
POOL_MANAGER=... forge script script/DeploySwapLimitHook.s.sol --rpc-url $RPC_URL --broadcast
```

Source: [`src/hooks/SwapLimitHook.sol`](../../src/hooks/SwapLimitHook.sol). Not audited, not deployed.
