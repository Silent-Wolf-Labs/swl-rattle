# rattle-toolchain

Scripts that build, package and test an **unofficial** distribution of [Anthropic's Rattle](https://github.com/anthropics/rattle) for x86-64 Linux with AVX2. This project is not made or endorsed by Anthropic.

Nothing has been released yet.

| Script | What it does |
|---|---|
| `scripts/bootstrap.sh` | Builds the compiler from the commit in `RATTLE_REVISION`, without a network. Takes hours. |
| `scripts/pack-proofs.sh` | Runs smoke tests, and records the proof results for the logic and library |
| `scripts/notices.sh` | Collects the licenses |
| `scripts/package.sh` | Writes the archive, which is the same each time |
| `scripts/test-consumer.sh cold\|results` | Installs the archive in a clean container, and checks that valid contracts pass and broken ones don't |
| `scripts/scan.sh` | Builds the image, SBOMs and vulnerability reports |
| `scripts/test-image.sh` | Tests the image |
| `scripts/test-full.sh` | Runs upstream's full test suite and the compiler's own proofs. Takes hours. `RATTLE_JOBS=4` uses less memory. |
| `scripts/test-variants.sh` | Runs the suite's slowest test alone, with its temporary files in `RATTLE_SCRATCH`, which should be on an SSD |
| `scripts/lint.sh` | Checks the scripts and workflows |

They need rootless Podman, Python 3 and Git, and run in that order. `RATTLE_WORK` chooses where the builds go, which takes about 30 GB, or up to 100 GB with the full tests.

See [docs/INSTALL.md](docs/INSTALL.md) for how to use the package, [docs/TEST-RESULTS.md](docs/TEST-RESULTS.md) for the results of upstream's tests and [docs/SECURITY-FINDINGS.md](docs/SECURITY-FINDINGS.md) for what the scans found. [docs/RELEASING.md](docs/RELEASING.md) has the release steps.
