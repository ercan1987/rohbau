# Stand von Loothattan (Repo `rohbau`)

Zuletzt: 26.12.2026. **Loothattan** ist der Nachfolger der alten Blockwelt „Rohbau“: ein Mix aus Blockwelt und Gangster-Großstadt. Spielbar unter https://ercan1987.github.io/rohbau/ . Der Name ist Claudes Vorschlag (exakte Suche am 26.12.2026: null Treffer), Ercan hat ihn noch nicht bestätigt. Erst danach Repo umbenennen oder eigenes anlegen.

## Was der Auftraggeber will
- Weg vom Namen Rohbau. Es geht um **Geld, Macht und Ruhm**, „GTA x Minecraft mit allem Drum und Dran“
- Zeitgemäße Texturen, nicht so grob verpixelt wie im Original
- Klare Führung und klares Ziel, lebendige Stadt, darf sich nicht wie Arbeit anfühlen
- Muss am Handy flüssig laufen. Läuft über GitHub im Browser
- Eigenes Spiel: keine Namen, Figuren, Orte, Marken aus GTA oder Minecraft

## Was drin ist
- Feste Stadt, 12x12 Grundstücke mit 5 Vierteln (`karte.gd`), alles zerstörbar. Blöcke, Licht, Fernmodell und Karte sind vorgerechnet (`assets/stadt.bin`, `karte.bin`)
- **Geld:** Betriebe (Imbiss, Bar, Gelddruckerei, Club, Casino) verdienen von selbst, Wert aus Fläche unter Dach und Ausstattung (`reich.gd`). Automaten sprengen, Läden überfallen, Bank-Tresor, fünf Jobs
- **Macht:** vier Gangs mit Hauptquartier und Boss (`gangs.gd`), danach eigene Fahne hissen, Viertel zahlt Miete. Ab Kapitel 2 greifen Gangs Betriebe an
- **Ruhm:** Follower durch Sprünge, Drifts, Fluchten, Höhe, Graffiti. Schaltet Waffen und Baupläne frei
- Baupläne bauen sich selbst (`plan.gd`), auf dem eigenen Grundstück feste Plätze für Imbiss und Bar. Turmetagen stapeln sich bis zur Krone
- 11 Fahrzeugarten samt Motorrad und Hubschrauber, Drift, Schaden, Fuhrpark mit Lieferung (`vehicle.gd`, `traffic.gd`)
- 7 Schusswaffen, Granaten, Dynamit, Raketen mit echten Löchern (`kampf.gd`), Zielhilfe am Handy
- Polizei mit 5 Sternen, SWAT und Hubschrauber. Sie kennt nur gesehene Kleidung und Autos
- Geschichte: 33 Schritte in 5 Kapiteln (`story.gd`), Vega führt durchs Spiel

## Großer Ausbau (seit 26.12.2026, Ercan: „ok alles nacheinander“)
Sein Eindruck von Version 1: gefällt, viel Potenzial, aber eintönig. Leitgedanke: **Was du baust, entscheidet, wie es dir als Gangster geht.** Schleife: Versteck, Crew, Coup planen, Beute heimbringen, verteidigen, bessere Räume.
1. [x] **Versteck** (`versteck.gd`, `wegfeld.gd`): 7 Räume unter dem eigenen Grundstück, Beutetresor mit Waschen, Geschütze, Stacheln, Überfälle und Razzien. Angreifer suchen echte Wege und hacken sich durch Wände
2. [x] **Crew** (`crew.gd`): 9 Leute mit Können, Macke, Lieblingsblock, Laune und Lohn. Höchstens zwei kommen mit
3. [x] **Coups** (`coups.gd`): Juwelier, Geldbote, Casino, Bank, Frachter. Ausspähen, einen von vier Wegen wählen, Säcke heimbringen
4. [x] **Schmuggel** (`schmuggel.gd`): Schwarzkäse kaufen (Laster, Boot, Tunnel), in der Käseschmiede reifen lassen, als Trüffelkäse liefern (selbst oder Crew), Kurse je Viertel, Überfälle unterwegs. Der Tunnel braucht ein Tunneltor im Versteck und eins am Wasser mit begehbarem Weg dazwischen
5. [x] **Bandenkrieg** (`krieg.gd`): jedes Grundstück hat einen Besitzer, Zeichen sprühen und halten übernimmt es. Verhältnis, Geschenke, Bündnis, Verrat, Wachtürme der Gangs. Vier verschiedene Bosskämpfe (Granaten, Flucht im Sportwagen, Schutzfeld mit Generatoren, Verstärkung per Aufzug)
6. [x] **Viertel umbauen** (`stadt.gd`, `plan.gd`): Abriss, Mietshaus, Park, Mauer, Wachturm, Villa, Hotel, eigene Baupläne merken. Glanz, Nachtleben, Wohnen und Chaos ändern Leute, Autos und Einnahmen
7. [x] **Abwechslung** (`leben.gd`): fünf Wetterlagen, Abwürfe, vier Zufallsereignisse, 20 goldene Tauben, vier kleine Geschichten, Tuning mit Nitro

