class_name Coups
extends Node
## Die großen Dinger: ausspähen, Weg wählen, zuschlagen, Beute heimbringen.
const ZIELE := {
	"juwelier": {"name": "Juwelier Blendwerk", "k": Vector2i(-2, -2), "ruhm": 0, "sterne": 2, "saecke": 3, "wache": 4, "text": "Klein, fein, drei Tresore im Hinterzimmer", "bild": "vitrine",
		"punkte": [[Vector3(20.5, 0, 10.6), "Vorn: Glas und drei Kameras. Drinnen stehen Wachen."], [Vector3(30.5, 0, 20.5), "Das Dach ist aus Glas. Am Hinterhof steht ein Gerüst."], [Vector3(16.5, 0, 30.2), "Hinter dieser Wand liegen die Tresore. Der Boden ist weich."]],
		"posten": [Vector3(20.5, 25.02, 16), Vector3(15.5, 25.02, 19), Vector3(26, 25.02, 24.5), Vector3(20, 25.02, 24.5), Vector3(24.5, 25.02, 15.5), Vector3(17, 25.02, 24.4)],
		"tunnel": [[16, 19, 30, 16, 24, 30], [16, 19, 25, 16, 20, 30], [16, 21, 25, 16, 24, 25]], "leitern": [[17, 19, 30, 17, 24, 30], [17, 19, 25, 17, 24, 25]], "dach": [[20, 31, 18, 21, 31, 18]], "dachleiter": [[22, 25, 18, 22, 31, 18]]},
	"bote": {"name": "Der Geldbote", "k": Vector2i(0, 0), "ruhm": 300, "sterne": 2, "saecke": 4, "wache": 0, "text": "Ein Panzerwagen voller Bargeld fährt quer durch die Stadt", "bild": "bargeld", "punkte": [], "posten": []},
	"casino": {"name": "Casino Goldene Gans", "k": Vector2i(0, 3), "ruhm": 900, "sterne": 3, "saecke": 8, "wache": 6, "text": "Der Tresor liegt im Keller hinter Panzerbeton", "bild": "roulette",
		"punkte": [[Vector3(20.5, 0, 10.6), "Vorn viel Betrieb. Bewaffnete an den Tischen."], [Vector3(31.5, 0, 26.5), "Der Aufzug hinten rechts fährt in den Keller."], [Vector3(16.5, 0, 30.6), "Hinter dem Haus nur Rasen. Darunter liegt die Kellerwand."]],
		"posten": [Vector3(20.5, 25.02, 19), Vector3(16, 25.02, 23), Vector3(25, 25.02, 23), Vector3(26.5, 17.02, 18), Vector3(26.5, 17.02, 22), Vector3(18.5, 17.02, 20), Vector3(16.5, 17.02, 17), Vector3(21, 25.02, 14)],
		"tunnel": [[18, 17, 30, 18, 24, 30], [18, 17, 25, 18, 18, 30]], "leitern": [[19, 17, 30, 19, 24, 30]], "dach": [], "dachleiter": []},
	"bank": {"name": "Bank von Loothattan", "k": Vector2i(0, -5), "ruhm": 1500, "sterne": 4, "saecke": 6, "wache": 7, "text": "Panzerkammer, zwölf Meter unter dem Marmor", "bild": "gold",
		"punkte": [[Vector3(18.5, 0, 10.4), "Vorn Säulen, Marmor und zu viele Kameras."], [Vector3(29.5, 0, 22.5), "Der Hinterhof ist nur Rasen. Perfekt für einen Schacht."], [Vector3(20.5, 0, 30.5), "Unter der Straße läuft der alte Kanal."]],
		"posten": [Vector3(18.5, 25.02, 17), Vector3(14, 25.02, 24), Vector3(23, 25.02, 24), Vector3(18.5, 12.02, 15), Vector3(20.5, 12.02, 15), Vector3(16, 25.02, 17), Vector3(21, 25.02, 17), Vector3(15, 12.02, 15)],
		"tunnel": [[28, 12, 18, 28, 24, 18], [22, 12, 16, 28, 13, 18]], "leitern": [[29, 12, 18, 29, 24, 18]], "dach": [], "dachleiter": []},
	"frachter": {"name": "Frachter Fette Berta", "k": Vector2i(6, -1), "ruhm": 3000, "sterne": 4, "saecke": 7, "wache": 8, "text": "Schwimmt, stinkt nach Käse und hat zwei Kapitänstresore", "bild": "ware",
		"punkte": [[Vector3(-3.5, 0, 14.5), "Eine Holzbrücke führt an Bord. Gut bewacht."], [Vector3(-3.5, 0, 26.5), "Hinten liegt die Kommandobrücke mit zwei Tresoren."], [Vector3(-3.5, 0, 12.5), "Unter der Wasserlinie ist der Rumpf dünn."]],
		"posten": [Vector3(9, 27.02, 9), Vector3(9.5, 27.02, 19), Vector3(5.6, 27.02, 12.5), Vector3(13.4, 27.02, 13), Vector3(9.5, 27.02, 25), Vector3(8.5, 19.02, 16), Vector3(10.5, 19.02, 22), Vector3(10.5, 19.02, 8)],
		"tunnel": [[4, 20, 17, 4, 22, 18]], "leitern": [], "dach": [], "dachleiter": []}}
