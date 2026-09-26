# linear-token-vesting

A self-contained Solidity vesting ledger for linear token releases with a cliff, batch release, and revoke events.

## Quick start

```sh
python3 scripts/compile.py --check
```

The helper writes ABI and bytecode into `build/`. It does not fetch packages or run a framework.

## Compile helper reference

| Flag or variable | Default | Meaning |
| --- | --- | --- |
| `--check` | off | Label the run as a check after compiling every source |
| `--out DIR` | `build` | Output directory for ABI and bytecode files |
| `--solc PATH` | `solc` | Compiler binary |
| `SOLC_BIN` | `solc` | Environment fallback for the compiler binary |

Exit codes:

| Code | Meaning |
| --- | --- |
| 0 | All sources compiled |
| 2 | No Solidity source files found |
| other | Compiler returned a failure |

## Contract calls

| Call | Purpose |
| --- | --- |
| `createSchedule(...)` | Owner adds one beneficiary schedule |
| `vested(addr)` | View accrued tokens at the current timestamp |
| `releasable(addr)` | View tokens not yet released |
| `release()` | Beneficiary releases its vested tokens |
| `releaseMany(addrs)` | Release several schedules in one transaction |
| `revoke(addr)` | Owner stops vesting and returns unvested tokens |

Example schedule input:

```text
beneficiary = 0x1111111111111111111111111111111111111111
total       = 1200e18
start       = 1700000000
cliff       = 1702592000
duration    = 31536000
```

The first call before `cliff` returns `0` from `vested`. After the cliff, the result grows linearly until `start + duration`.

## Checks

```sh
python3 scripts/compile.py --check
solc --bin --abi contracts/LinearVesting.sol
```

There is no package manager step. A clean compiler run is the test gate for this single-contract repository.

## Limits

The ledger does not mint tokens. Fund the contract before releases, and keep the token transfer surface compatible with standard ERC20 `transfer` and `balanceOf` calls.
