#!/usr/bin/env bash
# Install a pinned Nimony toolchain.
#
# Environment:
#   NIMONY_REF          commit SHA or ref (required)
#   NIMONY_ROOT         install root; bin/, lib/, src/ and doc/ end up here
#   NIMONY_NIM_VERSION  Nim bootstrap release (default 2.4.2)
#   NIMONY_CACHE_HIT    "true" when the action restored NIMONY_ROOT from cache
#
# In GitHub Actions it also writes GITHUB_OUTPUT, GITHUB_ENV and GITHUB_PATH.
# Outside Actions it prints the same values, so it can be run by hand:
#   NIMONY_REF=... NIMONY_ROOT=/tmp/nimony bash scripts/install.sh

set -euo pipefail

log() { printf '[setup-nimony] %s\n' "$*" >&2; }
die() { printf '[setup-nimony] error: %s\n' "$*" >&2; exit 1; }

here=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

ref=${NIMONY_REF:-}
root=${NIMONY_ROOT:-}
nim_version=${NIMONY_NIM_VERSION:-2.4.2}
cache_hit=${NIMONY_CACHE_HIT:-false}

[ -n "$ref" ] || die "NIMONY_REF is empty"
[ -n "$root" ] || die "NIMONY_ROOT is empty"

case "$(uname -s)" in
  Linux) os=linux ;;
  Darwin) os=macosx ;;
  *) die "unsupported OS: $(uname -s) (supported: linux, macosx)" ;;
esac

case "$(uname -m)" in
  x86_64|amd64) arch=x64 ;;
  arm64|aarch64) arch=arm64 ;;
  *) die "unsupported CPU: $(uname -m) (supported: x86_64, arm64)" ;;
esac

case "$os/$arch" in
  linux/x64|linux/arm64|macosx/arm64) ;;
  *) die "unsupported platform: $os/$arch (supported: linux/x64, linux/arm64, macosx/arm64; Windows is out of scope)" ;;
esac

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{ print $1 }'
  else
    shasum -a 256 "$1" | awk '{ print $1 }'
  fi
}

verify_checksum() {
  local file name expected actual
  file=$1
  name=$(basename "$file")
  expected=$(awk -v n="$name" '$2 == n { print $1 }' "$here/nim-checksums.txt")
  [ -n "$expected" ] || die "no pinned checksum for $name in nim-checksums.txt"
  actual=$(sha256_of "$file")
  [ "$actual" = "$expected" ] || die "checksum mismatch for $name: expected $expected, got $actual"
  log "checksum ok: $name"
}

missing_parts() {
  local missing="" t
  for t in nimony nimsem pnak hastur nifler nifler2 arkham nifasm; do
    [ -x "$root/bin/$t" ] || missing="$missing bin/$t"
  done
  # nimony resolves the stdlib and the plugin API relative to the parent of bin/.
  [ -d "$root/lib" ] || missing="$missing lib/"
  [ -d "$root/src/nimony/lib" ] || missing="$missing src/nimony/lib/"
  # The validator looks for <bin>/../doc/tags.md; without it every plugin or
  # stdlib module that gets validated fails. 684 KB of markdown, worth it.
  [ -f "$root/doc/tags.md" ] || missing="$missing doc/tags.md"
  printf "%s" "$missing"
}

require_toolchain() {
  local missing
  missing=$(missing_parts)
  [ -z "$missing" ] || die "incomplete toolchain in $root:$missing"
}

install_from_cache() {
  if [ -z "$(missing_parts)" ]; then
    log "restored from cache: $root"
    return 0
  fi
  # A cache written by an older artifact lacks a part added since. Rebuild
  # instead of failing the job; the next cache key picks the new layout up.
  warn_old=$(missing_parts)
  log "cached toolchain is incomplete:$warn_old - rebuilding"
  build_from_source
}

