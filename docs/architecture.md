# Architecture

The app is a Swift package. Speech recognition comes from [TinyASR](third-party.md), a Rust library that
the app calls through its C API.

| Target | Role |
|---|---|
| `DictaTide` | the app: hotkey, microphone, windows, paste |
| `DictaTideCore` | recognition: audio conversion, language detection, text assembly |
| `CTinyASR` | makes the C headers of TinyASR available to Swift and links the library |
| `transcribe-file` | a command that recognizes a sound file; `make test` uses it |

## One dictation

1. `HotkeyMonitor` sees the press of the hotkey.
2. `OutputMuter` mutes the default output device.
3. `Microphone` records, and `Resampler` converts the audio to 16 kHz mono.
4. `Transcription` sends the audio to TinyASR and returns the text recognized so far. `PreviewPanel` shows
   this text, and `WavesPanel` shows the voice level.
5. TinyASR marks a sentence as final after a pause, or when the next sentence follows. A final sentence never
   changes, so `Paster` pastes it at once into the focused app.
6. The release of the hotkey stops the recording 0.2 seconds later, and the earlier sound state returns.
7. `Paster` pastes the rest of the text.

Speech without a sentence end is pasted after about 20 seconds, at the longest pause between words.

Another key pressed while the hotkey is held cancels the dictation. Sentences already pasted stay.

## Language detection

The *Auto* language chooses between English and Russian. The app detects the language after 1.5 seconds of
audio and tries again each second until the result is reliable. Before it pastes the first sentence, it checks
the language again on the longer recording. If the first result was wrong, it recognizes the recording again in
the correct language. After the first paste the language stays the same until the end of the dictation.

Select other languages in Settings. DictaTide loads the selected model in the background.
The app saves the selection after the model loads.
