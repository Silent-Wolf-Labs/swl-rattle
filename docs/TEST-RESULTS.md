# Upstream test results

Upstream's own tests and compiler proofs, run on 2026-12-19 against the compiler in this package. No test failed because of the compiler, and every test passed in the end.

- Rattle commit: `3237c1496bb7566637d2bacf51c67d8c984d4e56`
- Compiler SHA-256: `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`
- Machine: Ryzen 9 7900X, 64 GB of memory, Ubuntu 24.04 container with a 48 GiB limit, 20 threads and no network

| Tests | Passed | Command |
|---|---|---|
| Full suite, `//...` with `checked=off` | 4,092 of 4,092, over two runs | `scripts/test-full.sh suite`, `scripts/test-variants.sh` |
| The compiler's own proofs | 307 of 307, over two runs | `RATTLE_JOBS=4 scripts/test-full.sh compiler-proofs` |

## Interrupted runs

- **`//tests/programs:variants_test` was stopped by hand after 86 minutes**, so the first suite run reports 4,091 passed and 1 failed. The test copies about 7 GB for each of 45 programs, and on a 5400 rpm disk it would have passed its 3-hour limit. Run again in full with its temporary files on an SSD, it passed in 21 minutes: 116 harmless edits still proved, and 290 broken variants were refused for the expected reason.
- **The first run of the compiler proofs was killed by `systemd-oomd`** after 240 tests had passed. Several large proofs had run at once, and the container was using 36 GB. The second run did at most 4 steps at once. It reused those 240 results from Bazel's cache and ran the other 67.

## Limits

- These ran on one machine, in containers.
- They are upstream's tests. Passing them doesn't show that Rattle has no bugs.
