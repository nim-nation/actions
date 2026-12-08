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

- A Nimony `ref`. The nim-nation package repositories pass
  `${{ vars.NIMONY_REF || 'master' }}`: they track the HEAD of
  `nim-lang/nimony` on purpose (it is under construction, and a breakage
  should show up in CI the day it lands upstream). The `NIMONY_REF`
  variable — organization level for the package repositories, or per
  repository — is the emergency brake: set it to the last known-good SHA
  and every caller pins that instead, without editing YAML. Setting it
  needs org admin or the actions-variables permission:
  `gh variable set NIMONY_REF --org nim-nation --body <sha>`.
  Downstream projects should do the opposite: pin an exact commit SHA.
- Linux x64/arm64 and macOS arm64 runners. Windows is out of scope.
- Never `0.6.5` as a ref: the version label tracks master (see above).

## Examples

- [`examples/consumer-ci.yml`](examples/consumer-ci.yml): a package calling the
  reusable workflow.
- [`examples/setup-only.yml`](examples/setup-only.yml): an application using
  `setup-nimony` directly and emitting both binaries.

## Reusable workflow

[`nimony-ci.yml`](.github/workflows/nimony-ci.yml) runs separate `check`,
`test` and `build` jobs (build includes a statically linked binary on Linux
x64 and uploads the binaries as an artifact), an optional `integration`
job for packages that pass `integration-cmd`, an optional manual `bench`
job, and a clean-clone job. Every job is self-contained via the shared
[`fetch-deps`](fetch-deps/action.yml) composite (toolchain, standalone
guard, `pnak fetch`, `nimony.paths` guards):

```yaml
jobs:
  ci:
    uses: nim-nation/actions/.github/workflows/nimony-ci.yml@v1
    with:
      package: stratus
      ref: ${{ vars.NIMONY_REF || 'master' }}
      integration-cmd: ci/integration.sh
      # only for packages that keep <pkg>.nimk and no .nimble:
      pre-fetch-cmd: ci/bootstrap-nimble.sh
```

`ref` is required because `workflow_call` input defaults are literals: a
`default: ${{ vars.NIMONY_REF }}` would be taken as text. In the caller the
expression works: the variable, when set, pins that SHA everywhere (the
emergency brake); when unset or empty, the caller tracks `master` HEAD.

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