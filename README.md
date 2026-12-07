# nim-nation/actions

Reusable GitHub Actions for the nim-nation Nimony stack.

| Action | Purpose |
|---|---|
| [`setup-nimony`](setup-nimony/README.md) | Install a pinned Nimony toolchain (compiler, pnak, nifler, native backend) on a runner. |

```yaml
- uses: nim-nation/actions/setup-nimony@v1
  with:
    ref: ${{ vars.NIMONY_REF }}
```

## Requirements

- A pinned Nimony commit in the `NIMONY_REF` variable, at organization level
  for the package repositories (or per repository). Setting it needs org admin
  or the actions-variables permission: `gh variable set NIMONY_REF --org
  nim-nation --body <sha>`.
- Linux x64/arm64 and macOS arm64 runners. Windows is out of scope.
- `NIMONY_REF` is a SHA, never `0.6.5`: the version label tracks master.

## Examples

- [`examples/consumer-ci.yml`](examples/consumer-ci.yml): a package calling the
  reusable workflow.
- [`examples/setup-only.yml`](examples/setup-only.yml): an application using
  `setup-nimony` directly and emitting both binaries.

## Reusable workflow

[`nimony-ci.yml`](.github/workflows/nimony-ci.yml) runs `check`, `test`, `build`
(including a statically linked binary on Linux x64) and a clean-clone job for a
package repo:

```yaml
jobs:
  ci:
    uses: nim-nation/actions/.github/workflows/nimony-ci.yml@v1
    with:
      package: stratus
      ref: ${{ vars.NIMONY_REF }}
      test-cmd: ''        # ci/check.sh already runs the tests
      # only for packages that keep <pkg>.nimk and no .nimble:
      pre-fetch-cmd: ci/bootstrap-nimble.sh
```

`ref` is required because `workflow_call` input defaults are literals: a
`default: ${{ vars.NIMONY_REF }}` would be taken as text.

`pre-fetch-cmd` runs before the deps cache key and before `pnak fetch`. A
package whose source manifest is `<pkg>.nimk` renders the `<pkg>.nimble`
pnak reads there, because a built `nimk` does not exist yet at that point.

## Docs

- [`docs/standalone.md`](docs/standalone.md): the standalone repo contract
  (`deps/`, `pnak fetch`, pins in `.nimble#<sha>`, no `../`, no `pnak.nif`).
- [`docs/ci.md`](docs/ci.md): stages, matrix and guards.
- [`docs/dependencies-audit.md`](docs/dependencies-audit.md): imports vs
  `requires` across the packages.
- [`docs/adr/0001-pnak-first.md`](docs/adr/0001-pnak-first.md): why pnak and not
  Nimble.

## Versioning

`@v1` is a moving alias for the current major line: it follows fixes.

Exact versions (`v1.0.0`, `v1.0.1`) are immutable: a fix is a new patch tag,
never a moved one. Consumers that need reproducibility pin the commit SHA,
which is what `NIMONY_REF`-style pins and this repository's own CI do.