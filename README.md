# dictator

Transcribe for AI: a macOS app that turns speech into text at the caret of any app,
for example the input of Claude Code.

1. Hold the hotkey (Right ⌘ by default). The app mutes the sound output and listens; waves below the
   camera follow your voice.
2. Speak. The recognized text shows below the waves.
3. Release the hotkey. The app puts the sound back and pastes the text into the focused app.

A key pressed while the hotkey is held (a shortcut such as Right ⌘ + C) cancels the dictation.

Recognition runs on this Mac with [TinyASR](https://huggingface.co/TelegramMessenger/TinyASR)
(English, Russian, Ukrainian). No audio leaves the computer.

## Build

Needs macOS 14 on Apple Silicon, the Xcode Command Line Tools and Rust.

| Command | Does |
|---|---|
| `make run` | builds `dist/Dictator.app` and starts it |
| `make install` | builds the app, copies it to `/Applications` and starts it |
| `make test` | speaks phrases with macOS voices (Samantha, Milena, Lesya) and checks the recognized text |
| `make stop` | quits the app |

The first build downloads the TinyASR sources and models (about 40 MB) at the commit pinned in
`scripts/vendor.sh`.

## Permissions

- **Microphone**: to record speech.
- **System & App Protection Override** (macOS 27.3 and later) or **Accessibility** (earlier versions): to
  see the hotkey in every app and to send ⌘V. On macOS 27.3 add the app with **+** and choose
  *Override System Protections*; access to single apps is not enough.

The app is signed ad hoc, and its signing requirement checks only the bundle identifier. macOS then
keeps the permissions after a rebuild, but any app with the same identifier gets them too. To close
this gap, sign with a certificate and remove `--requirements` from the `Makefile`.

## License

TinyASR is GPL-3.0 and is linked into the app, so a distributed build must follow GPL-3.0.
