class_name Gangs
extends Node
## Vier Gangs halten vier Viertel. Hauptquartier räumen, Boss besiegen, eigene Fahne hissen: Das Viertel gehört dir.
const WER := {
	"hafen": {"name": "Die Kraken", "boss": "Kapitänin Krake", "farbe": "e8552d", "hq": "h", "mast": Vector3i(21, 31, 25), "bossort": Vector3(21.5, 25.02, 27.5), "waffen": ["pistole", "schlaeger", "pistole", "schrotflinte"], "bosswaffe": "schrotflinte", "leben": 45.0, "bossleben": 220.0, "miete": 90,
		"posten": [Vector3(20, 0, 13), Vector3(23, 0, 15), Vector3(16, 0, 18.5), Vector3(27, 0, 18.5), Vector3(18, 0, 23), Vector3(25, 0, 23), Vector3(21, 0, 24)], "look": {"muster": 1, "zier": "24272e", "schuh": "15171c", "shirt": "e8552d", "pants": "27313c", "hat": "24272e", "extra": "muetze"}, "bosslook": {"kette": true, "brau": 1, "shirt": "7a1f14", "pants": "1f2329", "hat": "17171c", "extra": "bart", "hair": "a8402a"}},
	"neon": {"name": "Lamettas Leute", "boss": "Lady Lametta", "farbe": "ff2f92", "hq": "n", "mast": Vector3i(20, 33, 22), "bossort": Vector3(27.5, 25.02, 20), "waffen": ["mp", "pistole", "mp", "schlaeger"], "bosswaffe": "mp", "leben": 55.0, "bossleben": 300.0, "miete": 140,
		"posten": [Vector3(18, 0, 11), Vector3(23, 0, 11), Vector3(15, 0, 15), Vector3(26, 0, 15), Vector3(15, 0, 25), Vector3(20, 0, 25.5), Vector3(24, 0, 25.5), Vector3(26.5, 0, 24)], "look": {"muster": 2, "zier": "ff2f92", "shirt": "24272e", "pants": "24272e", "extra": "brille", "schuh": "ff2f92"}, "bosslook": {"kette": true, "brau": 1, "shirt": "ff2f92", "pants": "f7f5ee", "extra": "brille", "hair": "f7f5ee", "frisur": 1}},
	"villen": {"name": "Schnösels Sicherheit", "boss": "Doktor Schnösel", "farbe": "7fd857", "hq": "v", "mast": Vector3i(20, 36, 23), "bossort": Vector3(20.5, 31.02, 24), "waffen": ["sturmgewehr", "pistole", "schrotflinte", "mp"], "bosswaffe": "sturmgewehr", "leben": 65.0, "bossleben": 340.0, "miete": 180,
		"posten": [Vector3(18, 0, 13), Vector3(23, 0, 13), Vector3(14, 0, 16), Vector3(27, 0, 16), Vector3(16, 0, 20), Vector3(25, 0, 20), Vector3(20, 0, 22), Vector3(12.5, 0, 25)], "look": {"shirt": "f7f5ee", "pants": "4b4038", "hat": "2c5a2a", "weste": "2c5a2a"}, "bosslook": {"kette": true, "brau": 1, "shirt": "f1ead8", "pants": "c9b48c", "extra": "boss", "hair": "c98f45", "frisur": 0}},
	"bank": {"name": "Vandervaults Garde", "boss": "Viktor Vandervault", "farbe": "12c8ff", "hq": "T", "mast": Vector3i(28, 86, 28), "bossort": Vector3(24.5, 81.02, 22), "waffen": ["sturmgewehr", "sturmgewehr", "mp", "schrotflinte"], "bosswaffe": "raketenwerfer", "leben": 80.0, "bossleben": 520.0, "miete": 400,
		"posten": [Vector3(19, 0, 10.5), Vector3(22, 0, 10.5), Vector3(15, 0, 14), Vector3(26, 0, 14), Vector3(16, 56, 16), Vector3(25, 56, 18), Vector3(18, 56, 21), Vector3(25, 56, 24), Vector3(21, 56, 17)], "look": {"shirt": "1f2329", "pants": "1f2329", "extra": "brille", "weste": "3a414b", "schuh": "15171c"}, "bosslook": {"kette": true, "brau": 1, "shirt": "17171c", "pants": "17171c", "extra": "boss", "hair": "c9ced4", "frisur": 0}}}
