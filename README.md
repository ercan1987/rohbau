# Rohbau (Arbeitstitel)

**Im Browser spielen: https://ercan1987.github.io/rohbau/**

![Titelbild](docs/titel.png)

3D-Aufbauspiel in Godot 4.8. Ein Konzern wollte die ganze Welt bebauen und ging pleite. Du baust sie fertig.

**Ziel:** Vom Fernsehturm kommt nachts der alte Schichtplan für die Baumaschinen. Wer ihn fertig baut, übernimmt die Bauleitung. Fünf Etappen führen dahin: ankommen, das erste Haus, Strom für die Straße, der Coup in der Konzernbank, der Turm.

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
- `scripts/quests.gd`: Etappen, Aufträge, Wegweiser, Ritas Texte
- `scripts/sites.gd`: Bauplätze mit blauem Bauplan und Materialliste
- `scripts/people.gd`, `person.gd`: Passanten, Gespräche, Gefallen
- `scripts/vehicle.gd`, `traffic.gd`: Autos, Schlüssel, Verkehr, Streifenwagen
- `scripts/police.gd`: Fahndung mit sechs Sternen, Zeugen, Kameras, Steckbrief
- `scripts/jobs.gd`, `lock.gd`: Handy-Jobs, Mannis Werkstatt, Schlösser knacken
- `scripts/minimap.gd`: gedrehte Karte
- `tools/make_radio.py`: erzeugt die Musik der Radiosender
- `tests/weg.tscn`: läuft die ganze Geschichte ab, zweite Hälfte mit `-- --test teil2`
- `tests/coup.tscn`: prüft Polizei, Jobs und Bank-Coup
- `tests/spiel.tscn`: prüft die einzelnen Systeme (`-- --test` anhängen)

Texturen, Icons, Klänge und Musik sind selbst erzeugt. Schriften: Barlow (OFL).
