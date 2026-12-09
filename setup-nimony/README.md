# setup-nimony

Installs a pinned Nimony toolchain on a GitHub Actions runner and puts it on
`PATH`. Linux x64/arm64 and macOS arm64. Windows is out of scope.

```yaml
- uses: nim-nation/actions/setup-nimony@v1
  with:
    ref: ${{ vars.NIMONY_REF || 'master' }}
```

`ref` is required. Input defaults are literals and do not evaluate
expressions, so the value has to come from the caller (`with:` or a
`NIMONY_REF` environment variable).

## What it installs

```
$RUNNER_TOOL_CACHE/nimony/<sha>/<os>-<arch>/
  bin/            nimony, nimsem, pnak, hastur, nifler, nifler2, arkham, nifasm, ...
  lib/            Nimony stdlib (includes lib/std/system/upstream)
  src/nimony/lib/ plugin API
  doc/tags.md     grammar `validator` reads (`<bin>/../doc/tags.md`)
```

`nimony` resolves the stdlib and the plugin API relative to the parent of
`bin/`, so all four travel together. Without `doc/tags.md` the `validator`
fails every module it checks. The toolchain is relocatable: the cached tree can
be restored anywhere and still compiles.

A cache written by an older artifact layout is detected as incomplete and
rebuilt; the `-a2` suffix in the cache key retires the pre-`doc/` entries.

The build happens in `$RUNNER_TOOL_CACHE/nimony/<sha>/<os>-<arch>/.build`, with
`nimony/` and `nativenif/` as siblings. `hastur build all` needs those exact
names: the `nativenif` build files reference `../../../nimony/src/lib`. The
build directory is deleted before caching.

## Inputs

| Input | Default | Description |
|---|---|---|
| `ref` | — | Nimony commit SHA. A branch or tag is resolved with `git ls-remote`. |
| `nim-version` | `2.4.2` | Nim bootstrap release, official binary. |
| `cache` | `true` | Cache the installed toolchain. |

## Outputs

| Output | Description |
|---|---|
| `nimony-bin` | Absolute path to `nimony` |
| `pnak-bin` | Absolute path to `pnak` |
| `nifler-bin` | Absolute path to `nifler` (required by `pnak fetch`) |
| `hastur-bin` | Absolute path to `hastur` |
| `bin-dir` | Directory prepended to `PATH` |
| `version` | `nimony --version`, first token (`0.6.5`). Nimony and pnak print the version to stderr. |
| `cache-hit` | `true` when restored from cache |

`NIMONY` and `NIMONY_BIN` are exported to later steps.

## What the smoke test proves

On every run (cache hit included):

- `nimony --version` reports a `0.x` version, `pnak --version` answers and `nifler --help` answers (pnak parses `.nimble` through it);
- a `hello.nim` that uses `import std / syncio` compiles and runs with the C
  backend (`nimony c`);
- the same program compiles and runs with the native backend
  (`nimony n -d:release`), and on Linux the result is statically linked.

The workflows additionally run `scripts/smoke.sh --with-fetch`, which creates a
local git repository as a dependency, runs `pnak fetch`, checks that
`nimony.paths` points at `deps/<name>/src` without `..`, and compiles a program
that imports it. No network beyond the toolchain clone is involved.

## Cache

Key: `nimony-<sha>-<os>-<arch>-nim<nim-version>`. Because the ref is a SHA, a
change of any internal pin (`src/nativenif.commit`,
`src/nifler/nimparser/upstream.commit`) is a new commit and therefore a new
key.

Only the installed toolchain is cached (~38 MB). The Nimony stdlib cache is
deliberately **not** cached: one options key grows to hundreds of MB (measured
20 MB to 957 MB on a working machine), which would blow the restore budget and
the repository cache quota. A package that needs it adds its own
`actions/cache` step keyed by the toolchain ref and its own size budget.

## Bumping Nim

`nim-version` and the checksums move together. Add the three assets of the
new release to `scripts/nim-checksums.txt` (their `.sha256` sidecars on
nim-lang.org are the source), bump the input default, and let CI rebuild: a
missing checksum fails with `no pinned checksum for <asset>` instead of
installing an unverified binary.

## Requirements and troubleshooting

- A C compiler: `gcc`/`cc` on Linux, `clang` on macOS. The native backend also
  links with `clang` on Linux, so `clang` must be installed (it is on GitHub
  hosted images).
- `git` and `curl`.
- The build itself reaches GitHub twice for pinned Nim sources
  (`compiler/parser.nim` and `lib/system/{orc,yrc}`). A network that blocks
  that leaves a toolchain whose parser is the host compiler's, which on a
  release Nim cannot read `concept of`; the smoke test fails loudly.
- `build all` skips `arkham`/`nifasm` with a warning and exits 0 when the
  `nativenif` sibling is missing. The action treats that as a failure: those
  two are what make `nimony n` and the desktop-free Linux binaries possible.

## Why not use the setup action in nim-lang/nimony

`nim-lang/nimony/.github/actions/setup` is the same recipe, but it is a local
composite action that checkouts both repos into the workspace, bootstraps a Nim
`devel` nightly with a source overlay, and installs valgrind/MinGW for its own
CI. This action keeps the recipe and changes the four things that matter for
consumers: pinned Nim release, install outside the workspace, Linux + macOS
only, and a verified artifact contract.