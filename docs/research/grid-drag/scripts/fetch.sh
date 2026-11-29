#!/bin/sh
# fetch.sh <url> <name>  -> pages/<name>.html and pages/<name>.txt (URL and date on line 1, article body, image list)
U="$1"; N="$2"; P=/Users/hafang/Repositories/Cutling/docs/research/grid-drag/pages
UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
curl -sL -A "$UA" -o "$P/$N.html" "$U"
python3 -I /Users/hafang/Repositories/Cutling/docs/research/grid-drag/scripts/extract.py "$P/$N.html" "$U" > "$P/$N.txt"
wc -c "$P/$N.txt"
