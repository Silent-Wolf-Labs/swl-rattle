# swl-rattle

An **unofficial**, ready-built copy of [Anthropic's Rattle](https://github.com/anthropics/rattle) for x86-64 Linux with AVX2, and the scripts that build, package and test it. This project is not made or endorsed by Anthropic.

Rattle is a programming language that looks like Rust. You write what a function must do next to its code, and it builds only if that is proved for every input. The proofs are in AnTT, a proof assistant that comes with it. Building the compiler from source takes hours, and this saves you that.

```rust
#[total]
fn larger(x: u8, y: u8) -> u8
    ensures { result ≡ specs.larger x y }
{
    if x < y { y } else { x }
}
```

Change `<` to `>`, and it no longer builds. The whole example is in [tests/consumer](tests/consumer).

## Try it with Docker

```sh
git clone https://github.com/Silent-Wolf-Labs/swl-rattle
cd swl-rattle
docker run -it -v "$PWD/examples/hello:/work/hello" -w /work/hello \
  ghcr.io/silent-wolf-labs/swl-rattle:v0.1.2
```

Then, inside the container:

```sh
./demo.sh
```

It builds and runs a program that is proved to exit with 42, then breaks the program to show Rattle refusing to build it. The first build takes a minute or two. Podman works the same way: write `podman` for `docker`. [examples/hello](examples/hello) explains each step.

## Install

You need 16 GiB of memory, gcc, and [Bazelisk](https://bazel.build/install/bazelisk) installed as `bazel`.

```sh
curl -fLO https://github.com/Silent-Wolf-Labs/swl-rattle/releases/download/v0.1.2/swl-rattle-v0.1.2-linux-x86_64-avx2.tar.gz
curl -fLO https://github.com/Silent-Wolf-Labs/swl-rattle/releases/download/v0.1.2/SHA256SUMS
sha256sum --check --ignore-missing SHA256SUMS
mkdir -p ~/.local/opt
tar -xzf swl-rattle-v0.1.2-linux-x86_64-avx2.tar.gz -C ~/.local/opt
```

Then follow [docs/INSTALL.md](docs/INSTALL.md) to use it from your project.

[v0.1.2](https://github.com/Silent-Wolf-Labs/swl-rattle/releases/tag/v0.1.2) is a prerelease. Its page says how to check the signatures, which needs a `gh` that has the `attestation` command. Ubuntu 24.04's own package, 2.45, doesn't. Newer ones are at [cli.github.com](https://cli.github.com). The `v0.1.0` tag was never released, because its image test failed.

## Made with it

- [rattle-gtpu-comparison](https://github.com/Silent-Wolf-Labs/rattle-gtpu-comparison): compares Rattle with C and Rust, using a small GTP-U encoder and decoder
- [rattle-pcap](https://github.com/Silent-Wolf-Labs/rattle-pcap): reads packet captures

## Build it yourself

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

## License

Copyright 2026 Silent Wolf Labs. The scripts and documents here are licensed under the [Apache License 2.0](LICENSE). Rattle has its own license, and the package's `notices` folder has that and those of the other parts.
