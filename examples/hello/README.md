# hello

The smallest Rattle program we could make. It promises to exit with 42, and Rattle builds it only if it can prove that.

```rust
// Exits with 42, and is proved to.
#[total]
fn main() -> u8
    ensures { result ≡ 42 }
{
    17 + 25
}
```

| File | What it is |
|---|---|
| `src/main.rt` | The program |
| `proofs/Lib.antt` | Lets Rattle prove simple promises like this one by itself |
| `BUILD.bazel` | Says to build `src/` as a program named `hello` |
| `MODULE.bazel`, `.bazelversion` | Where Rattle is, and which Bazel to use |
| `demo.sh` | Builds and runs it, then breaks it to show the build refusing it |

## In the container

From a copy of this repository:

```sh
git clone https://github.com/Silent-Wolf-Labs/swl-rattle
cd swl-rattle
podman run -it -v "$PWD/examples/hello:/work/hello" -w /work/hello \
  ghcr.io/silent-wolf-labs/swl-rattle:v0.1.2
```

Docker works the same way: write `docker` for `podman`. Then, inside the container:

```sh
./demo.sh
```

Or one step at a time:

```sh
bazel build :hello
bazel-bin/hello; echo $?     # 42
```

Now change `17 + 25` to `17 + 24` in `src/main.rt`, and build again. Rattle refuses it:

```
error: `main` has goals that its tactic doesn't prove
    goal returns, line 6 : ⟦result ≡ 42⟧ where result = 17 + 24
```

The first build takes a minute or two, because it also proves Rattle's core library. Later builds take seconds.

## With the tar file

You need gcc and [Bazelisk](https://bazel.build/install/bazelisk) installed as `bazel`. Tell Bazel where you unpacked swl-rattle, in a file named `user.bazelrc` in this folder:

```
common --override_module=rattle=/home/you/.local/opt/swl-rattle-v0.1.2-linux-x86_64-avx2/rattle
```

Then run `./demo.sh`, or build it as above.
