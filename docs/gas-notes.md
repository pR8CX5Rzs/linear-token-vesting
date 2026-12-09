# Gas and storage notes

## Schedule storage

Each beneficiary uses one `Schedule` struct:

| Field | Type | Purpose |
| --- | --- | --- |
| total | uint256 | Full allocation |
| released | uint256 | Tokens already transferred |
| start | uint64 | Vesting start timestamp |
| cliff | uint64 | First release timestamp |
| duration | uint64 | Seconds from start to full vesting |
| revokedAt | uint64 | Stop timestamp, zero before revoke |
| revoked | bool | Revoke flag |

The mapping uses one slot for `total`, one for `released`, and packed slots for the four `uint64` values plus the `bool`. Keep `total` and `released` first to avoid shifting packed fields during normal releases.

## Release path

`release()` reads one schedule, computes `vested`, updates `released`, then calls `token.transfer`. The external transfer happens after the state update, so a reverting token leaves the schedule unchanged.

## Event log

`ScheduleCreated`, `Released`, `BatchReleased`, and `Revoked` are the audit trail. `Released` carries the beneficiary, amount, and block timestamp. `BatchReleased` adds the operator, count, and total amount for cron-style jobs that release several schedules in one transaction. `Revoked` records unvested tokens returned to the owner and is emitted once per schedule.

## Batch notes

`releaseMany` is intentionally strict. One missing schedule or one zero releasable amount reverts the whole batch, which keeps operator jobs predictable. Simulate the batch before sending it if a set of beneficiaries can change.
