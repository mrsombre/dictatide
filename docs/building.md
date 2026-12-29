# Build DictaTide

DictaTide has no ready-made download. You build the app from source on your own Mac.

## Requirements

| Requirement | Check |
|---|---|
| Apple Silicon Mac | `uname -m` prints `arm64` |
| Xcode or the Xcode Command Line Tools, with the macOS 27.3 SDK or later | `xcrun --show-sdk-version` |
| Rust 1.85 or later | `cargo --version` |
| Internet access for the first build | |

The built app runs on macOS 14 and later. The source uses an API that first appears in the macOS 27.3
SDK, so an older SDK cannot compile it.

Install the Command Line Tools:

```bash
xcode-select --install
```

Install Rust with [rustup](https://rustup.rs).

## Build and install

```bash
git clone https://github.com/mrsombre/dictatide.git
cd dictatide
make install
```

`make install` builds the app, copies it to `/Applications/DictaTide.app` and starts it. Then
[give the app its permissions](permissions.md).

The first build does these steps:

1. `scripts/vendor.sh` downloads the TinyASR sources and seven model files (about 180 MB) from
   [dkaraush/tinyasr](https://github.com/dkaraush/tinyasr) at a pinned commit.
2. Cargo builds TinyASR as a static library.
3. Swift Package Manager builds the app and links the library.
4. The `Makefile` puts the models into the app bundle and signs the bundle.

Later builds use the files in `vendor/` and need no internet access.

## Commands

| Command | Does |
|---|---|
| `make build` | builds `dist/DictaTide.app` |
| `make run` | builds the app and starts it from `dist/` |
| `make install` | builds the app, copies it to `/Applications` and starts it |
| `make test` | speaks phrases with macOS voices and checks the recognized text |
| `make stop` | quits the app |

## Update

```bash
git pull
make install
```

## Test

`make test` needs the macOS voices Samantha (English), Milena (Russian) and Lesya (Ukrainian).
`say -v '?'` lists the installed voices. Download a missing voice in System Settings → Accessibility,
in the voice settings for spoken content.
The tests for the other languages run when the corresponding macOS voices are available.

To recognize your own sound file, build the app and run:

```bash
.build/release/transcribe-file vendor/models <audio-file> auto
```

Use `auto`, `en`, `ru`, `uk`, `de`, `fr`, `it`, `es`, `pt`, `ja`, `zh-Hans` or `zh-Hant` as the last argument.

## Signing

By default the app is signed ad hoc, so you need no Apple developer account. The signing requirement
checks only the bundle identifier `app.warmvibes.dictatide`. macOS then keeps the permissions after a
rebuild, but any app with the same identifier gets them too.

To close this gap:

1. Remove the `--requirements` option from the `codesign` command in the `Makefile`.
2. Build with your own certificate. `security find-identity -v -p codesigning` lists the available ones.

```bash
make install IDENTITY="<certificate name>"
```

## Uninstall

1. Quit DictaTide.
2. Move `/Applications/DictaTide.app` to the Trash.
3. Remove DictaTide from the lists in System Settings → Privacy & Security.
4. Delete the saved settings: `defaults delete app.warmvibes.dictatide`.
