# nim-nation/actions

GitHub Actions for the nim-nation Nimony stack. This repository is only the
setup of the Nimony toolchain: it installs Nimony from source and fetches a
package's dependencies. Pipelines live in each repository's own
`.github/workflows/ci.yml`.

| Action | Purpose |
|---|---|
| [`setup-nimony`](setup-nimony/README.md) | Install a pinned Nimony toolchain (compiler, pnak, nifler, native backend) on a runner. |
| [`fetch-deps`](fetch-deps/action.yml) | `setup-nimony` plus the standalone guard and `pnak fetch` for a checked-out package. |

## Usage

```yaml
jobs:
  check:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@v7
      - uses: nim-nation/actions/fetch-deps@v1
      - run: sh ci/check.sh
```

`ref` is optional in the YAML but required at runtime: pass it in
`with: ref`, or export `NIMONY_REF` in the environment. Input defaults are
literals and do not evaluate expressions, so the value has to come from the
caller:

```yaml
env:
  NIMONY_REF: ${{ vars.NIMONY_REF || 'master' }}
```

The nim-nation package repositories use exactly that: `master` tracks
`nim-lang/nimony` HEAD on purpose (Nimony is under construction and a
breakage should show up in CI the day it lands upstream), and the
`NIMONY_REF` variable is the emergency brake: set it to the last known-good
SHA and every caller pins it without editing YAML. Downstream projects should
pin an exact commit SHA instead.

## Requirements

- Linux x64/arm64 and macOS arm64 runners. Windows is out of scope.
- Never `0.6.5` as a ref: the version label tracks master.

## Docs

- [`docs/standalone.md`](docs/standalone.md): the standalone repository
  contract (`deps/`, `pnak fetch`, no `../`, no `pnak.nif`).
- [`docs/ci.md`](docs/ci.md): ref handling, cache and the guards
  `fetch-deps` applies.

## Versioning

`@v1` is a moving alias for the current major line: it follows fixes. Exact
versions (`v1.0.0`, `v1.0.1`) are immutable: a fix is a new patch tag, never a
moved one.
