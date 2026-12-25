# Stand von Rohbau

Zuletzt: 25.12.2026. **Aktuelle Richtung: „Die runde Insel“ (Ordner `insel/`), spielbar unter https://ercan1987.github.io/rohbau/insel/**

## Was Ercan will (zuerst lesen)
- Rohbau bleibt **Bauen und Crafting nach der Minecraft-Idee in der Ich-Perspektive**, aber eigenständig und **nicht viereckig**. Rund wurde vorgeschlagen und von ihm bestätigt
- Bruchbude und Hochhaus waren ihm „ein komplett anderes Game“. Nicht wieder abdriften
- Klare Führung und Ziel, lebendig, am Handy flüssig, darf sich nicht wie Arbeit anfühlen

## Die runde Insel (Stand 25.12.2026, dritter Ausbau)
Ercan hat am 25.12. zugestimmt: erste 5 Minuten, kleinere Engine, Teilen per Link, Handy-Feinschliff, alles nacheinander. Ist umgesetzt.
- Kern: Saugen, Mischen (8 Zutaten, 12 Entdeckungen), Formen (Strang, Kuppel, Wand, Brücke, Möbel, Turm, Röhre, Vorlage). Alles verschmilzt. Rückgängig für die letzten 12 Bauten
- **Anfang**: saugen, sprühen, Schlüssel aus dem Boden saugen, mit dem Mischer fünf Beerenblasen platt fahren, Gummi mischen und hüpfen. Erst danach Beton und das erste Haus. Reihenfolge steht in `ORDNUNG` in `auftraege.gd`, die Nummern der Aufträge bleiben fest (alte Spielstände)
- **Mehrere Wege** zu Ole, Antenne und Nuri (Brücke, Mischer, Kahn, Gummi, Honig, Wolke), die Bewohner kommentieren den Weg
- **Bewohner reagieren** (`_leben` in `auftraege.gd`): schauen sich Bauten an, hüpfen auf Gummi, rutschen auf Seife, sitzen und schlafen auf Möbeln, gehen wieder heim
- **Vorlagen**: Gebautes in einer Kugel kopieren und aus beliebigem Material neu hinstellen, mit Fundament am Hang (`kopiere`, `stemple` in `welt.gd`). Bis zu 8 werden gespeichert
- **Insel teilen** (Stern-Buch, Optionen): die ganze Insel steckt im Link hinter `#i=`, kein Server, keine Datenbank. Normale Insel etwa 3.500 Zeichen, komplett durchgespielt etwa 6.300 (`teilen.gd`, lernender Bereichskodierer). Besuch speichert nie über den eigenen Stand. Fassung 2 seit dem dritten Ausbau (mit Fahrzeugen und Rennen), Links der Fassung 1 werden weiter gelesen. **Achtung: Wird `insel.bin` neu geformt, passen alte Links nicht mehr** (Kennung im Link, Meldung im Spiel). Kurze Links gingen nur mit Datenbank, dafür bräuchte es Ercans Freigabe
- **Eigene Fahrzeuge** (Form Fahrzeug, `fahrzeug.gd` `flitzer`, `_raeder_dran` in `spiel.gd`): Gebautes markieren, es wird aus der Welt genommen und bekommt Räder, Augen und Lenker. Der Hauptstoff bestimmt das Fahrgefühl (Tabelle `EIGEN`, elf Arten). Höchstens drei, Aufsaugen zerlegt und gibt Material zurück. Bleibt in der Ich-Perspektive, das hat Ercan so gewünscht
- **Rennen** (`rennen.gd`): Renntore sind Möbel, Tor 1 startet die Uhr, das letzte ist das Ziel. Die Bestfahrt fährt als Geist mit und steckt auch im Link, Besucher fahren also gegen den Besitzer. Kiris Strecke mit sieben Toren kommt automatisch im Auftrag 22
- **Wetter** (`wetter.gd`): Regenschauer, Pflanzen wachsen viermal so schnell, Räder rutschen leicht, unterm Dach bleibt es trocken, danach Regenbogen. Ein einziges Netz, keine Rechenzeit
- Welt: fünf Inseln, Tag und Nacht, Schafe, Vögel, Fische, acht Bewohner. Fahrzeuge: Betonmischer und Oles Kahn. 21 Aufträge bis zum Fest, 14 Erfolge
- Handy: Vibration, große Knöpfe, Linkshänder (alles in den Optionen)
- **Schlanke Engine**: eigene Godot-Vorlage ohne ungenutzte Teile, 5,2 statt 9,6 MB Download und etwa 10 % schneller beim Formen. Gebaut über GitHub Actions im Zweig `engine`, Ergebnis in `engine-fertig-tempo`. `web/bauen.sh` holt sie und bricht ab, wenn das Spiel eine fehlende Klasse benutzt (`web/engine/pruefe.py`). Dann im Zweig `engine` `profil.py` neu laufen lassen und pushen, dauert grob eine Stunde. Veraltete Funktionen fehlen darin (zum Beispiel `Image.create`, stattdessen `create_empty`)
- Tempo: Zeichenaufrufe am Handy halbiert (Start 261 auf 131, Pilzinsel 401 auf 222): Anzeige zeichnet Kreise und Kästen aus einer Textur und sortiert Texte, Boden in Säulen. Rechenzeit je Bild etwa 0,22 ms nativ. Ab dem zweiten Start lädt alles vom Gerät, auch offline (`web/fest/sw.js`)
- Download: Engine 5,3 MB und Spieldaten 2,3 MB. `insel.bin` ist von `tools/packen.py` gepackt (Netze in Zellen gerundet, zstd 22)
- Ruckler: Sprühen, Saugen und Bauen zusammen höchstens etwa 4,5 ms je Bild (nativ gemessen), nur noch der sichtbar veränderte Bereich wird neu vernetzt. Messen mit `tests/lauf.sh ruckler schnell`. Einmaliger Hänger beim Kopieren großer Vorlagen (40 bis 90 ms nativ) ist noch offen
- Falle: Gepackte Felder in einer Liste (`[S, M]`) teilen sich den Speicher mit dem Original, also `duplicate()`
- Technik: Abstandsfeld 256x64x256 mit weichem Netz direkt in GDScript. Keine Physik-Engine. Wände brauchen mindestens 0,37 m halbe Dicke, sonst entstehen Löcher. `tools/backen.gd` rechnet nur die Fernmodelle neu
- Achtung in GDScript: `if a: x; if b: y` in einer Zeile, danach `else:` hängt am inneren `if`
- Tests: siehe `insel/README.md`. Ganze Geschichte in drei Bedienarten, Spielstand samt Besuch und kaputtem Link, Bewohner, Vorlagen, Knöpfe auf sechs Bildschirmgrößen, Chrome mit Handy-Simulation
- Nicht geprüft: echtes Handy, iPhone, Musik mit dem Ohr, ob es Menschen Spaß macht. Service Worker läuft im Browserfenster der Claude-App nicht (liegt an dem Fenster)
- Nächste Ideen: Mitfahrer im eigenen Fahrzeug, Anhänger, Unterwasserwelt, Besucher können Grüße hinterlassen (bräuchte Datenbank)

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
