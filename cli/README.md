# hook CLI

```bash
hook quote ETH USDC 1          # best quote from KyberSwap and Velora
hook fee 100 sell open         # fee for a swap at +100 bps deviation, selling token0, market open
hook hours nyse                # is NYSE open, when does it change
```

`quote` calls public aggregator APIs. `fee` and `hours` run offline.
