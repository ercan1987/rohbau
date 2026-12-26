#!/bin/bash
# Baut das Spiel für den Browser nach docs/ und gibt den großen Dateien eine Versionskennung.
# Schlanke Engine: LH_VORLAGE=/pfad/tempo.zip tools/export.sh
cd "$(dirname "$0")/.."
[ -n "$LH_VORLAGE" ] && sed -i "s#custom_template/release=\"[^\"]*\"#custom_template/release=\"$LH_VORLAGE\"#" export_presets.cfg
timeout 300 godot --headless --path . --export-release Web docs/index.html > /tmp/ex.txt 2>&1; grep -E "ERROR|rror" /tmp/ex.txt | head
sed -i 's#custom_template/release="[^"]*"#custom_template/release=""#' export_presets.cfg
V=$(cat docs/index.js docs/index.pck docs/index.wasm | sha1sum | cut -c1-10)
sed -i "s/__V__/$V/g" docs/index.html; cp web/sw.js docs/sw.js
echo "Version $V"; ls -la docs/index.* | awk '{print $5,$9}'