var game: Main
var frei: Dictionary = {}          # Viertel -> true: Boss besiegt, Fahne fehlt noch
var tote: Dictionary = {}          # "viertel_nr" -> Tag, an dem der Posten fiel
var _da: Dictionary = {}
var _t := 0.0
var _streife := 20.0
var rache := 420.0                 # Sekunden bis zum nächsten Gegenangriff
var angriff := ""                  # Viertel, das gerade angreift
var angreifer: Array = []

func hq(v: String) -> Vector2i: return Karte.finde(WER[v].hq)
func ort(v: String, p: Vector3) -> Vector3: var k := hq(v); return Vector3(k.x * 32 + p.x, p.y, k.y * 32 + p.z)
func mast(v: String) -> Vector3i: var k := hq(v); var m: Vector3i = WER[v].mast; return Vector3i(k.x * 32 + m.x, m.y, k.y * 32 + m.z)
func mitte(v: String) -> Vector3: return ort(v, Vector3(20.5, 25.02, 20.5))

func neu(v: String, p: Vector3, chef := false) -> Person:
	var g: Dictionary = WER[v]; var m := Person.make(game, p, g.boss if chef else People.NAMES.pick_random(), g.bosslook if chef else g.look); m.job = "gang"; m.gang = v; m.boss = chef; m.gun = g.bosswaffe if chef else g.waffen.pick_random(); m.hp = g.bossleben if chef else g.leben; m.maxhp = m.hp; m.yaw = PI; game.people.add_child(m); return m

func _process(dt: float) -> void:
	if not game.laeuft(): return
	_t -= dt; _streife -= dt
	if _t > 0: return
	_t = .4; var pp := game.player.pos()
	for v: String in WER:
		if game.reich.meins(v): continue
		var c := mitte(v); var hoehe: float = 0.0 if v != "bank" else 1.0
		if Vector2(c.x - pp.x, c.z - pp.z).length() > 62 or not game.world.is_loaded(floori(c.x), floori(c.z)): continue
		var posten: Array = WER[v].posten
		var schwach := game.krieg.schwaeche(v)
		for i in posten.size() + 1:
			if i < schwach: continue
			var id := "%s_%d" % [v, i]
			if tote.has(id) or (_da.has(id) and is_instance_valid(_da[id]) and not _da[id].is_queued_for_deletion()): continue
			var p: Vector3 = WER[v].bossort if i == posten.size() else posten[i] + Vector3(0, 25.02, 0)
			if hoehe > 0 and p.y > 60 and pp.y < 50 and Vector2(c.x - pp.x, c.z - pp.z).length() > 26: continue
			var at := ort(v, p); var k := 0
			while game.world.box_hits(at, Person.HW, Person.H) and k < 8: at += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)); k += 1
			if k < 8: var m := neu(v, at, i == posten.size()); m.set_meta("id", id); _da[id] = m
		_wachsam(v, pp)
	if _streife < 0: _streife = randf_range(35, 60); _patrouille(pp)
	if angriff != "": _angriff_lauf()
	elif game.reich.betriebe.size() and game.story.idx > game.story.schritt("aus_hafen") and game.reich.viertel.size() < 5:
		rache -= .4
		if rache < 0: _angriff_start()

## Bewaffnet aufs Gelände oder zu nah dran: Dann wird geschossen
func _wachsam(v: String, pp: Vector3) -> void:
	if game.krieg.verbuendet(v): return
	var pl := game.player; var laut := pl.bewaffnet()
	for m: Person in game.people.all():
		if m.job != "gang" or m.gang != v or m.tot >= 0 or m.wut > 0 or not m.has_meta("id"): continue
		var d: float = m.body.pos.distance_to(pp)
		if d < (15.0 if laut else 5.0) and absf(m.body.pos.y - pp.y) < 7 and game.world.sees(m.body.pos + Vector3(0, 1.5, 0), pp + Vector3(0, 1.3, 0)):
			m.sagt(["Hey! Privatgelände!", "Den kenn ich, das ist der Neue!", "Ungebetener Besuch!"].pick_random()); alarm(v, m.body.pos, 30)

func alarm(v: String, p: Vector3, r: float) -> void:
	for m: Person in game.people.all(): if m.job == "gang" and m.gang == v and m.body.pos.distance_to(p) < r: m.wut = maxf(m.wut, 30)