build_from_source() {
  local build="$root/.build" nim_bin tarball url t

  command -v git >/dev/null 2>&1 || die "git is required"
  if [ "$os" = macosx ]; then
    command -v clang >/dev/null 2>&1 || die "clang is required to build (xcode-select --install)"
  else
    command -v cc >/dev/null 2>&1 || command -v gcc >/dev/null 2>&1 || die "a C compiler (gcc or cc) is required"
    command -v clang >/dev/null 2>&1 || die "clang is required: the native backend links with it by default (apt-get install -y clang)"
  fi

  rm -rf "$build"
  mkdir -p "$build"

  nim_bin=""
  if command -v nim >/dev/null 2>&1 && nim --version 2>/dev/null | head -1 | grep -q "Version $nim_version"; then
    nim_bin=$(command -v nim)
    log "using Nim $nim_version from PATH: $nim_bin"
  else
    tarball="nim-${nim_version}-${os}_${arch}.tar.xz"
    url="https://nim-lang.org/download/$tarball"
    log "downloading $url"
    curl -fsSL "$url" -o "$build/$tarball"
    verify_checksum "$build/$tarball"
    mkdir -p "$build/nim"
    tar -xJf "$build/$tarball" -C "$build/nim" --strip-components 1
    nim_bin="$build/nim/bin/nim"
    [ -x "$nim_bin" ] || die "the Nim archive did not contain bin/nim"
    "$nim_bin" --version | head -1 | grep -q "Version $nim_version" || die "downloaded Nim is not $nim_version"
  fi

  log "fetching nim-lang/nimony@$ref"
  git init -q "$build/nimony"
  git -C "$build/nimony" remote add origin https://github.com/nim-lang/nimony
  git -C "$build/nimony" fetch -q --depth 1 origin "$ref"
  git -C "$build/nimony" checkout -q --detach FETCH_HEAD

  # Full clone: hastur checks out the commit pinned by src/nativenif.commit,
  # which a shallow clone would not carry.
  log "fetching nim-lang/nativenif"
  git clone -q https://github.com/nim-lang/nativenif "$build/nativenif"

  log "building the toolchain (slow step: ~1-4 min)"
  (
    cd "$build/nimony"
    PATH="$(dirname "$nim_bin"):$PATH" "$nim_bin" c -r src/hastur/hastur --release build all
  )

  # `build all` warns and exits 0 when ../nativenif is missing, leaving a
  # toolchain that cannot emit native binaries. Refuse that degradation.
  for t in arkham nifasm; do
    [ -x "$build/nimony/bin/$t" ] || die "build produced no $t: the native backend is missing (nativenif sibling checkout)"
  done

  rm -rf "$root/bin" "$root/lib" "$root/src" "$root/doc"
  mkdir -p "$root"
  mv "$build/nimony/bin" "$root/bin"
  mv "$build/nimony/lib" "$root/lib"
  mv "$build/nimony/src" "$root/src"
  mv "$build/nimony/doc" "$root/doc"
  rm -rf "$build"

  require_toolchain
}

if [ "$cache_hit" = "true" ]; then
  install_from_cache
else
  build_from_source
fi

nimony="$root/bin/nimony"
# nimony and pnak print --version to stderr, so both streams are captured.
version=$("$nimony" --version 2>&1 | head -1 | awk '{ print $1 }')
[ -n "$version" ] || die "nimony --version produced no output"

export PATH="$root/bin:$PATH"

emit_output() {
  if [ -n "${GITHUB_OUTPUT:-}" ]; then
    printf '%s=%s\n' "$1" "$2" >> "$GITHUB_OUTPUT"
  else
    printf '%s=%s\n' "$1" "$2"
  fi
}

emit_output nimony-bin "$nimony"
emit_output pnak-bin "$root/bin/pnak"
emit_output nifler-bin "$root/bin/nifler"
emit_output hastur-bin "$root/bin/hastur"
emit_output bin-dir "$root/bin"
emit_output version "$version"

if [ -n "${GITHUB_PATH:-}" ]; then
  printf '%s\n' "$root/bin" >> "$GITHUB_PATH"
fi
if [ -n "${GITHUB_ENV:-}" ]; then
  {
    printf 'NIMONY=%s\n' "$nimony"
    printf 'NIMONY_BIN=%s\n' "$root/bin"
  } >> "$GITHUB_ENV"
fi

log "nimony $version ready at $root"