# Rohbau (Arbeitstitel)

**Im Browser spielen: https://ercan1987.github.io/rohbau/**

![Titelbild](docs/titel.png)

3D-Aufbauspiel in Godot 4.8. Ein Konzern wollte die ganze Welt bebauen und ging pleite. Du baust sie fertig.

## Starten
Projektordner in Godot 4.8 öffnen, F5. Web-Export: Voreinstellung „Web“ schreibt nach `docs/`, das ist die
GitHub-Pages-Seite. Danach macht
`python3 tools/make_single.py Rohbau.html` daraus eine einzelne Datei.

## Wo was liegt
- `tools/make_data.py`: alle Blöcke, Items, Rezepte. Danach `tools/make_assets.py` (Texturen, Icons) und `tools/make_sfx.py` (Klänge) laufen lassen
- `scripts/plot_gen.gd`: Weltgenerator, ein Grundstück ist 32x32 Blöcke
- `scripts/world.gd`, `mesher.gd`, `lighting.gd`: Blockwelt, Netze, Licht
- `scripts/concrete.gd`, `power.gd`, `module_tool.gd`: Beton, Strom, Fertigteile
- `scripts/machine.gd`, `machines.gd`: Walze, Bagger, Drohne
- `scripts/quests.gd`: Bauaufträge
- `tests/spiel.tscn`: spielt die Abläufe automatisch durch (`-- --test` anhängen)

Texturen, Icons und Klänge sind selbst erzeugt. Schriften: Barlow (OFL).
