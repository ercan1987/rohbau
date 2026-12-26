# Loothattan

**Im Browser spielen: https://ercan1987.github.io/rohbau/**

![Titelbild](docs/titel.jpg)

Geld, Macht und Ruhm in einer Stadt aus Blöcken. Du fängst mit einem geklauten Sportwagen und einem Wohnwagen an und hörst mit dem höchsten Turm der Stadt auf. Dazwischen: Läden bauen, Automaten sprengen, der Polizei davonfahren, vier Gangs ihre Viertel abnehmen, Follower sammeln. Unter deinem Grundstück wächst ein Versteck, deine Crew plant mit dir Coups, Käse wird geschmuggelt, Straße für Straße wechselt den Besitzer. Alles, was steht, lässt sich einreißen.

Läuft am Rechner mit Maus und Tastatur und am Handy im Querformat mit Touch-Steuerung. Gebaut in Godot 4.8. Wo das Projekt steht, wie man baut und testet: [STAND.md](STAND.md)

## Wo was liegt
- `scripts/karte.gd`, `plot_gen.gd`: Stadtplan und Gebäude, vorgerechnet mit `tools/backen.tscn`
- `scripts/world.gd`, `mesher.gd`, `lighting.gd`, `fern.gd`: Blockwelt, Netze, Licht, Fernmodell
- `scripts/story.gd`, `reich.gd`, `plan.gd`, `gangs.gd`, `jobs.gd`: Geschichte, Einnahmen, Baupläne, Gangs, Jobs
- `scripts/versteck.gd`, `crew.gd`, `coups.gd`, `schmuggel.gd`, `krieg.gd`, `stadt.gd`, `leben.gd`: Versteck, Crew, Coups, Käseschmuggel, Bandenkrieg, Viertel, Wetter und Ereignisse
- `scripts/player.gd`, `kampf.gd`, `vehicle.gd`, `traffic.gd`, `police.gd`, `person.gd`, `people.gd`: Figur, Waffen, Verkehr, Polizei, Leute
- `scripts/hud.gd`, `phone.gd`, `touch.gd`, `minimap.gd`, `marks.gd`: Anzeige und Bedienung
- `tools/`: Texturen, Icons, Klänge, Musik, alles selbst erzeugt

Schriften: Barlow (OFL). Hier liegt auch [Das Hochhaus](https://ercan1987.github.io/rohbau/hochhaus/), ein früherer Versuch.
