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

# These extra voices are optional on macOS.
voices=$(say -v '?')
check_voice() {
  if grep -q "^$2 " <<<"$voices"; then
    check "$@"
  else
    echo "skip $1: install the $2 voice to test this language"
  fi
}

check_voice de Anna "Guten Morgen. Heute ist ein schöner Tag." "schöner Tag"
check_voice fr Thomas "Bonjour, je voudrais réserver une table pour deux personnes." "deux personnes"
check_voice it Alice "Buongiorno, vorrei prenotare un tavolo per due persone." "due persone"
check_voice es Mónica "Buenos días. Quiero reservar una mesa para dos personas." "dos personas"
check_voice pt Luciana "Bom dia. Quero reservar uma mesa para duas pessoas." "duas pessoas"
check_voice ja Kyoko "こんにちは。今日はとてもいい天気ですね。" "天気"
check_voice zh-Hans Tingting "你好，今天天气很好，我们一起去公园散步吧。" "公园"
check_voice zh-Hant Meijia "你好，今天天氣很好，我們一起去公園散步吧。" "公園"

# Finished sentences must arrive during the audio, and the parts must join into the same text.
check_live() { # language, voice, phrase, expected number of early parts, expected words (regular expression)
  local file=".tmp/speech-live-$1-$2.aiff"
  say -v "$2" -o "$file" "$3"
  local output result parts
  output=$(.build/release/transcribe-file vendor/models "$file" "$1")
  result=$(grep '^= ' <<<"$output")
  parts=$(grep -c '^+ ' <<<"$output" || true)
  if [ "$parts" -ge "$4" ] && grep -qiE "$5" <<<"$result"; then echo "ok   live $1 $2: ${result#= }"; else echo "FAIL live $1 $2 ($parts parts): ${result#= }"; failed=1; fi
  grep '^+ ' <<<"$output" || true
}

en="Please open the project and run all the tests. [[slnc 1000]] Then fix the first error in the logs. [[slnc 1000]] After that, write a short report."
ru="Открой проект и запусти все тесты. [[slnc 1000]] Потом исправь первую ошибку в логах. [[slnc 1000]] После этого напиши короткий отчёт."
check_live en Samantha "$en" 2 "all the tests\\. Then fix.*logs\\. After that"
check_live ru Milena "$ru" 2 "все тесты\\. Потом исправь.*логах\\. После этого"
check_live auto Samantha "$en" 2 "all the tests\\. Then fix.*logs\\. After that"
check_live auto Milena "$ru" 2 "все тесты\\. Потом исправь.*логах\\. После этого"
exit $failed
