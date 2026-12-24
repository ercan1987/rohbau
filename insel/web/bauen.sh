#!/bin/sh
# Webversion nach ../docs/insel/ bauen. Danach committen und nach main pushen, GitHub Pages veröffentlicht docs/
cd "$(dirname "$0")/.." && mkdir -p ../docs/insel && godot --headless --import . >/dev/null 2>&1
godot --headless --path . --export-release Web ../docs/insel/index.html && cp web/fest/* ../docs/insel/ && rm -f ../docs/insel/*.import
