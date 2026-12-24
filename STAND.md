# Stand von Rohbau

Zuletzt: 24.12.2026. **Aktuelle Richtung: „Die runde Insel“ (Ordner `insel/`), spielbar unter https://ercan1987.github.io/rohbau/insel/**

## Was Ercan will (zuerst lesen)
- Rohbau bleibt **Bauen und Crafting nach der Minecraft-Idee in der Ich-Perspektive**, aber eigenständig und **nicht viereckig**. Rund wurde vorgeschlagen und von ihm bestätigt
- Bruchbude und Hochhaus waren ihm „ein komplett anderes Game“. Nicht wieder abdriften
- Klare Führung und Ziel, lebendig, am Handy flüssig, darf sich nicht wie Arbeit anfühlen

## Die runde Insel (Testversion, 24.12.2026)
- Kern: Saugen, Mischen (zwei Zutaten im Betonmischer, 8 Entdeckungen), Formen (Wurst, Kuppel, Wand, Brücke). Alles verschmilzt
- Materialien haben Eigenschaften: Gummi federt, Seife rutscht, Leuchtbeton leuchtet, Glas ist durchsichtig
- Aufträge: Rita (aus der alten Blockwelt) bekommt Kuppel, Tür, Licht. Brücke zu Ole, Antenne vom Pilzfelsen, Boot bringt drei Nachbarn mit eigenen Hauswünschen, danach frei bauen
- Technik: Abstandsfeld mit weichem Netz direkt in GDScript, ein Teilnetz etwa 0,4 ms nativ, 0,7 ms im Browser. Keine Physik-Engine, Kollision gegen das Feld. Wände brauchen mindestens 0,37 m halbe Dicke, sonst entstehen Löcher
- Spielstand wird im Browser gespeichert (alle 20 s und nach jedem Auftrag)
- Achtung in GDScript: `if a: x; if b: y` in einer Zeile, danach `else:` hängt am inneren `if`
- Nicht geprüft: echtes Handy, iPhone, Musik mit dem Ohr, ob es Menschen Spaß macht
- Nächste Ideen: Fahrzeuge (der alte Mischer fährt), mehr Inseln zum Verbinden, Lava und Wasser als Material, Tiere, Möbel, eigene Formen speichern

## Das Hochhaus (früherer Versuch, bleibt spielbar)
- Anlass: Ercan will, dass Rohbau ein Aufbauspiel bleibt, aber keine Minecraft-Kopie ist. Deshalb keine Würfel, kein Abbauen, keine Egosicht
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
