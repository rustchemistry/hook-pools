# Hook Pools — contracts

Foundry project for the Oracle Guard hook and the Hook Router.

```
src/
  hooks/      Uniswap v4 hooks (Oracle Guard)
  oracle/     oracle registry (Chainlink feeds + max age)
  sessions/   market hours for tokenized stocks
  router/     Hook Router
  libraries/  shared math
test/         Foundry tests (unit, fuzz, fork)
script/       deploy scripts
```

Toolchain: solc 0.8.26, EVM Cancun (v4 uses transient storage).
Dependencies are git submodules: forge-std, Uniswap v4-periphery (which brings v4-core).

```
git submodule update --init --recursive   # if you cloned with submodules
forge install foundry-rs/forge-std uniswap/v4-periphery   # otherwise
forge test
```

Status: OracleGuardHook v1 (oracle check before the swap, deviation rule after it) and OracleRegistry. No dynamic fee yet. Not deployed.

Fork tests run only with `ETH_RPC_URL` set: `ETH_RPC_URL=... forge test`.
