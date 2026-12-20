# Security findings for v0.1.1

Scanned on 2026-12-20. This is a dependency and image scan with an explanation of each finding. It is not an audit, and it says nothing about flaws in Rattle's proof checker, front end or compiler. Upstream lists its own known holes in `rattle/docs/THREAT_MODEL.md`.

## The compiler and `antt`

`scripts/advisories.py` looked up the 18 crates that are linked into `rattle` and `antt` at osv.dev, and `cargo-deny` 0.20.2 gave the same advisories for AnTT's lock file. Trivy found none of these, so a clean Trivy report alone means little here.

| Advisory | Crate | Needs | In this build |
|---|---|---|---|
| RUSTSEC-2026-0649 | serde_json 1.0.151 | The `raw_value` feature | Not enabled |
| RUSTSEC-2026-0650 | serde_json 1.0.151 | The `raw_value` feature, according to upstream issue 149 | Not enabled |
| RUSTSEC-2026-0659 | serde_json 1.0.151 | JSON read into a map with `bool` keys | No such type in `antt/crates` |

We checked the enabled features with `cargo tree` and searched the source for such maps. We did not try to exploit them in `rattle`. `antt lsp` reads JSON from the editor, so we sent it arrays nested up to 5 million deep. It refused them with an error and did not crash. `serde_core` 1.0.229 is also yanked from crates.io, which is not an advisory.

We ship upstream's pinned versions, since a fix would change the compiler and it would no longer match the hash that others get from the same source.

Not covered: no advisory database was searched for musl 1.2.5 or the Rust standard library, which are linked too.

## The image

Trivy 0.77.0 found no secrets and nothing that has a fixed version available.

| Packages | Critical | High | Medium | Low |
|---|---|---|---|---|
| `linux-libc-dev` (header files; the image has no kernel) | 43 | 595 | 858 | 1114 |
| Everything else | 0 | 0 | 236 | 5 |

Bazel was not examined beyond what Trivy recognizes in the image. Bazel also downloads a Rust toolchain, build rules and crates on first use, which are not in the image and were not scanned.

## Proof results

`swl-rattle-proof-results` is trusted input. Check its SHA-256 before you unpack it, or leave it out and let Bazel prove the library.

Our tests cut the files short, and separately changed the contents of well-formed ones. The build refused both. Upstream's script names each entry by a hash of its step's inputs, so a change breaks the steps that build on it. It doesn't hash an entry's own contents, so someone who also renamed the later entries could probably get a change accepted. We didn't try that.

## Isolation

In our containers, Bazel used its `processwrapper-sandbox`, which doesn't cut off the network or hide the rest of the container's files.
