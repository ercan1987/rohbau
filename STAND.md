# Stand von Rohbau

Zuletzt: 25.12.2026. **Aktuelle Richtung: „Die runde Insel“ (Ordner `insel/`), spielbar unter https://ercan1987.github.io/rohbau/insel/**

## Was Ercan will (zuerst lesen)
- Rohbau bleibt **Bauen und Crafting nach der Minecraft-Idee in der Ich-Perspektive**, aber eigenständig und **nicht viereckig**. Rund wurde vorgeschlagen und von ihm bestätigt
- Bruchbude und Hochhaus waren ihm „ein komplett anderes Game“. Nicht wieder abdriften
- Klare Führung und Ziel, lebendig, am Handy flüssig, darf sich nicht wie Arbeit anfühlen

## Die runde Insel (ausgebaut am 25.12.2026)
- Kern: Saugen, Mischen (8 Zutaten, 12 Entdeckungen), Formen (Strang, Kuppel, Wand, Brücke, Möbel, Turm mit Wendelrampe, Röhre, die auch Tunnel bohrt). Alles verschmilzt. Rückgängig-Knopf für die letzten 12 Bauten
- Welt: fünf Inseln (Heimat, Oles Insel, Vulkan, Pilzinsel, schwebende Wolkeninsel), Tag und Nacht, Wolkenschafe, Vögel, Fische, acht Bewohner mit Sprüchen
- Fahrzeuge: Betonmischer (Schlüssel liegt in der Höhle, fährt, springt, schwimmt) und Oles Kahn
- Materialien mit Eigenschaften: Gummi federt, Seife rutscht, Leuchtbeton leuchtet, Honig zum Klettern, Wolkenwatte lässt schweben, Turbo macht schnell, Keramik hält Lava, Regenbogen, Glas
- Geschichte mit 19 Aufträgen (`auftraege.gd`) bis zum großen Fest, danach frei bauen. 10 Erfolge im Stern-Buch, dort auch Grafik, Blick und Musik
- Spielstand: speichert nur Änderungen (etwa 13 KB). Alte Spielstände vom 24.12. werden übernommen (`_uebernimm`)
- Tempo: Rechenzeit je Bild halbiert (0,44 auf 0,22 ms nativ), ferne Inseln als vorberechnete einfachere Netze in `assets/welt/insel.bin`, automatische Sparstufe. Ab dem zweiten Start lädt alles vom Gerät, auch offline (`web/fest/sw.js`, Dateien mit `?v=` je Fassung)
- Technik: Abstandsfeld 256x64x256 mit weichem Netz direkt in GDScript, ein Teilnetz etwa 0,45 ms nativ. Keine Physik-Engine, Kollision gegen das Feld. Wände brauchen mindestens 0,37 m halbe Dicke, sonst entstehen Löcher
- Achtung in GDScript: `if a: x; if b: y` in einer Zeile, danach `else:` hängt am inneren `if`
- Geprüft: ganze Geschichte automatisch in drei Bedienarten, Spielstand, Knopf-Überdeckung auf fünf Bildschirmgrößen (`tests/lauf.sh knoepfe`), Chrome mit Handy-Simulation samt Offline-Start
- Nicht geprüft: echtes Handy, iPhone, Musik mit dem Ohr, ob es Menschen Spaß macht
- Nächste Ideen: Insel mit Freunden teilen (Spielstand als Link), eigene Formen speichern, selbst gebaute Fahrzeuge, Wetter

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