const WEGE := {
	"tunnel": {"name": "Durch den Boden", "preis": 900, "text": "Ein Tunnel führt direkt an die Tresore. Der Alarm geht erst los, wenn du sie öffnest.", "k": "vorschlag", "alarm": 45.0},
	"tuer": {"name": "Durch die Hintertür", "preis": 1400, "text": "Türen offen, Kameras tot, Dachluke auf. Wachen sind noch da.", "k": "dietrich", "alarm": 30.0},
	"verkleidung": {"name": "In Uniform", "preis": 1100, "text": "Du trägst Wachdienst. Solange du keine Waffe zeigst, lassen sie dich durch, und der Ausweis öffnet Stahltüren.", "k": "tuch", "alarm": 25.0},
	"krach": {"name": "Mit Krach", "preis": 1500, "text": "Drei Leute stürmen mit dir hinein. Stahltüren sprengst du auf.", "k": "mp", "alarm": 12.0}}
var game: Main
var ziel := ""
var phase := 0            # 0 nichts, 1 ausspähen, 2 läuft, 3 Flucht
var weg := ""
var gesehen: Dictionary = {}
var gelaufen: Dictionary = {}     # Ziel -> wie oft
var ruhe: Dictionary = {}         # Ziel -> Restzeit
var saecke := 0
var alarm := -1.0
var laut := false
var bote: Vehicle = null
var wachen: Array = []
var _t := 0.0
var _uhr := 0.0

func ort(k: String, p: Vector3) -> Vector3: var q: Vector2i = ZIELE[k].k; return Vector3(q.x * 32 + p.x, p.y if p.y > 1 else Karte.Y, q.y * 32 + p.z)
func mitte(k: String) -> Vector3: return ort(k, Vector3(20.5, 25.02, 20.5)) if k != "frachter" else ort(k, Vector3(9.5, 27, 15))
func bereit(k: String) -> String:
	if game.reich.follower < ZIELE[k].ruhm: return "ab %s Followern" % Hud.tsd(ZIELE[k].ruhm)
	if ruhe.get(k, 0.0) > 0: return "wird noch bewacht: %d min" % ceili(ruhe[k] / 60)
	return "" if not game.versteck.teile.planungstisch.is_empty() else "braucht einen Planungstisch"
