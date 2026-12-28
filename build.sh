#!/usr/bin/env bash
# Build one Skia binaries archive for skia-bindings (rust-skia), in rust-skia's own format and
# name, so `SKIA_BINARIES_URL` can point at it.
#
#   ./build.sh <rust-skia tag> <rust target> <out dir>
#   ./build.sh 0.159.0 x86_64-pc-windows-msvc out
#
# Writes <out dir>/skia-binaries-<key>.tar.gz. The key is rust-skia's: its commit, the target and
# the features (for example 3efd44b091e3bab76a56-x86_64-unknown-linux-gnu-ganesh-gl-jpegd-jpege-
# pdf-skottie-svg-textlayout). skia-bindings exports the archive itself when it builds from a git
# checkout of rust-skia with BUILD_ARTIFACTSTAGINGDIRECTORY set, as rust-skia's own release jobs do.
#
# Needs: git, Rust (rustup), Python 3, clang 16 or newer (Skia's C++20), ninja; on Windows also
# LLVM (clang-cl) and the MSVC build tools.
set -euo pipefail

tag=${1:?rust-skia tag, for example 0.159.0}
target=${2:?rust target, for example x86_64-unknown-linux-gnu}
out=$(mkdir -p "${3:?out dir}" && cd "$3" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
features=$(tr -d ' \n' < "$here/features.txt")
work=${WORK_DIR:-$here/work}

src="$work/rust-skia-$tag"
if [ ! -d "$src/.git" ]; then
  # core.longpaths: Skia's third-party trees pass MAX_PATH on Windows.
  git -c core.longpaths=true clone --depth 1 --branch "$tag" --recurse-submodules --shallow-submodules \
    https://github.com/rust-skia/rust-skia.git "$src"
fi

rustup target add "$target"
# As rust-skia's own macOS binaries: without it, the objects need the macOS of the build machine.
case "$target" in *-apple-darwin) export MACOSX_DEPLOYMENT_TARGET=${MACOSX_DEPLOYMENT_TARGET:-11.0} ;; esac
staging="$work/staging-$target"
rm -rf "$staging"
mkdir -p "$staging"
cd "$src"
# FORCE_SKIA_BUILD: build, do not try to download (binary-cache is on, as in our crate).
FORCE_SKIA_BUILD=1 BUILD_ARTIFACTSTAGINGDIRECTORY="$staging" \
  cargo build -p skia-safe --release --no-default-features --features "$features" --target "$target"

key=$(cat "$staging/skia-binaries/key.txt")
[ "$(cat "$staging/skia-binaries/tag.txt")" = "$tag" ] || { echo "tag mismatch" >&2; exit 1; }
tar -C "$staging" -czf "$out/skia-binaries-$key.tar.gz" skia-binaries
echo "$out/skia-binaries-$key.tar.gz"