## Figuren: die Kantköpfe (`figur.gd`, seit 26.12.2026)
- Wunsch von Ercan: etwas mehr wie Minecraft, aber anders und eigenständig, und nichts Verbuggtes
- Eigene Merkmale: gefaste Kanten, breites Kinn, Blocknase, Balkenbrauen, Keiloberkörper, große Hände und Schuhe mit heller Sohle, Stufenhaare, fünf Kleidungsmuster. Ein Netz je Figur, Knie, Ellbogen, Blinzeln und Mund bewegt `toon.gdshader`
- Der Schritt zählt nach Weg, alle Winkel laufen weich nach. Neue Haltungen in `Figur.takt` ergänzen
- **Behobener Fehler:** Godot schaltet `_process` beim Einhängen in den Baum wieder ein. Die Spielfigur wurde dadurch jedes dritte Bild an den Startpunkt gesetzt. `set_process(false)` deshalb immer NACH `add_child`
- Kamera: erst zur Schulter, dann nach hinten (`Player._platz`), Zäune und Glas zählen nicht
- Ansehen: Testszenen `studio`, `figur`, `echt`

## Entscheidungen
- Coup-Grundstücke werden danach von selbst repariert (`World.frisch`)
- Alte Spielstände: Schritte werden über den Titel gemerkt (`story.erledigt`), neue kommen dazwischen
- Waffen sind erlaubt (früher nicht), aber comichaft: kein Blut, Getroffene fallen um und verschwinden
- Nach dem Tod Klinik (8 % Geld), nach Verhaftung Wache (12 %)
- Auf Fahrbahnen darf nicht gebaut werden, sonst überall
- Strandstraße ganz im Süden ohne Verkehr: Rennstrecke mit gelben Rampen
- Spielstand `user://loothattan.sav`, Version 1. Alte Rohbau-Stände passen nicht
- Das Handy im Spiel hält alles an

- Schaden am Spieler ist je Sekunde begrenzt (`Player.hurt`), am Handy stärker
- Verbündete und eigene Straßen: Reste besiegter Gangs greifen weiter an, damit nach dem Finale etwas los ist

## Geprüft am 26.12.2026 (großer Ausbau)
- Ganze Geschichte automatisch durchgelaufen (33 Schritte; Schnösel braucht zerstörte Generatoren, eigener Test `bosse`)
- Alle Coups mit allen Wegen, Überfall auf das Versteck, Lieferungen, Tunnel, Boot, Straßenkämpfe, Bosse, Abriss, alle Baupläne, Wetter, Ereignisse, Geschichten, Tuning, Speichern und Laden, alte Stände
- Falle gefunden und überall behoben: `if a: x; if b: y` in einer Zeile, `else` darunter hängt am inneren `if`. Suchen mit dem Prüfskript `tools/else_falle.py`

## Geprüft am 26.12.2026 (Version 1)
- Ganze Geschichte automatisch von Schritt 1 bis 24 durchgelaufen, dazu alle Jobs, Verfolgung, Verkehr, Speichern und Laden, alle Baupläne
- Webfassung in Chrome geladen und losgefahren, Handy-Ansicht mit Touch simuliert
- Veröffentlichte Seite auf Ercans Rechner geöffnet: Titelbild 120 Bilder je Sekunde in höchster Stufe. Im Spiel selbst nicht messbar, weil der versteckte Browserbereich Seiten auf ein Bild je 600 ms drosselt
- Rechenzeit der Skripte rund 1 ms je Bild am Rechner, 190 bis 280 Zeichenaufrufe in der Handy-Stufe

