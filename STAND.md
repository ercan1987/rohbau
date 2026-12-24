# Stand von Rohbau

Zuletzt: 24.12.2026. Pausiert: Ercan fand das Spiel langweilig und zu nah an Minecraft. Daraus entstand Bruchbude, das seit 24.12.2026 ein eigenes Projekt ist (Repo `ercan1987/bruchbude`).

Spielbar unter https://ercan1987.github.io/rohbau/

## Was der Auftraggeber will
- Echtes Aufbauspiel nach dem Minecraft-Prinzip in modernem Setting, ausdrücklich keine Kopie
- Klare Führung und ein klares Ziel, lebendige Stadt mit Menschen, Fahrzeugen und Autoschlüsseln
- „GTA meets Minecraft“: Spielideen im Geist von GTA 6, aber keine Namen, Figuren oder Orte daraus
- Muss auch am Handy flüssig spielbar sein

## Fertig
- Blockwelt, Beton, Strom, Fertigteile, Nachtbetrieb, fünf Etappen bis zum Fernsehturm
- Menschen, Verkehr, Fahndung mit sechs Sternen, Jobs, Werkstatt, Bank-Coup, Radio, Minikarte
- Handy: Touch-Steuerung, eigene Oberfläche, automatische Grafik, Vollbild, Installation auf dem Startbildschirm

## Entscheidungen
- Keine Schusswaffen, Ton bleibt comichaft
- Am Handy nur Querformat
- Handy ohne echte Schatten, dafür Schattenflecken (`blobs.gd`)
- Anzeige am Handy wird in ein eigenes Bild gezeichnet (`Main.view`), nur jedes zweite oder dritte Bild neu
- Spielstand hat Version 3, Version 2 wird übernommen (`Main.upgrade`)

## Noch nicht geprüft
- Bildrate auf echten Handys. Messwerte: Pause-Menü oder `?werte` an die Adresse hängen
- iPhone/Safari wurde nicht getestet, nur Chrome mit Handy-Simulation
- Radiomusik nur erzeugt, nie angehört

## Nächste Ideen
- Kaufbare Geschäfte: Ruine ausbauen, bringt täglich Geld (zuletzt vorgeschlagen)
- Rita als zweite Spielfigur, Hubschrauber und Boote, selbst gebaute Fahrzeuge, Bewohner, die einziehen

## Veröffentlichen
`godot --headless --path . --export-release Web docs/index.html`, Tests in `tests/` laufen lassen, nach `main` pushen. GitHub Pages liest `docs/`.
