# Third-party software

This repository contains no third-party code or models. The first build downloads TinyASR into `vendor/`,
which Git ignores.

## TinyASR

[TinyASR](https://github.com/dkaraush/tinyasr) recognizes the speech and detects the language.

| | |
|---|---|
| Source | <https://github.com/dkaraush/tinyasr> |
| Pinned version | [`39021c5`](https://github.com/dkaraush/tinyasr/tree/39021c5372df3d311c9968583c60331e03ab097b), set in [`scripts/vendor.sh`](../scripts/vendor.sh) |
| Model page | <https://huggingface.co/TelegramMessenger/TinyASR> |
| License | [GPL-3.0-or-later](https://github.com/dkaraush/tinyasr/blob/39021c5372df3d311c9968583c60331e03ab097b/LICENSE), for the library and the model files |

The build uses these files from the `models/` directory of TinyASR:

| File | Purpose |
|---|---|
| `fr-de.tzf` | French and German |
| `en-es-it-pt.tzf` | Spanish, Italian and Portuguese |
| `ja.tzf` | Japanese |
| `zh.tzf` | Chinese with Simplified or Traditional characters |
| `en-ru-uk.tzf` | speech recognition in English, Russian and Ukrainian |
| `tinylid.bin` | language detection |
| `silero_vad.onnx` | voice detection, from [Silero VAD](https://github.com/snakers4/silero-vad) (MIT) |

The TinyASR authors trained the models primarily on
[YODAS v3](https://huggingface.co/datasets/espnet/yodas3) (CC BY 3.0).

To use another TinyASR version, change `COMMIT` in `scripts/vendor.sh` and run `make test`.

## What the licenses mean for you

- **The source code of DictaTide** has the [MIT license](../LICENSE).
- **A build for yourself** has no extra conditions. GPL-3.0 lets you build, change and run the app
  privately.
- **A built app that you give to other people** contains TinyASR, so you must distribute the whole app under
  GPL-3.0. Include the license text and offer the complete source code: DictaTide, TinyASR at the version you
  used, and the build scripts. Keep the copyright notices of DictaTide and Silero VAD.

This page is a summary and not legal advice. The license texts have priority.
