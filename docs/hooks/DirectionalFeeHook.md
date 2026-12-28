# DirectionalFeeHook

A separate fee for each swap direction.

## How it works

Both start at 0.30%. The pool admin changes them with `setFees`, capped at 5%. Needs a dynamic-fee pool.

**Permissions:** `BEFORE_INITIALIZE`, `BEFORE_SWAP`

## Limits

- The admin can change fees at any time, with no delay.

## Try it

```
forge test --mc DirectionalFeeHookTest -vv
POOL_MANAGER=... forge script script/DeployDirectionalFeeHook.s.sol --rpc-url $RPC_URL --broadcast
```

Source: [`src/hooks/DirectionalFeeHook.sol`](../../src/hooks/DirectionalFeeHook.sol). Not audited, not deployed.
