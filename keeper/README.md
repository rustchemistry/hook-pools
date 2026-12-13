# Keeper

A monitor that runs on a loop and alerts when a guarded pool needs attention:

- oracle feed stale or about to go stale
- pool deviation above a warning level (default: 75% of `maxDeviationBps`)
- market about to close (fees double, trade size limited)

It only reads. It sends no transactions.

```bash
RPC_URL=... HOOK=0x... ORACLE_REGISTRY=0x... SESSION_REGISTRY=0x... \
POOLS=pools.json WEBHOOK_URL=https://... npm start
```

`pools.json` is a list of PoolKey objects. Without `WEBHOOK_URL` alerts go to stdout.
