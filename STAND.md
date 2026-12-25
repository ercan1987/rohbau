# Stand von Rohbau

Zuletzt: 26.12.2026. **Zur Zeit pausiert.** „Die runde Insel“ ist seit 26.12.2026 ein eigenes Projekt mit eigenem Namen: **Dollopelago** (Repo `ercan1987/dollopelago`, https://ercan1987.github.io/dollopelago/). Unter `docs/insel/` liegt nur noch eine Weiterleitung, die geteilte Inseln (`#i=`) mitnimmt und den alten Zwischenspeicher räumt. **Nicht löschen**, sonst gehen alte Links ins Leere.

## Was hier liegt
- Die alte Blockwelt (Hauptordner), spielbar unter https://ercan1987.github.io/rohbau/
- Das Hochhaus (`hochhaus/`), spielbar unter https://ercan1987.github.io/rohbau/hochhaus/
- Ausgelagert: Bruchbude (`ercan1987/bruchbude`) und Dollopelago (`ercan1987/dollopelago`). Dort nicht mehr von hier aus arbeiten
- Die Zweige `engine*` gehören zu Dollopelago und sind dort ebenfalls vorhanden, hier werden sie nicht mehr gebraucht

## Offen
- Ercan hat noch nicht gesagt, wie es mit Rohbau weitergeht. Die Blockwelt fand er langweilig und zu nah an Minecraft, das Hochhaus war ihm „ein komplett anderes Game“

## Das Hochhaus (früherer Versuch, bleibt spielbar)
- Anlass: Ercan wollte, dass Rohbau ein Aufbauspiel bleibt, aber keine Minecraft-Kopie ist. Deshalb keine Würfel, kein Abbauen, keine Egosicht
- Kern: 14 schräge Fundstücke mit dem Kran einhängen, schwenken, absetzen. Echte Physik in einer Ebene. In jedem Teil wohnt jemand mit Vorlieben, Nachbarn beeinflussen sich (`REGELN` in `teile.gd`)
- Tag: 3 bis 4 Teile aussuchen. Abend: Brise, Hausparty, Erdbeben, Herbststurm. Was steht, bringt Miete. Hilfen: Beton, Seil, Pfeiler. Ziel: nach einem Abend höher als der Fernsehturm (24 m)
- Abgrenzung: Tower Bloxx und Nachbauten = Kran pendelt von allein, nur Zeitpunkt zählt. „Built for Scales“ (itch.io) hat ebenfalls Räume mit Nachbarschaftseffekt und ist am nächsten dran. Unser Eigenes: Kran selbst führen, schräge Teile, Bewohner mit Namen und Meinung, Seile und Beton, rote Schnittkanten als Stil
- Schwierigkeit mit Testspieler gemessen: Abend 1 harmlos, am Abend 4 fällt ohne Seile und Beton fast jeder Turm um
- Handy: Hoch- und Querformat, automatische Sparstufe (Schatten aus, geringere Auflösung)
- Achtung in GDScript: `if a: x; if b: y` in einer Zeile, danach `else:` hängt am inneren `if`
- Nicht geprüft: echtes Handy, iPhone, Musik mit dem Ohr, ob es Menschen Spaß macht
- Nächste Ideen: Aufträge („Turm mit drei Lauten und Oma, und keiner ist sauer“), mehr Teile, Stadtteile mit eigenen Regeln, Spielstand speichern, Bewohner besuchen sich

---
# Alte Blockwelt (pausiert)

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