func starten(k: String) -> void:
	if phase > 0 or bereit(k) != "": return
	if k != "bote" and game.player.pos().distance_to(mitte(k)) > 24: _frisch(k)
	ziel = k; phase = 1; gesehen = {}; weg = ""; saecke = 0; laut = false; Sfx.play("auftrag"); Bus.quest_event.emit("coup_start", 1)
	if k == "bote": _bote_los(); return
	if gelaufen.get(k, 0) > 0: gesehen = {0: true, 1: true, 2: true}; Bus.toast.emit("Den Laden kennst du schon. Wähl gleich deinen Weg", "planungstisch")
	else: Bus.say.emit("Vega", "%s also. Schau es dir von drei Seiten an, ohne Waffe in der Hand. Dann machen wir einen Plan." % ZIELE[k].name, People.VEGA)
func abbrechen() -> void:
	if phase == 0: return
	_ende(); Bus.toast.emit("Coup abgeblasen", "planungstisch")
func _ende() -> void:
	for m: Variant in wachen: if is_instance_valid(m): m.queue_free()
	wachen.clear(); phase = 0; ziel = ""; weg = ""; alarm = -1; if is_instance_valid(bote): bote.set_meta("frei", true)
	bote = null

func wegpreis(w: String) -> int: return 0 if ziel == "juwelier" and gelaufen.is_empty() else int(WEGE[w].preis * (.7 if (w == "tunnel" and game.crew.hat("bau")) or (w == "tuer" and game.crew.hat("hack")) or (w == "krach" and game.crew.hat("wand")) else 1.0))
func geht(w: String) -> bool: return not (w == "tuer" and ziel == "frachter")
func plane(w: String) -> void:
	if phase != 1 or gesehen.size() < 3 or not game.zahle(wegpreis(w), WEGE[w].name): return
	weg = w; phase = 2; alarm = -1; laut = false; saecke = 0; _uhr = 0; var z: Dictionary = ZIELE[ziel]; var b: Array = []; var o := Vector3i(z.k.x * 32, 0, z.k.y * 32)
	match w:
		"tunnel":
			for e: Array in z.tunnel: for y in range(e[1], e[4] + 1): for x in range(mini(e[0], e[3]), maxi(e[0], e[3]) + 1): for q in range(mini(e[2], e[5]), maxi(e[2], e[5]) + 1): b.append([o + Vector3i(x, y, q), 0])
			for e: Array in z.leitern: for y in range(e[1], e[4] + 1): b.append([o + Vector3i(e[0], y, e[2]), 71])
		"tuer":
			var p := Plot.new(); p.key = z.k; game.world._fill_plot(p)
			for id: int in [61, 94]:
				var i := p.blocks.find(id)
				while i >= 0: b.append([o + Vector3i(i / 3072, i % 96, (i / 96) & 31), 0]); i = p.blocks.find(id, i + 1)
			for e: Array in z.dach: for x in range(e[0], e[3] + 1): b.append([o + Vector3i(x, e[1], e[2]), 0])
			for e: Array in z.dachleiter: for y in range(e[1], e[4] + 1): b.append([o + Vector3i(e[0], y, e[2]), 71])
		"verkleidung": game.player.vorher = game.player.outfit; if not 7 in game.player.owned: game.player.owned.append(7)
		"krach": for i in 3: game.leibwaechter(true)
	if w == "verkleidung": game.player.umziehen(7)
	for e: Array in b: game.world.set_block(e[0], e[1], false)
	game.give(DB.id("dynamit"), 3 if game.crew.hat("dieb") else 5)
	Bus.toast.emit("Der Plan steht: %s. Dynamit für die Tresore ist dabei" % WEGE[w].name, WEGE[w].k); Bus.say.emit("Vega", {"tunnel": "Der Schacht ist gegraben. Der Einstieg ist hinter dem Haus.", "tuer": "Hintertür offen, Kameras aus. Jetzt oder nie.", "verkleidung": "Steht dir. Bauch rein, Waffe weg, freundlich nicken.", "krach": "Deine Leute sind geladen. Also, in jeder Hinsicht."}[w] if ziel != "frachter" or w != "tunnel" else "Unter der Wasserlinie ist jetzt ein Loch im Rumpf. Schwimm am Kai hinüber.", People.VEGA)

