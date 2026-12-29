# DictaTide

Hold a key, speak, and release it: DictaTide types your words into any macOS app, for example the input of
Claude Code.

- **Private**: recognition runs on your Mac. No audio leaves the computer.
- **Live**: the app inserts each finished sentence while you keep speaking.
- DictaTide supports **ten languages** including English, Russian, Ukrainian, German, French, Italian, Spanish, Portuguese,
  Japanese and Chinese (Simplified or Traditional).
- **Open source**: you build the app yourself from this repository.

## Quick start

You need an Apple Silicon Mac, [Rust](https://rustup.rs) and the Xcode Command Line Tools with the macOS 27.3
SDK or later. The app runs on macOS 14 and later.

```bash
git clone https://github.com/mrsombre/dictatide.git
cd dictatide
make install
```

The first build downloads about 180 MB. Then the app starts from `/Applications` and asks for two permissions:

- **Microphone**: to record your speech.
- **System & App Protection Override** (macOS 27.3 and later) or **Accessibility** (earlier versions): to see
  the hotkey in every app and to paste the text.

[Permissions](docs/permissions.md) gives the steps for each macOS version and says what the app does with this
access.

## Use

1. Put the caret where you want the text.
2. Hold the hotkey (Right ⌘ by default). The app mutes the sound output and listens. Waves at the top of the
   screen follow your voice.
3. Speak. The recognized text shows below the waves. After a short pause, the app inserts the finished sentence
   at the caret.
4. Release the hotkey. The app restores the sound and inserts the rest of the text.

Another key pressed while you hold the hotkey (a shortcut such as Right ⌘ + C) cancels the dictation. Sentences
already inserted stay.

The DictaTide window sets the hotkey (a modifier key or F1–F20) and the language. *Auto* chooses between English
and Russian. Select other languages manually. The menu bar icon opens this window and turns dictation on and off.

## Documentation

- [Build](docs/building.md): requirements, commands, tests, signing, update and uninstall
- [Permissions](docs/permissions.md): how to give access, and what the app does with it
- [Architecture](docs/architecture.md): how the app works
- [Third-party software](docs/third-party.md): TinyASR sources, models and licenses

## Contributing

Report bugs and propose changes in [GitHub Issues](https://github.com/mrsombre/dictatide/issues). For a bug,
include the macOS version, the selected language and the steps that cause it. Before you open a pull request,
run `make test`.

## License

The source code of DictaTide has the [MIT license](LICENSE).

Speech recognition uses [TinyASR](https://github.com/dkaraush/tinyasr) (GPL-3.0-or-later), which the build
downloads and links into the app. If you give a built app to other people, you must follow GPL-3.0. See
[Third-party software](docs/third-party.md).
