#!/bin/sh
# Test starten: tests/lauf.sh spieler 640x360   (auch: look titel|teile). Braucht xvfb und Godot 4.8
cd "$(dirname "$0")/.." && T=$1 && shift
godot --headless --import . >/dev/null 2>&1
if [ "$1" = schnell ]; then shift; godot --headless --path . --fixed-fps 60 "res://tests/$T.tscn" -- --test "$@" 2>&1 | grep -E "^OK|^Tag|^Info|FEHLER|Fehler|SCRIPT ERROR|Parse|at: .*(scripts|tests)"; exit; fi
xvfb-run -a -s "-screen 0 1280x1280x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy "res://tests/$T.tscn" -- --test "$@" 2>&1 | grep -E "^OK|^Tag|^Info|FEHLER|Fehler|SCRIPT ERROR|Parse|ERROR|at: .*(scripts|tests)"
