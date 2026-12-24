# Rohbau: die runde Insel

Aufbau- und Craftingspiel aus der Ich-Perspektive, ganz ohne Würfel. Du saugst die Landschaft auf, mischst daraus im Betonmischer neue Materialien und formst Würste, Kuppeln, Wände und Brücken.

Spielen: https://ercan1987.github.io/rohbau/insel/

**Computer:** WASD laufen, Leertaste springen, linke Maustaste sprühen, rechte saugen, Mausrad Material, 1 bis 4 Form, E mischen, M Ton. **Handy:** links laufen, rechts umschauen, Knöpfe für Sprühen, Saugen, Hopp.

- `scripts/welt.gd`: formbarer Boden (Abstandsfeld 128x64x128, weiches Netz), Formen, Materialien
- `scripts/spiel.gd`: Ablauf, Pistole, Rezepte (`REZEPT`), Aufträge (`_texte`, `pruefe`), Speichern, Eingabe
- `scripts/spieler.gd`: Laufen, Schwimmen, Gummi, Seife. `scripts/kiesel.gd`: Bewohner. `scripts/deko.gd`: Pflanzen, Zutaten, Mischer, Boote. `scripts/hud.gd`: Anzeige
- `tools/welt_machen.gd`: formt die Startinsel neu. `tools/klang.py`: Klänge und Musik
- Tests: `tests/lauf.sh weg schnell [--touch 390x844]` spielt alle Aufträge durch, `tests/lauf.sh sichern schnell --sichern`, `tests/lauf.sh tempo schnell`, Bilder: `tests/lauf.sh look titel sicht 1280x720`
- Webversion: `web/bauen.sh`, danach nach `main` pushen

Schriften: Titan One und Figtree (SIL Open Font License).
