# The math

All of it mirrors `OracleGuardHook.sol`. Integer division truncates toward zero in both Solidity and `bigint`, so results match exactly.

## Deviation

Pool and oracle prices are compared as sqrtPriceX96 values:

```
p/r − 1 = (sp − sr)(sp + sr) / sr²
```

Computed in steps of 1e-8 and reported in bps, saturating at ±1e14 bps.

## Fee

```
base   = open ? baseFee : baseFee × closedFeeMultiplierBps / 10_000
fee    = base + (towardOracle ? |dev| × feeSlopeBps / 100 : 0)
fee    = min(fee, maxFee)
```

Units: fees in hundredths of a bip (1_000_000 = 100%), deviation in bps.

With the test-suite parameters (base 0.05%, slope 0.5x, cap 1%, closed 2x):

| deviation | direction | market | fee |
| --- | --- | --- | --- |
| 0 | any | open | 0.05% |
| +100 bps | toward | open | 0.55% |
| +100 bps | away | open | 0.05% |
| +100 bps | toward | closed | 0.60% |
| +10 000 bps | toward | open | 1.00% (cap) |

## Market hours

A schedule is open/close seconds after local midnight, a UTC offset and a 7-bit weekday mask (bit 0 = Monday). The weekday is `(floor(local / 86400) + 3) mod 7`, because 1970-01-01 was a Thursday. Holidays and DST are not modelled; the owner updates the offset.
