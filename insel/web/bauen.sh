#!/bin/sh
# Webversion nach ../docs/insel/ bauen. Danach committen und nach main pushen, GitHub Pages veröffentlicht docs/
cd "$(dirname "$0")/.." && mkdir -p ../docs/insel && godot --headless --import . >/dev/null 2>&1
python3 web/engine/pruefe.py || exit 1
# Schlanke Engine aus dem Zweig engine-fertig-tempo holen, falls sie hier noch fehlt
[ -f web/engine/web_schlank.zip ] || { git fetch -q origin engine-fertig-tempo && git show FETCH_HEAD:web_nothreads_release_tempo.zip > web/engine/web_schlank.zip; }
godot --headless --path . --export-release Web ../docs/insel/index.html && cp web/fest/* ../docs/insel/ && rm -f ../docs/insel/*.import
V=$(cat ../docs/insel/index.pck ../docs/insel/index.js | sha1sum | cut -c1-10); W=$(sha1sum ../docs/insel/index.wasm | cut -c1-10)
sed -i "s/__V__/$V/g; s/__W__/$W/g" ../docs/insel/index.html && echo "Fassung $V, Engine $W"
