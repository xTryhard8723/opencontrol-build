#!/usr/bin/env bash
# Cross-compile OpenControl (https://github.com/JoshuaALawrence/OpenControl) for
# Windows x86_64 (MSVC ABI) from Linux.
#
# Usage: ./build.sh [workdir]
#   workdir defaults to ./build-work (created if missing).
#
# Requirements (Debian/Ubuntu package names):
#   - rustup (installed into ~/.cargo / ~/.rustup if missing), Rust >= 1.95
#   - cargo-xwin (installed with cargo if missing)
#   - lld, llvm (provides lld-link, llvm-lib, llvm-rc):  sudo apt-get install lld llvm
#   - git, curl
set -euo pipefail

UPSTREAM_URL="https://github.com/JoshuaALawrence/OpenControl"
UPSTREAM_SHA="80189ad9b65789b0f305c30baf434ea369b4cb9a"
TARGET="x86_64-pc-windows-msvc"

HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="${1:-$HERE/build-work}"
mkdir -p "$WORK"
WORK="$(cd "$WORK" && pwd)"

export PATH="$HOME/.cargo/bin:$PATH"
if ! command -v rustup >/dev/null 2>&1; then
  curl -sSf https://sh.rustup.rs -o "$WORK/rustup-init.sh"
  sh "$WORK/rustup-init.sh" -y --no-modify-path --profile minimal --default-toolchain stable
fi
rustup toolchain install stable --profile minimal
rustup target add --toolchain stable "$TARGET"
command -v cargo-xwin >/dev/null 2>&1 || cargo install --locked cargo-xwin
for t in lld-link llvm-lib llvm-rc; do
  command -v "$t" >/dev/null 2>&1 || { echo "missing $t (install: apt-get install lld llvm)" >&2; exit 1; }
done

SRC="$WORK/OpenControl"
if [ ! -d "$SRC/.git" ]; then
  git clone "$UPSTREAM_URL" "$SRC"
fi
cd "$SRC"
git checkout --quiet --detach "$UPSTREAM_SHA"
git checkout --quiet -- build.rs src

# build.rs guards the icon/version resources with #[cfg(target_os = "windows")].
# A build script is compiled for the HOST, so on Linux that cfg is false and the
# resources would be silently dropped. The patch checks CARGO_CFG_TARGET_OS instead.
git apply "$HERE/build.rs.patch"

# Configurable cancel (panic) key, default End instead of upstream's Escape:
# OPENCONTROL_CANCEL_KEY env var, or cancel-key.txt next to the exe.
git apply "$HERE/cancel-key.patch"

# Cancel only on a physical key press: keys injected by OpenControl itself
# (for example Delete) never trip the cancel.
git apply "$HERE/physical-cancel.patch"

# Double-press cancel (default), low-level keyboard hook, idle handling and
# diagnostic log.
git apply "$HERE/double-cancel.patch"

cargo +stable xwin build --release --locked --target "$TARGET"

EXE="target/$TARGET/release/OpenControl.exe"
mkdir -p "$HERE/dist"
cp "$EXE" "$HERE/dist/OpenControl.exe"
echo
file "$HERE/dist/OpenControl.exe" || true
sha256sum "$HERE/dist/OpenControl.exe"
