# Gas and storage notes

## Schedule storage

Each beneficiary uses one `Schedule` struct with total, released, start, cliff, duration, revokedAt, and revoked fields. The two uint256 fields stay first; the four uint64 values and the bool pack into later slots.

## Release path

`release()` reads one schedule, computes `vested`, updates `released`, then calls `token.transfer`. The external transfer happens after the state update.

## Batch notes

`releaseMany` is strict. One missing schedule or one zero releasable amount reverts the whole batch.
