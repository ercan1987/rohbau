# Stand

Zuletzt: 24.12.2026.

## Neue Richtung: „Bruchbude“
Der Auftraggeber fand Rohbau langweilig („fühlt sich wie Arbeit an“) und zu nah an Minecraft, im Gefühl und im Aussehen. Deshalb Neuausrichtung: ein Einbruchsspiel in einer Spielzeugstadt aus dem Bausatz, schräg von oben, Häuser klappen auf wie Puppenhäuser. Vorbild im Vorgehen: Dragon Quest Builders hat eine Idee übernommen und ein eigenes Spiel daraus gemacht.

- Testszene spielbar unter https://ercan1987.github.io/rohbau/bruchbude/
- Eigenes Godot-Projekt im Ordner `bruchbude/`, Ausgabe nach `docs/bruchbude/`
- **Offen: Urteil des Auftraggebers zu Look und Spaß.** Erst danach weiterbauen

### Was die Testszene kann
Eine Bank ausrauben: Hintertür knacken, Mauer sprengen oder vorne rein. Wachen und Kamera mit Sichtkegeln, Sack von hinten überziehen, Tresor, Beute auf dem Rücken (6 Teile, macht langsamer), ins Auto werfen, abhauen. Werkzeuge: Dynamit, Wand (passt sich in Lücken ein, Wachen rammen sie ein), Quakente (lockt an). Bei Alarm kommt Polizei in Wellen.

### Regeln für den eigenen Stil
- Keine Würfelwelt, keine Pixelmuster, keine Leiste mit 9 Fächern, keine Werkbank, kein Rohstoffabbau, keine Noppen auf Bauteilen
- Runde Kanten, Plastikglanz, unscharfer Bildrand wie bei einem Modell, Schneidematte als Tisch
- Figuren: Bohnenkörper, große Nase, Fäustlinge
- Ganze Bauteile setzen statt Block für Block, wenig Text, sofort Action

### Aufbau
`kit.gd` Formen aus Code, `city.gd` Stadt, Wege, Sicht und Aufklappen, `figure.gd` Figuren, `guard.gd` Wachen und Polizei, `car.gd` Autos, `game.gd` Ablauf, Steuerung, Kamera und Grafik-Automatik, `hud.gd` Anzeige, `tools/make_sound.py` Klänge und Musik.
Tests: `bruch.tscn` (alles einmal), `ehrlich.tscn` (Testspieler ohne Schummeln: leise schaffbar; laut wurde er erwischt, danach wurden Wachen langsamer gemacht), `look.tscn` (Bilder).

### Nächste Schritte, wenn es gefällt
Mehr Ziele mit eigenen Tricks (Museum, Yacht, Villa), die Bruchbude als ausbaubares Versteck, neue Bauteile (Rampe, Sprungschanze, Tunnel), Verfolgungsfahrt zum Mitlenken, Jobs aus Rohbau übernehmen.

---

# Rohbau (alte Version, bleibt spielbar)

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
