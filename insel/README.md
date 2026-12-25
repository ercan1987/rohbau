# Rohbau: die runde Insel

Aufbau- und Craftingspiel aus der Ich-Perspektive, ganz ohne Würfel. Du saugst die Landschaft auf, mischst daraus im Betonmischer neue Materialien und formst Stränge, Kuppeln, Wände, Brücken, Türme, Röhren und Möbel. Fünf Inseln, acht Bewohner, ein fahrender Betonmischer und ein Kahn.

Spielen: https://ercan1987.github.io/rohbau/insel/

**Computer:** WASD laufen, Leertaste springen, linke Maustaste sprühen, rechte saugen, Mausrad Material, 1 bis 9 Form, E mischen, F ein- und aussteigen, Z zurück, Tab Buch, M Ton. **Handy:** links laufen, rechts umschauen, Knöpfe für Sprühen, Saugen, Hopp.

- `scripts/welt.gd`: formbarer Boden (Abstandsfeld 256x64x256, weiches Netz), Formen, Materialien
- `scripts/spiel.gd`: Ablauf, Pistole, Rezepte (`REZEPT`), Speichern, Eingabe
- `scripts/auftraege.gd`: Geschichte, Bewohner, Erfolge. `scripts/fahrzeug.gd`: Mischer und Kahn. `scripts/moebel.gd`: Möbel
- `scripts/spieler.gd`: Laufen, Schwimmen, Gummi, Seife. `scripts/kiesel.gd`: Bewohner. `scripts/deko.gd`: Pflanzen, Zutaten, Mischer, Boote. `scripts/hud.gd`: Anzeige
- `scripts/rennen.gd`, `scripts/wetter.gd`: Rennen mit Geist, Regenschauer
- `scripts/teilen.gd`: packt die Insel in einen Link und wieder aus
- `tools/backen.gd` und danach `python3 tools/packen.py`: Netze und Fernmodelle neu rechnen, ohne die Insel zu ändern. `tools/welt_machen.gd`: formt die Inseln neu, samt vorberechneten Netzen. `tools/klang.py`: Klänge und Musik
- Tests: `tests/lauf.sh weg schnell [--touch 390x844]` spielt alle Aufträge durch, `tests/lauf.sh sichern schnell --sichern`, `tests/lauf.sh tempo schnell`, Knöpfe auf allen Bildschirmgrößen: `tests/lauf.sh knoepfe --touch 390x700 844x390`, Bilder: `tests/lauf.sh look titel sicht 1280x720`
- Weitere Tests: `tests/lauf.sh flitzer schnell` (alle Fahrzeuge, Rennen, Regen), `ruckler schnell` (längste Bilder), `tests/lauf.sh leben schnell` (Bewohner), `teilen schnell` (Link und Vorlagen), `teile --touch 390x700` (Zeichenaufrufe je Gruppe)
- Webversion: `web/bauen.sh`, danach nach `main` pushen

Schriften: Titan One und Figtree (SIL Open Font License).
