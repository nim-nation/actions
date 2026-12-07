#!/usr/bin/env bash
# Smoke test for an installed Nimony toolchain.
#
# The default run is network-free: version, C backend, native backend. The
# pnak fixture (--with-fetch) creates a local git repo, so it needs no network
# either, only git.

set -euo pipefail

with_fetch=false
for arg in "$@"; do
  case "$arg" in
    --with-fetch) with_fetch=true ;;
    *) printf 'usage: smoke.sh [--with-fetch]\n' >&2; exit 2 ;;
  esac
done

nimony=${NIMONY:-nimony}
if [ -x "$nimony" ]; then
  nimony_path=$nimony
elif command -v "$nimony" >/dev/null 2>&1; then
  nimony_path=$(command -v "$nimony")
else
  printf 'smoke: FAIL: nimony not found (%s)\n' "$nimony" >&2
  exit 1
fi
bindir=$(CDPATH= cd -- "$(dirname -- "$nimony_path")" && pwd)
pnak="$bindir/pnak"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

fail() { printf 'smoke: FAIL: %s\n' "$*" >&2; exit 1; }

# nimony prints --version to stderr.
version=$("$nimony_path" --version 2>&1 | head -1)
case "$version" in
  0.*) printf 'smoke: %s\n' "$version" ;;
  *) fail "unexpected nimony version: $version" ;;
esac

[ -x "$pnak" ] || fail "pnak not found next to nimony"
"$pnak" --version >/dev/null 2>&1

# pnak parses .nimble through nifler, resolved from pnak's own bin directory.
nifler="$bindir/nifler"
[ -x "$nifler" ] || fail "nifler not found next to pnak (required by pnak fetch)"
"$nifler" --help >/dev/null 2>&1

cat > hello.nim <<'NIM'
import std / syncio
echo "hello from nimony"
NIM

"$nimony_path" c -o:hello-c hello.nim >/dev/null || fail "C backend compile failed"
[ "$(./hello-c)" = "hello from nimony" ] || fail "C backend binary output mismatch"

"$nimony_path" n -d:release -o:hello-n hello.nim >/dev/null || fail "native backend compile failed"
[ "$(./hello-n)" = "hello from nimony" ] || fail "native binary output mismatch"

if [ "$(uname -s)" = Linux ]; then
  if command -v file >/dev/null 2>&1; then
    file ./hello-n | grep -qi 'statically linked' || fail "Linux native binary is not static: $(file ./hello-n)"
  else
    printf 'smoke: `file` not available, skipping the static check\n' >&2
  fi
fi

if $with_fetch; then
  mkdir -p dep/src proj/src
  cat > dep/dep.nimble <<'NIM'
version = "0.1.0"
author = "fixture"
description = "local pnak fixture"
license = "MIT"
srcDir = "src"
NIM
  printf 'proc depValue*(): int = 42\n' > dep/src/dep.nim
  git -C dep init -q
  git -C dep add -A
  git -C dep -c user.email=ci@example.invalid -c user.name=ci commit -qm init

  cat > proj/proj.nimble <<NIM
version = "0.1.0"
author = "fixture"
description = "standalone fetch fixture"
license = "MIT"
srcDir = "src"
requires "file://$work/dep"
NIM
  cat > proj/src/proj.nim <<'NIM'
import std / syncio
import dep
echo depValue()
NIM

  ( cd proj && "$pnak" fetch --parallel:1 >/dev/null )
  [ -f proj/nimony.paths ] || fail "pnak did not write nimony.paths"
  grep -q 'deps/dep/src' proj/nimony.paths || fail "nimony.paths does not reference deps/dep/src"
  if grep -q '\.\./' proj/nimony.paths; then
    fail "nimony.paths escapes the repository"
  fi
  out=$(cd proj && "$nimony_path" c -r src/proj.nim | tail -1)
  [ "$out" = "42" ] || fail "standalone fixture did not compile and run (got: $out)"
fi

printf 'smoke: ok\n'