func drin(p: Vector3) -> bool:
	if ziel == "" or ziel == "bote": return false
	var q := p - Vector3(ZIELE[ziel].k.x * 32, 0, ZIELE[ziel].k.y * 32); return q.x > (11 if ziel != "frachter" else 3) and q.x < 31 and q.z > (12 if ziel != "frachter" else 1) and q.z < 30
## Tresor in der Nähe des Ziels: gibt Säcke statt Bargeld
func tresor(v: Vector3i, von_hand := false) -> bool:
	if phase < 2 or ziel == "" or ziel == "bote" or not drin(Vector3(v)): return false
	var n := 1 if ziel == "juwelier" else 2; game.fx.drop(Vector3(v) + Vector3(.5, .8, .5), DB.id("beutesack"), n); saecke += n; Bus.quest_event.emit("tresor", 1); ausloesen(von_hand); return true
func ausloesen(leise := false) -> void:
	if phase != 2 or alarm >= 0: return
	alarm = float(WEGE[weg].alarm) + (30.0 if game.crew.hat("hack") else 0.0) + (15.0 if leise else 0.0); Sfx.play("alarm", .5); Bus.toast.emit("Stiller Alarm! Noch %d Sekunden, bis die Polizei anrollt" % int(alarm), "kamera")
func krach_leise() -> void: if drin(game.player.pos()): ausloesen(true)
func krach() -> void:
	if phase != 2 or laut: return
	laut = true
	for m: Variant in wachen: if is_instance_valid(m): m.wut = 200

func _process(dt: float) -> void:
	if not game.laeuft(): return
	for k: String in ruhe.keys(): ruhe[k] -= dt; if ruhe[k] <= 0: ruhe.erase(k); _frisch(k)
	if phase == 0: return
	_uhr += dt
	if alarm > 0:
		alarm -= dt
		if alarm <= 0: alarm = 0; game.police.report("Überfall: %s" % ZIELE[ziel].name, ZIELE[ziel].sterne); game.police._spawn_t = .5; krach()
	_t -= dt
	if _t > 0: return
	_t = .25; var pl := game.player; var pp := pl.pos()
	if ziel == "bote": _bote_lauf(); return
	if phase == 1:
		for i in 3:
			if gesehen.has(i): continue
			var p := ort(ziel, ZIELE[ziel].punkte[i][0])
			if p.distance_to(pp) < 4.5:
				if pl.waffe().size(): Bus.toast.emit("Steck die Waffe weg, das fällt auf", "pistole"); return
				gesehen[i] = true; Sfx.play("klick"); game.hud.plus("Ausgespäht %d von 3" % gesehen.size(), UI.YELLOW); Bus.say.emit("Vega", ZIELE[ziel].punkte[i][1], People.VEGA); Bus.quest_event.emit("spaehen", 1)
				if gesehen.size() == 3: Bus.toast.emit("Alles gesehen. Öffne im Handy die Coups und wähl deinen Weg", "planungstisch")
		return
	# Wachen aufstellen, sobald du in der Nähe bist
	if wachen.is_empty() and mitte(ziel).distance_to(pp) < 58 and game.world.is_loaded(floori(mitte(ziel).x), floori(mitte(ziel).z)) and phase == 2:
		var n: int = mini(ZIELE[ziel].posten.size(), int(ZIELE[ziel].wache) + gelaufen.get(ziel, 0) - (2 if weg == "tuer" else 0))
		for i in n:
			var m := Person.make(game, ort(ziel, ZIELE[ziel].posten[i]), "Wache", {"shirt": "2f3e55", "pants": "1f2329", "hat": "1b2740", "weste": "3a4a63", "schuh": "15171c"}); m.job = "gang"; m.gang = "wache"; m.gun = ["pistole", "pistole", "mp", "schrotflinte"][i % 4] if ZIELE[ziel].sterne < 4 else ["mp", "schrotflinte", "sturmgewehr"][i % 3]; m.hp = 45 + ZIELE[ziel].sterne * 12; m.maxhp = m.hp; m.yaw = PI
			if not game.world.box_hits(m.body.pos, Person.HW, Person.H): game.people.add_child(m); wachen.append(m)
			else: m.free()
	if phase == 2:
		if not laut:
			for m: Variant in wachen:
				if not is_instance_valid(m) or m.tot >= 0: continue
				var d: float = m.body.pos.distance_to(pp); var tarn := weg == "verkleidung" and pl.outfit == 7 and pl.waffe().is_empty() and pl._waffe_t <= 0
				if m.wut > 0 or not tarn and d < (14 if pl.waffe().size() else 8) and (drin(pp) or pl.waffe().size()) and absf(m.body.pos.y - pp.y) < 5 and game.world.sees(m.body.pos + Vector3(0, 1.5, 0), pp + Vector3(0, 1.3, 0)): m.sagt("Halt! Überfall!"); krach(); ausloesen(); break
		if drin(pp) and pl.waffe().size() and laut: ausloesen()
		if saecke >= ZIELE[ziel].saecke or saecke > 0 and not drin(pp) and pp.distance_to(mitte(ziel)) > 40: _flucht()

