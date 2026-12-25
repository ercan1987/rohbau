#!/bin/sh
# Test starten: tests/lauf.sh weg schnell [--touch]   (schnell = ohne Bild)   oder: tests/lauf.sh look titel sicht 1280x720
cd "$(dirname "$0")/.." && T=$1 && shift
F=$(godot --headless --import . 2>&1 | grep -A1 -E "Parse Error|Compile Error" | head -12); [ -n "$F" ] && echo "$F" && exit 1
if [ "$1" = schnell ]; then shift; timeout ${ZEIT:-100} godot --headless --path . --fixed-fps 60 "res://tests/$T.tscn" -- --test "$@" > /tmp/lauf.txt 2>&1
else xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy "res://tests/$T.tscn" -- --test "$@" > /tmp/lauf.txt 2>&1; fi
grep -E "^OK|^Info|FEHLER|Fehler|SCRIPT ERROR|SHADER|at: .*(scripts|tests)" /tmp/lauf.txt | head -120
