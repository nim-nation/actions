# nim-nation/actions — agent notes

Reusable GitHub Actions for the Nimony stack. Consumers are the 17 package
repos, `nimk`, and applications. Read `setup-nimony/README.md` and `docs/ci.md`
before changing the action or the reusable workflow.

## Invariants

- **`ref` is a commit SHA**, never `0.6.5` or a branch. A branch/tag is resolved
  with `git ls-remote`, and the cache key uses the resolved SHA.
- **Input defaults cannot be expressions.** `action.yml` inputs and
  `workflow_call` inputs take literals; `default: ${{ vars.NIMONY_REF }}` is
  text, not a lookup. The caller passes the value or exports `NIMONY_REF`.
- **No expressions in `action.yml` descriptions or scripts.** `vars` is not an
  available context there and the runner refuses to load the action
  (`Unrecognized named-value: 'vars'`).
- **Windows is out of scope.** Unsupported platforms fail with a clear message;
  do not add a Windows branch.
- **The artifact is `bin/ + lib/ + src/ + doc/`.** `nimony` resolves the
  stdlib (`<root>/lib`) and the plugin API (`<root>/src/nimony/lib`) from the
  parent of `bin*`; `validator` reads `<root>/doc/tags.md` and fails every
  module it validates without it. Caching `bin/` alone produces a toolchain
  that cannot compile. A cache restored without a part rebuilds instead of
  failing, and `-a2` in the cache key retires the older layout.
- **`build all` degrades silently.** Without the `../nativenif` sibling it
  exits 0 with no `arkham`/`nifasm`. `install.sh` treats that as a failure.
- **Do not cache the Nimony stdlib cache.** One options key measured 20 MB to
  957 MB; it breaks the 30 s restore budget and the repository quota.
- **`pnak` needs `nifler`** next to it to parse `.nimble`; the smoke test checks
  it and `nifler-bin` is an output.
- **`nimony` and `pnak` print `--version` to stderr.** Capture with `2>&1`.
- **Nim and every download are checksummed.** Bump `nim-version` and
  `scripts/nim-checksums.txt` together.

## Local test

```sh
NIMONY_REF=<sha> NIMONY_ROOT=/tmp/nimony bash setup-nimony/scripts/install.sh
NIMONY=/tmp/nimony/bin/nimony bash setup-nimony/scripts/smoke.sh --with-fetch
actionlint
```

The pnak fixture uses a local `file://` git repository, so the smoke test needs
no network.

## Versioning

`@v1` moves with fixes. Exact tags (`v1.0.0`) are immutable; a fix is a new
patch tag. The package repositories pin `@v1` and pass `ref` from the
`NIMONY_REF` variable.