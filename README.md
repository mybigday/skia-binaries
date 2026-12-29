# skia-binaries

Prebuilt Skia binaries for [rust-skia](https://github.com/rust-skia/rust-skia) (`skia-bindings`),
for the feature sets that BRICKS uses and that rust-skia does not publish.

The BRICKS desktop host (`packages/bricks-native-host` in `mybigday/mybigday-bricks`) uses
`skia-safe` with the features in [features.txt](features.txt). The important one is `skottie`
(Lottie playback). rust-skia publishes no prebuilt binaries with `skottie` for Windows and macOS,
and its one Linux set with `skottie` has other features too, so the keys do not match. Without a
prebuilt archive, `skia-bindings` builds Skia from source: about 40 minutes on a Windows runner.

## What is here

| File | What it does |
|---|---|
| `features.txt` | The `skia-safe` features. Keep it the same as `skia-safe` in the host's `native/Cargo.toml`. |
| `build.sh` | Builds one archive: `./build.sh <tag> <target> <out dir>`. |
| `Dockerfile.linux` | The Linux build image: Ubuntu 22.04 (the glibc floor of BRICKS) with clang 18. |
| `.github/workflows/build.yml` | Builds every target and uploads the archives to the release `<tag>`. |

The archives have rust-skia's own format and names:
`skia-binaries-<hash>-<target>-<features>.tar.gz`. `<hash>` is the commit of the rust-skia tag.
`skia-bindings` computes the same name, so it takes the archive through `SKIA_BINARIES_URL`.
The releases are public, so the URL needs no token:

```sh
SKIA_BINARIES_URL='https://github.com/mybigday/skia-binaries/releases/download/{tag}/skia-binaries-{key}.tar.gz' cargo build --release
```

Or with a local copy:

```sh
gh release download 0.159.0 -R mybigday/skia-binaries -p '*-x86_64-pc-windows-msvc-*' -D skia
SKIA_BINARIES_URL="file://$PWD/skia/skia-binaries-{key}.tar.gz" cargo build --release
```

When the key does not match (another `skia-bindings` version or other features), the build
prints `DOWNLOAD AND INSTALL FAILED` and builds Skia from source.

## When BRICKS upgrades skia-safe

1. Change `features.txt` if the features changed.
2. Run the workflow: Actions → Build Skia binaries → Run workflow, with the new tag (for example
   `0.160.0`). To build only some targets, list them in `targets`.
3. Check that the release `<tag>` has one archive for each target.

## Targets

| Target | Runner |
|---|---|
| `x86_64-unknown-linux-gnu` | `ubuntu-22.04`, in `Dockerfile.linux` |
| `aarch64-unknown-linux-gnu` | `ubuntu-22.04-arm`, in `Dockerfile.linux` (on an x64 host, the image cross-builds it) |
| `x86_64-pc-windows-msvc` | `windows-2025` |
| `aarch64-pc-windows-msvc` | `windows-11-arm` |
| `aarch64-apple-darwin` | `macos-15` |
| `x86_64-apple-darwin` | `macos-15` (cross-built on Apple silicon) |

GitHub's macOS minutes cost ten times Linux's. `./build.sh` on any Apple silicon Mac builds both
macOS targets too; upload them with `gh release upload <tag> out/*.tar.gz --clobber`.

## License

Skia is under the BSD 3-Clause license; rust-skia is under the MIT license. The archives contain
Skia's libraries and the bindings that rust-skia generates.
