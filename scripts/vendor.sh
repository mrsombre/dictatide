#!/bin/bash
# Fetches the pinned TinyASR sources with only the models the app uses,
# builds the static library and unpacks the models.
set -euo pipefail
cd "$(dirname "$0")/.."

COMMIT=39021c5372df3d311c9968583c60331e03ab097b
SRC=vendor/tinyasr
MODELS=(en-ru-uk.tzf fr-de.tzf en-es-it-pt.tzf ja.tzf zh.tzf silero_vad.onnx tinylid.bin)

if [ ! -d "$SRC/.git" ]; then
  git init -q "$SRC"
  git -C "$SRC" remote add origin https://github.com/dkaraush/tinyasr.git
fi
git -C "$SRC" sparse-checkout set --no-cone /Cargo.toml /LICENSE /README.md /src/ /include/ "${MODELS[@]/%/.gz}"
if [ "$(git -C "$SRC" rev-parse -q --verify HEAD || true)" != "$COMMIT" ]; then
  git -C "$SRC" fetch -q --depth 1 --filter=blob:none origin "$COMMIT"
  git -C "$SRC" checkout -q --detach "$COMMIT"
fi

(cd "$SRC" && MACOSX_DEPLOYMENT_TARGET=14.0 cargo build --release --features c-api)

mkdir -p vendor/lib vendor/models
cp "$SRC/target/release/libtinyasr.a" vendor/lib/
for model in "${MODELS[@]}"; do
  gunzip -c "$SRC/models/$model.gz" > "vendor/models/$model"
done