## Optimierung (26.12.2026, Ercan: „Weitere Optimierung“)
- Gemessen mit `probe profil` (Rechenzeit je Bild am Rechner, vorher -> nachher): zu Fuß 2,2 -> 1,8 ms, Neonviertel 2,4 -> 1,9, Autofahrt 3,6 -> 3,0, längster Aussetzer bei der Fahrt 30 -> 7 ms
- `Toon.mesh(teile, fein)`: Form und Farbe getrennt zwischengespeichert (neue Figur 3,7 -> 0,4 ms), `fein=false` ist das einfache Netz für die Ferne (Menschen ab 16 m am Handy / 26 m, Autos ab 30 / 48 m). Im Titelbild werden die Netze vorgewärmt (`main._vorwaermen`)
- Geparkte Autos schlafen und schauen alle 15 Bilder nach dem Boden. `World.box_hits` liest Säulen direkt. `World.eile()` gibt dem Nachladen nur dann viel Zeit, wenn in der Nähe etwas fehlt (`probe nachladen`: auch zehnmal langsamer keine Lücke näher als 32 m)
- Browser: `tools/export.sh` hängt eine Versionskennung an js/pck/wasm, `web/sw.js` speichert sie. Zweiter Start ohne Download, läuft auch ohne Netz, neue Version kommt sofort. `?frisch` schaltet den Speicher nicht ein
- Anfang mit echten Eingaben gefilmt (`probe film`, `film2`) und behoben: Polizei fuhr in Mannis Werkstatt und versperrte sie (jetzt `TOR` in `vehicle._chase`, erste Fahrt ohne Rammen), Lackieren zählt schon halb drin, Kamera steckte in Zäunen, kurzer Tastendruck ging bei wenig Bildern verloren, Bauen-Seite zeigt oben „Für deinen Auftrag“ (`Story.gesucht`)
- Überfälle: Angreifer gruben sich längs durch Mauern (Wandkosten fehlten in `Wegfeld.naechste`), pendelten am Schacht, saßen in Höfen fest. Prüfung: `probe raidzwei`. Wer beim Kämpfen in einem Spalt klemmt, kommt nach ein paar Sekunden frei wieder (`person._frei`, Prüfung `probe schutz`)

## Nicht geprüft
- Echtes Handy, iPhone/Safari, Klänge mit dem Ohr, ob Schwierigkeit und Preise Menschen Spaß machen

## Nächste Ideen
- Eigene Fahrzeugfarben, Leute für Läden einstellen, Wasserpolizei, Bestenliste, mehr kleine Geschichten

## Bauen und prüfen
- Daten: `tools/make_data.py`, dann `make_tex.py`, `make_icons.py`, `make_sfx.py`, `make_icon.py`
- Nach Änderungen an `plot_gen.gd`, `karte.gd` oder Blöcken Stadt neu backen: `godot --headless --path . res://tools/backen.tscn` (30 s)
- Tests: `xvfb-run godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 res://tests/probe.tscn -- --test geschichte` (auch `versteck crew raid coup boot handel krieg bosse viertel leben altstand allesspeichern anfang laden knall polizei hafen handy bauten speichern verkehr jagd jobs last touch`), Bilder in `/tmp/p_*.png`
- Veröffentlichen: `LH_VORLAGE=/pfad/tempo.zip tools/export.sh` (setzt Vorlage, Versionskennung und `sw.js`, leert die Vorlage wieder), nach `main` pushen
- Schlanke Engine: Zweig `engine` baut per GitHub Actions eine kleine Web-Vorlage (Ergebnis in `engine-fertig-*`). Benutzt wird `tempo`: Zip aus dem Zweig holen und beim Export als `custom_template/release` in `export_presets.cfg` eintragen (danach wieder leeren). Neue Godot-Klasse im Spiel: `profil.py` neu laufen lassen und Zweig pushen, der Bau dauert etwa 15 Minuten

## Was sonst noch hier liegt
- `docs/insel/`: Weiterleitung zu **Dollopelago** (`ercan1987/dollopelago`). **Nicht löschen**, sonst gehen alte Links und geteilte Inseln ins Leere
- `hochhaus/`, spielbar unter https://ercan1987.github.io/rohbau/hochhaus/
- Die alte Blockwelt mit Beton, Strom und Nachtbetrieb: Commit `3323524`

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