func _flucht() -> void:
	phase = 3; ausloesen(); game.hud.kapitel("Und jetzt weg!", "Bring die Säcke in dein Versteck"); Bus.quest_event.emit("coup_beute", 1)
	if game.crew.hat("fahrer") and game.player.riding == null:
		var k := Karte.bei(mitte(ziel) if ziel != "frachter" else mitte(ziel) - Vector3(20, 0, 0)); var v := Vehicle.neu(game, "sportwagen", "1d2026", Vehicle.lane(k, 0, 0) + Vector3(14, 0, 0), -PI / 2)
		if not game.world.box_hits(v.body.pos, .9, 1.4): game.traffic.add_child(v); game.traffic.besitz(v); game.wegpunkt = v.body.pos + Vector3(0, 2.4, 0); Bus.toast.emit("Kalle hat dir einen Fluchtwagen hingestellt", "schluessel")
		else: v.free()
func abgeliefert(n: int) -> void:
	if phase != 3 and not (phase == 2 and saecke > 0) or n == 0: return
	var z := ziel; var gut: bool = saecke >= ZIELE[z].saecke; gelaufen[z] = gelaufen.get(z, 0) + 1; ruhe[z] = 420.0; var f := 150 + int(ZIELE[z].ruhm * .25) + (150 if gut else 0); game.reich.ruhm(f, "Coup: %s" % ZIELE[z].name); game.crew.stimmung(12); game.versteck.verdacht = minf(100, game.versteck.verdacht + 18)
	game.hud.kapitel("Coup gelungen!" if gut else "Immerhin etwas", "%d Säcke aus: %s, %d:%02d Minuten" % [n, ZIELE[z].name, int(_uhr) / 60, int(_uhr) % 60]); game.post("Stadtfunk", "Einbruch: %s ausgeräumt. Die Polizei sucht jemanden mit sehr guten Manieren." % ZIELE[z].name); _ende(); Bus.quest_event.emit("coup", 1); Bus.quest_event.emit("coup_" + z, 1); game.krieg_neid()
	if game.player.outfit == 7: game.player.umziehen(game.player.vorher)
func verloren() -> void:
	if phase < 2: return
	var n := game.player.inv.count(DB.id("beutesack")); if n: game.player.inv.take(DB.id("beutesack"), n)
	ruhe[ziel] = 150.0; _ende(); Bus.toast.emit("Coup gescheitert. In ein paar Minuten kannst du es wieder versuchen", "planungstisch")
## Alles wieder heil: Handwerker waren da
func _frisch(k: String) -> void: if ZIELE[k].punkte.size(): game.world.frisch(ZIELE[k].k)

# ---------- Geldbote ----------
func _bote_los() -> void:
	phase = 2; weg = "krach"; Bus.say.emit("Vega", "Der Panzerwagen ist schon unterwegs. Ramm ihn, beschieß ihn, sperr ihm die Straße. Hinten gehen die Türen auf, wenn er genug hat.", People.VEGA); bote = null; _uhr = 0
