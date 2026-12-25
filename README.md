# Rohbau (Arbeitstitel)

Hier liegen die alte Blockwelt (unten beschrieben) und [Das Hochhaus](https://ercan1987.github.io/rohbau/hochhaus/) in `hochhaus/`. „Die runde Insel“ heißt jetzt [Dollopelago](https://ercan1987.github.io/dollopelago/) und hat ein [eigenes Repo](https://github.com/ercan1987/dollopelago).

**Im Browser spielen: https://ercan1987.github.io/rohbau/**

![Titelbild](docs/titel.png)

3D-Aufbauspiel in Godot 4.8. Ein Konzern wollte die ganze Welt bebauen und ging pleite. Du baust sie fertig.

**Ziel:** Vom Fernsehturm kommt nachts der alte Schichtplan für die Baumaschinen. Wer ihn fertig baut, übernimmt die Bauleitung. Fünf Etappen führen dahin: ankommen, das erste Haus, Strom für die Straße, der Coup in der Konzernbank, der Turm.

Läuft am Rechner mit Maus und Tastatur und am Handy im Querformat mit Touch-Steuerung. Wo das Projekt gerade steht: [STAND.md](STAND.md)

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
- `scripts/touch.gd`: Laufstick, Umsehen und Knöpfe fürs Handy. `UI.t()` tauscht Tastennamen in Texten gegen Knöpfe
- `scripts/quality.gd`: misst die Bildrate und passt Auflösung, Sichtweite und Schatten an
- `web/shell.html`: Webseite rund ums Spiel (Vollbild, Querformat, Kamera-Aussparung)
- `tools/make_radio.py`: erzeugt die Musik der Radiosender
- `tests/weg.tscn`: läuft die ganze Geschichte ab, zweite Hälfte mit `-- --test teil2`
- `tests/coup.tscn`: prüft Polizei, Jobs und Bank-Coup
- `tests/handy.tscn`: spielt mit simulierten Fingern, `-- --test touch 844x390`
- `tests/mess.tscn`, `tests/rufe.tscn`: Rechenzeiten und Zeichenaufrufe
- `tests/spiel.tscn`: prüft die einzelnen Systeme (`-- --test` anhängen)

Texturen, Icons, Klänge und Musik sind selbst erzeugt. Schriften: Barlow (OFL).
