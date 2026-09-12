# Deployment checklist

## Before deploy

- Confirm the token uses a standard `transfer` and `balanceOf` surface.
- Fund the ledger with at least the sum of all schedule totals.
- Record the owner address; it can create and revoke schedules.
- Check that every cliff is between `start` and `start + duration`.

## Deploy

1. Compile with `python3 scripts/compile.py --check`.
2. Deploy `LinearTokenVesting` with the token address.
3. Transfer the token allocation to the deployed ledger.
4. Call `contractBalance()` and compare it with the planned total.

## After deploy

- Create schedules one by one and watch `ScheduleCreated` events.
- Verify `vested` and `releasable` for each beneficiary at the cliff.
- Keep the owner key on a separate operational account.
- Run a small release before announcing the schedule.

## Revoke path

`revoke` returns unvested tokens to the owner and stops future accrual. It does not clear tokens already released. Confirm the beneficiary and the unvested amount before sending the transaction.