func _bote_lauf() -> void:
	var pp := game.player.pos()
	if phase == 3: return
	if not is_instance_valid(bote):
		for i in 20:
			var k := Karte.bei(pp) + Vector2i(randi_range(-2, 2), randi_range(-2, 2)); var d := randi() % 4; var nx := k + Vehicle.DV[d]
			if not Karte.fahrbar(k) or not Karte.fahrbar(nx): continue
			var p := Vehicle.lane(k, d, d).lerp(Vehicle.lane(nx, d, d), .5); if p.distance_to(pp) < 40 or p.distance_to(pp) > 80 or not game.world.is_loaded(floori(p.x), floori(p.z)) or game.world.box_hits(p, .9, 1.4): continue
			bote = Vehicle.neu(game, "bote", "4d5a45", p, atan2(-Vehicle.DV[d].x, -Vehicle.DV[d].y)); bote.ai = true; bote.race = true; bote.dir = d; bote.corner = nx; bote.set_meta("bote", true); bote.hp += gelaufen.get("bote", 0) * 60; game.traffic.add_child(bote); return
		return
	if bote.hp < Vehicle.KINDS.bote.hp * .5 and saecke == 0:
		saecke = ZIELE.bote.saecke; bote._stuck = 0; for i in saecke: game.fx.drop(bote.body.pos - bote.heading() * 3 + Vector3(randf_range(-1, 1), 1.4, randf_range(-1, 1)), DB.id("beutesack"), 1)
		game.police.report("Panzerwagen ausgeraubt", 2); Sfx.at("crash", bote.body.pos, 1); phase = 3; game.hud.kapitel("Die Türen sind auf!", "Sammel die Säcke ein und bring sie ins Versteck"); Bus.quest_event.emit("coup_beute", 1); bote.set_meta("frei", true); return
	if _uhr > 300: Bus.toast.emit("Der Geldbote ist im Depot verschwunden", "bargeld"); ruhe["bote"] = 120; bote.set_meta("frei", true); _ende()

func marken() -> Array:
	var o: Array = []; var c := Color("ff8a1f")
	if phase == 1 and ziel != "bote": for i in 3: if not gesehen.has(i): o.append([ort(ziel, ZIELE[ziel].punkte[i][0]) + Vector3(0, 1.8, 0), c])
	if phase == 2: o.append([bote.body.pos + Vector3(0, 3, 0) if is_instance_valid(bote) else mitte("bote"), c] if ziel == "bote" else [ort(ziel, {"juwelier": Vector3(16.5, 26, 26), "casino": Vector3(16, 19, 20), "bank": Vector3(18, 13, 15), "frachter": Vector3(9.5, 28.5, 26)}[ziel]), c])
	if phase == 3 and game.versteck.da(): o.append([game.versteck.mitte() + Vector3(0, 1.4, 0) if game.player.pos().distance_to(game.versteck.mitte()) < 16 else Vector3(28.5, 27.5, 22), c])
	return o
func zeile() -> String:
	match phase:
		1: return "%s: ausspähen %d von 3" % [ZIELE[ziel].name, gesehen.size()] if gesehen.size() < 3 else "Wähl im Handy unter Coups deinen Weg"
		2: return ("%s: %d von %d Säcken" % [ZIELE[ziel].name, saecke, ZIELE[ziel].saecke] if ziel != "bote" else "Stopp den Panzerwagen") + ("   Polizei in %d s" % ceili(alarm) if alarm > 0 else "")
		3: return "Bring die Säcke in dein Versteck"
	return ""
func save() -> Dictionary: return {"g": gelaufen, "r": ruhe, "flucht": [ziel, weg, saecke] if phase == 3 else []}
func laden(d: Dictionary) -> void:
	gelaufen = d.g; ruhe = d.r
	if d.flucht.size(): ziel = d.flucht[0]; weg = d.flucht[1]; saecke = d.flucht[2]; phase = 3; alarm = 0
