# Installing this Rattle toolchain

An **unofficial** build of [Anthropic's Rattle](https://github.com/anthropics/rattle), packaged by Silent Wolf Labs. It is not made or endorsed by Anthropic. Upstream calls Rattle a research preview that is not security audited, so don't use it to verify code that you don't trust.

## You need

- x86-64 Linux with AVX2, and 16 GiB of memory
- gcc, and [Bazelisk](https://bazel.build/install/bazelisk) installed as `bazel`
- A network for the first build. Bazel downloads Bazel 9.3.1, its rules, a Rust toolchain and a few crates.

## Install

```sh
sha256sum --check --ignore-missing SHA256SUMS
mkdir -p ~/.local/opt
tar -xzf rattle-toolchain-v*-linux-x86_64-avx2.tar.gz -C ~/.local/opt
(cd ~/.local/opt/rattle-toolchain-v*/ && sha256sum --check --quiet SHA256SUMS)
```

Versions can sit side by side. To remove one, delete its folder. To go back to one, point your module at its folder.

## Use it from your project

`MODULE.bazel`, with the path where you installed it:

```
bazel_dep(name = "rattle")
local_path_override(module_name = "rattle", path = "/home/you/.local/opt/rattle-toolchain-vX.Y.Z-linux-x86_64-avx2/rattle")
```

`.bazelversion` has to say `9.3.1`. In `BUILD.bazel`:

```
load("@rattle//bazel:rules.bzl", "rattle_binary")
rattle_binary(name = "program", deps = ["@rattle//library/std"])
```

Put your code in `src/main.rt`, and run `bazel build :program`. This proves your program and the standard library, so the first build is slow.

## Optional: recorded proof results

`rattle-proof-results-vX.Y.Z.tar.gz` has the results of proving Rattle's logic and standard library, so that your first build can skip that. **If you use it, you trust our results, since nothing checks them again.** Your own code is still proved.

```sh
tar -xzf rattle-proof-results-v*.tar.gz -C ~/.local/opt/rattle-toolchain-v*/rattle/build
bazel build --define checked=take :program
```

## What you are trusting

The `rattle` executable is not itself verified. A proof also relies on AnTT, the compiler's front end, the model of x86 and Linux, and Bazel. Read `rattle/docs/THREAT_MODEL.md`. `build-manifest.json` has the upstream commit and the compiler's SHA-256, and `notices/` has the licenses.
