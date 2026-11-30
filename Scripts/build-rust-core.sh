#!/usr/bin/env bash

set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
CRATE="$ROOT/rust/playback-core"
OUT="$ROOT/rust/build"
FRAMEWORK="$OUT/PlaybackCoreFFI.xcframework"

read -r -a ARCH_LIST <<< "${ARCHES:-$(uname -m)}"
export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-15.4}"

command -v cargo >/dev/null || { echo "ERROR: cargo not found. Install Rust from https://rustup.rs" >&2; exit 1; }

LIBS=()
for arch in "${ARCH_LIST[@]}"; do
  case "$arch" in
    arm64|aarch64) target="aarch64-apple-darwin" ;;
    x86_64) target="x86_64-apple-darwin" ;;
    *) echo "ERROR: Unsupported architecture: $arch" >&2; exit 1 ;;
  esac
  if command -v rustup >/dev/null && ! rustup target list --installed | grep -qx "$target"; then
    echo "ERROR: Rust target $target is not installed. Run: rustup target add $target" >&2
    exit 1
  fi
  echo "🦀 Building Rust core for $target..."
  cargo build --quiet --manifest-path "$CRATE/Cargo.toml" --release --target "$target"
  LIBS+=("$CRATE/target/$target/release/libplayback_core.a")
done

STAGE="$OUT/stage"
rm -rf "$STAGE" "$FRAMEWORK"
mkdir -p "$STAGE/include"
lipo -create "${LIBS[@]}" -output "$STAGE/libplayback_core.a"
cp "$CRATE/include/playback_core.h" "$CRATE/include/module.modulemap" "$STAGE/include/"
xcodebuild -create-xcframework \
  -library "$STAGE/libplayback_core.a" \
  -headers "$STAGE/include" \
  -output "$FRAMEWORK" >/dev/null
rm -rf "$STAGE"
echo "   ✓ $FRAMEWORK ($(lipo -archs "$FRAMEWORK"/*/libplayback_core.a))"
