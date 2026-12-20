# Releasing

We compile, run the long tests and package on our own machine. `.github/workflows/release.yml` then checks those files on GitHub's machines, signs a report of the checks, and publishes. It never compiles Rattle, which needs more memory than a free runner has.

## Once, before the first release

None of this can be done while the repository is private on the Free plan.

1. Make the repository public, after a check of its whole history for anything private.
2. Protect `main`, and add a tag ruleset for `v*` that restricts who can create, move and delete tags.
3. Make an environment named `release` with yourself as a required reviewer, limited to `v*` tags. The workflow stops if it has no reviewer.
4. Turn on immutable releases in the repository's settings.

## Each release

1. Set `VERSION`, and `RATTLE_REVISION` if upstream moved. For a new revision, run everything in the README's table and update `docs/TEST-RESULTS.md`.
2. Run `scripts/package.sh`, then `scripts/test-consumer.sh cold` and `results`, `scripts/scan.sh` and `scripts/test-image.sh`.
3. Copy `dist/SHA256SUMS` to `release/`, update `release/notes.md`, and merge to `main`. **This commit fixes the exact files that may be released.**
4. On `main`, run `scripts/draft-release.sh`. It uploads a draft, which the public can't see.
5. Push the tag. The workflow then:
   - checks that the tag is protected, on `main`, and matches `VERSION` and the checksums
   - compares the package with upstream's source
   - installs it twice on clean machines, with and without the recorded proofs
   - builds, scans and tests the image
6. Read the results, and approve the `release` environment. Only then does it sign and publish.
7. The last job downloads the public files and tests them again. If it fails, say so in the release notes and fix it in a new version.

After the first release, make the image's package public in its GitHub settings. GitHub makes new packages private.

Never replace a published file. A fix gets a new version.

## If a run fails

Nothing is public until the last step of `publish`, except the image, which that job pushes just before. To try again with the same files, rerun the failed jobs. For other files, delete the draft, and use a new version if the tag was pushed.
