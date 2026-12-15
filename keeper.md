# Keeper guide

The keeper is a read-only loop. Each tick it:

1. Reads `tryPriceUsd` for every token in the configured pools. A status other than `Ok` means every swap in that pool reverts: alert level `error`.
2. Reads `deviationBps` for every pool. Above `WARN_SHARE × maxDeviationBps` it warns; above the band it escalates.
3. Reads market schedules and warns 15 minutes before a session opens or closes.

Alerts are sent once and followed by a "resolved" message when they clear.

Run it next to an RPC you trust; public RPCs rate-limit a loop that runs every minute.
