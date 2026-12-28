#!/bin/bash
# Speaks phrases with macOS voices and checks that the recognizer returns their key words.
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --product transcribe-file
mkdir -p .tmp

failed=0
check() { # language, voice, phrase, expected words (regular expression)
  local file=".tmp/speech-$1-$2.aiff"
  say -v "$2" -o "$file" "$3"
  local output result
  output=$(.build/release/transcribe-file vendor/models "$file" "$1")
  result=$(grep '^= ' <<<"$output")
  if grep -qiE "$4" <<<"$result"; then echo "ok   $1 $2: ${result#= }"; else echo "FAIL $1 $2: ${result#= }"; failed=1; fi
  tail -1 <<<"$output"
}

check en Samantha "Please open the project and run all the tests. Then fix the first error." "run all the tests.*first error"
check ru Milena "Открой проект и запусти все тесты. Потом исправь первую ошибку." "запусти все тесты.*первую ошибку"
check auto Samantha "Please open the project and run all the tests. Then fix the first error." "run all the tests.*first error"
check auto Milena "Открой проект и запусти все тесты. Потом исправь первую ошибку." "запусти все тесты.*первую ошибку"
check uk Lesya "Відкрий проект і запусти всі тести." "всі тести"
exit $failed
