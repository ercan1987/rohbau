# Rohbau: das Hochhaus

Aufbauspiel ohne Blöcke: Mit dem Kran stapelst du halbe Turnhallen, U-Bahn-Wagen und Kirchtürme zum verrücktesten Hochhaus der Stadt. Es muss nur stehen bleiben.

Spielen: https://ercan1987.github.io/rohbau/hochhaus/

- `scripts/teile.gd`: alle Fundstücke (Umriss, Gewicht, Bewohner) und die Nachbarschaftsregeln
- `scripts/teil.gd`: ein Teil mit Physik. `scripts/mensch.gd`: Bewohner
- `scripts/spiel.gd`: Ablauf, Kran, Beton, Seile, Abende (`TAGE`), Kamera, Eingabe
- `scripts/buehne.gd`: Baustelle, Stadt, Kran, Licht, Zielhöhe (`ZIEL`). `scripts/hud.gd`: Anzeige
- `tools/klang.py`: erzeugt Klänge und Musik
- Tests: `tests/lauf.sh finger schnell 390x844 --touch`, `tests/lauf.sh spieler schnell seed=3 [--ohne|--dumm]`, Bilder mit `tests/lauf.sh look titel 1280x720`
- Webversion: `web/bauen.sh`, danach nach `main` pushen

Schriften: Bungee und Figtree (SIL Open Font License).