func verlust(m: Person) -> void:
	if m.has_meta("id"): tote[m.get_meta("id")] = game.sky.day
	alarm(m.gang, m.body.pos, 30)
	if m.boss:
		frei[m.gang] = true; game.hud.kapitel("%s ist erledigt" % m.who, "Jetzt hiss deine Fahne auf dem Dach"); Sfx.play("fanfare")
		if game.player.inv.count(DB.id("fahne")) == 0: game.give(DB.id("fahne"), 1)
		game.post("Stadtfunk", "%s wurde aus dem eigenen Hauptquartier geworfen. Wer regiert jetzt %s?" % [m.who, Karte.VIERTEL[m.gang]])

func am_mast(p: Vector3i) -> void:
	for v: String in WER:
		var m := mast(v)
		if m.x == p.x and m.z == p.z:
			if game.reich.meins(v): Bus.toast.emit("Deine Fahne weht hier schon", "fahne")
			else: hissen(v)
			return
func hissen(v: String) -> void:
	if not frei.has(v): Bus.toast.emit("Erst muss %s weg" % WER[v].boss, "fahne"); return
	if not game.player.inv.take(DB.id("fahne"), 1): game.give(DB.id("fahne"), 1); game.player.inv.take(DB.id("fahne"), 1)
	frei.erase(v); game.reich.erobern(v)
	for m: Person in game.people.all(): if m.job == "gang" and m.gang == v: m.wut = 0; m.job = "gehen"; m.angst = 12

## Ein paar Leute der örtlichen Gang laufen durchs Viertel, eigene Leute grüßen
func _patrouille(pp: Vector3) -> void:
	var v := Karte.viertel_bei(pp)
	if v == "" or v == "kiez" or game.reich.meins(v) or game.krieg.besitzer(Karte.bei(pp)) == "ich" or pp.distance_to(mitte(v)) < 50 or pp.y > 40: return
	var k := Karte.bei(pp) + Vector2i(randi_range(-1, 1), randi_range(-1, 1)); var at := Vector3(k.x * 32 + 9.5, Karte.Y, k.y * 32 + 9.5)
	if not Karte.stadt(k) or at.distance_to(pp) < 22 or game.people._seen(at): return
	for i in 2: var m := neu(v, at + Vector3(i * .9, 0, i * .5)); m.home = at

func _angriff_start() -> void:
	var offen := WER.keys().filter(func(v: String) -> bool: return not game.reich.meins(v) and not game.krieg.verbuendet(v)); rache = randf_range(480, 720)
	if offen.is_empty() or game.police.stars > 0: return
	var ziel: Vector3i = game.reich.betriebe.keys().pick_random()
	if Vector3(ziel).distance_to(game.player.pos()) > 180: return
	angriff = offen[0]; game.reich.unter_angriff = ziel; Sfx.play("alarm", .6); Bus.toast.emit("%s greifen %s an! Folge dem roten Punkt" % [WER[angriff].name, game.reich.betriebe[ziel].name], "kamera"); angreifer.clear()

func _angriff_lauf() -> void:
	var z := Vector3(game.reich.unter_angriff); var pp := game.player.pos()
	if angreifer.is_empty() and pp.distance_to(z) < 55:
		for i in 5:
			for versuch in 8:
				var a := randf() * TAU; var at := Vector3(z.x + cos(a) * 14, Karte.Y, z.z + sin(a) * 14)
				if game.world.box_hits(at, Person.HW, Person.H) or not game.world.solid(floori(at.x), 24, floori(at.z)): continue
				var m := neu(angriff, at); m.wut = 200; angreifer.append(m); break
	elif angreifer.size() and angreifer.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.tot < 0).is_empty():
		Bus.toast.emit("Angriff abgewehrt! Die Leute feiern dich", "fahne"); game.earn(400, "Schutz gehalten"); game.reich.ruhm(60, "Angriff abgewehrt"); angriff = ""; angreifer.clear(); game.reich.unter_angriff = Vector3i(0, -99, 0)
	elif not angreifer.is_empty() and pp.distance_to(z) > 120: angriff = ""; angreifer.clear(); game.reich.unter_angriff = Vector3i(0, -99, 0); game.reich.betriebe_pause = 240; Bus.toast.emit("Der Laden wurde verwüstet. Vier Minuten keine Einnahmen", "kasse")
