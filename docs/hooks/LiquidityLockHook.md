# LiquidityLockHook

Holds liquidity for a while after it is added, against just-in-time liquidity.

## How it works

Each add sets `unlockAt = now + LOCK_PERIOD`. Fee collection is always allowed.

**Permissions:** `AFTER_ADD_LIQUIDITY`, `BEFORE_REMOVE_LIQUIDITY`

## Limits

- Adding to a position restarts its lock.
- Behind a shared router, use distinct salts or other users can restart your lock.

## Try it

```
forge test --mc LiquidityLockHookTest -vv
POOL_MANAGER=... LOCK_PERIOD=... forge script script/DeployLiquidityLockHook.s.sol --rpc-url $RPC_URL --broadcast
```

Source: [`src/hooks/LiquidityLockHook.sol`](../../src/hooks/LiquidityLockHook.sol). Not audited, not deployed.
