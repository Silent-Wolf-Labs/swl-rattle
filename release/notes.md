An **unofficial** build of [Anthropic's Rattle](https://github.com/anthropics/rattle) for x86-64 Linux with AVX2, packaged by Silent Wolf Labs. It is not made or endorsed by Anthropic. Upstream calls Rattle a research preview that is not security audited.

| File | What it is |
|---|---|
| `swl-rattle-v0.1.2-linux-x86_64-avx2.tar.gz` | The compiler, `antt` with its language server, libraries, licenses and `INSTALL.md`. Start here. |
| `swl-rattle-proof-results-v0.1.2.tar.gz` | Optional. Saves proving the standard library again, if you trust our results. |
| `SHA256SUMS` | Checksums of the files above and `build-manifest.json` |
| `verification-report.json` | What our release workflow checked |
| The other files | The SBOMs, the security scans, and the checksums of this evidence |

There is also an optional image with Bazel and gcc: `ghcr.io/silent-wolf-labs/swl-rattle:v0.1.2`

## What changed since v0.1.1

The package now has `antt/tools/agda2antt`. Without it, Cargo refused to load the AnTT workspace, and so did editors that use Cargo. The compiler, `antt` and the recorded proof results are the same files as in v0.1.1.

## Check your download

```sh
sha256sum --check --ignore-missing SHA256SUMS
gh attestation verify swl-rattle-v0.1.2-linux-x86_64-avx2.tar.gz --repo Silent-Wolf-Labs/swl-rattle \
  --signer-workflow Silent-Wolf-Labs/swl-rattle/.github/workflows/release.yml \
  --predicate-type https://github.com/Silent-Wolf-Labs/swl-rattle/verification-report/v1
```

The signature shows that our GitHub workflow checked these exact files. **It doesn't show that GitHub compiled them.** We compiled them on our own machine from upstream commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`, without changing its source. You can repeat that with the scripts here. The compiler's SHA-256 should be `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`.

## Known limits

- It needs 16 GiB of memory, and Bazel 9.3.1.
- The compiler itself isn't verified. Read `rattle/docs/THREAT_MODEL.md` in the archive.
- `serde_json` 1.0.151 has three advisories. `docs/SECURITY-FINDINGS.md` says why we think that they don't apply here.
- All of upstream's tests and compiler proofs passed on one machine. See `docs/TEST-RESULTS.md`.
