#!/bin/bash
# The date column of run.sh with the process's own locale set to each language (NSDataDetector reads the system's locale, so a German
# date is found only when the person's Mac is German): one process per language, no OCR.
cd "$(dirname "$0")"
bin="${1:?built run.sh binary}"
for f in $(ls ../../Cutling | grep '\.lproj$' | sed 's/\.lproj//'); do
  id=$(echo "$f" | tr '-' '_')
  LANG_ONLY=$f SKIP_OCR=1 "$bin" -AppleLanguages "($f)" -AppleLocale "$id" | grep "^$f |" | awk -F'|' '{print $1 "|" $2}'
done
