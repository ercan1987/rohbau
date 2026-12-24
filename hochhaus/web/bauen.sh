#!/bin/sh
# Webversion nach ../docs/hochhaus/ bauen. Danach committen und nach main pushen, GitHub Pages veröffentlicht docs/
cd "$(dirname "$0")/.." && mkdir -p ../docs/hochhaus && godot --headless --import . >/dev/null 2>&1
godot --headless --path . --export-release Web ../docs/hochhaus/index.html && cp web/fest/* ../docs/hochhaus/ && rm -f ../docs/hochhaus/*.import
