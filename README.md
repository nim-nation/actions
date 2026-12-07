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
```

`ref` is required because `workflow_call` input defaults are literals: a
`default: ${{ vars.NIMONY_REF }}` would be taken as text.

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