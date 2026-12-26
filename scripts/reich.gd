class_name Reich
extends Node3D
## Geld, Macht, Ruhm: Betriebe mit laufenden Einnahmen, eroberte Viertel, Follower.
const STUFEN: Array[Array] = [[0, "Niemand"], [100, "Straßenname"], [500, "Viertelgröße"], [2000, "Lokalheld"], [8000, "Stadtgespräch"], [25000, "Ikone"], [100000, "Legende"]]
const ARTEN := {
	"kasse": {"art": "Laden", "basis": 50, "namen": ["Schnelle Schnitte", "Kiosk Größenwahn", "Alles Muss Raus"]}, "tresen": {"art": "Bar", "basis": 130, "namen": ["Zur lockeren Schraube", "Letzte Runde", "Durst und Drang"]},
	"dj": {"art": "Club", "basis": 200, "namen": ["Herzrasen", "Kellerbeben", "Bassverbot"]}, "roulette": {"art": "Casino", "basis": 450, "namen": ["Doppel oder Nix", "Goldene Nase", "Alles auf Rot"]},
	"drucker": {"art": "Gelddruckerei", "basis": 320, "namen": ["Druckerei Blütenstaub"]}, "klingel": {"art": "Mietshaus", "basis": 110, "namen": ["Zur dünnen Wand", "Haus Hellhörig", "Residenz Zugluft"]}, "rezeption": {"art": "Hotel", "basis": 190, "namen": ["Hotel Zum Letzten Handtuch", "Grand Hotel Geht So", "Pension Panorama"]},
	"server": {"art": "Kryptokeller", "basis": 220, "namen": ["Rechenzentrum Tiefkühltruhe"]}}
var game: Main
var follower := 0
var viertel: Dictionary = {}
var betriebe: Dictionary = {}       # Vector3i -> {art, name, flaeche, luxus, ertrag, k}
var nachbar := false
var unter_angriff := Vector3i(0, -99, 0)
var betriebe_pause := 0.0
var fahnen: Dictionary = {}
var tags: Array = []                # [Zelle, Seite]
var _t := 0.0
var _rest := 0.0
var _i := 0
var _dr := 0.0
var _dr_t := 0.0
var _tagm: Dictionary = {}
var seit := 0                       # Einnahmen insgesamt

func stufe() -> int:
	var s := 0
	for i in STUFEN.size(): if follower >= STUFEN[i][0]: s = i
	return s
func titel() -> String: return STUFEN[stufe()][1]
func meins(v: String) -> bool: return viertel.has(v)

func ruhm(n: int, warum: String) -> void:
	if n <= 0: return
	var vor := stufe(); follower += n
	if warum != "": game.hud.ruhm(n, warum)
	if stufe() > vor:
		Sfx.play("fanfare", .7); game.hud.kapitel("Neuer Ruf: " + titel(), "%d Follower" % follower); game.post("Stadtfunk", "Wer ist das? Die ganze Stadt redet über den Neuen: %s." % titel()); Bus.unlocked.emit("ruhm")

func ertrag() -> int:
	var n := 0
	for k: Vector3i in betriebe: n += int(betriebe[k].ertrag)
	return n if betriebe_pause <= 0 else 0
func miete() -> int:
	var n := game.krieg.ertrag()
	for v: String in viertel: n += 60 if v == "kiez" else int(Gangs.WER[v].miete)
	return n

func _ready() -> void:
	for v: String in Gangs.WER: _fahne(v)
func _process(dt: float) -> void:
	if not game.laeuft(): return
	betriebe_pause -= dt; _dr_t -= dt
	if _dr > 0 and _dr_t < 0:
		if _dr > 1.1: ruhm(int(_dr * 7), "Drift: %.1f Sekunden" % _dr); Bus.quest_event.emit("drift", 1); _dr = 0
	elif _dr_t < -1: _dr = 0
	_t += dt
	if _t < 5: return
	_t = 0; var n := (ertrag() + miete()) / 12.0 + _rest; var g := int(n); _rest = n - g
	if g > 0: game.money += g; seit += g; game.hud.zufluss(g)
	if betriebe.size():
		_i = (_i + 1) % betriebe.size(); var k: Vector3i = betriebe.keys()[_i]
		if game.world.is_loaded(k.x, k.z):
			if DB.blocks[game.world.gv(k)] == null or DB.blocks[game.world.gv(k)].key != betriebe[k].k: Bus.toast.emit("%s ist geschlossen" % betriebe[k].name, betriebe[k].k); betriebe.erase(k)
			else: _werte(k)

func drift(staerke: float, dt: float) -> void: _dr += dt * clampf(staerke * .16, .4, 1.6); _dr_t = .45
func sprung(luft: float, hoch: float) -> void: ruhm(int(luft * luft * 14 + hoch * 3), "Sprung: %.1f Sekunden in der Luft" % luft); Bus.quest_event.emit("sprung", 1)

# ---------- Betriebe ----------
## Raum erfassen: alles Begehbare unter einem Dach, dazu der Wert von Böden, Wänden und Möbeln
func raum(z: Vector3i) -> Dictionary:
	var w := game.world; var offen: Array[Vector3i] = []; var da := {}; var f := 0; var wert := 0.0; var andere := Vector3i(0, -99, 0)
	for d: Vector3i in DB.DIRS: if d.y == 0 and w.gv(z + d) == 0: offen.append(z + d); da[z + d] = true
	while offen.size() and f < 420:
		var c: Vector3i = offen.pop_back(); var dach := false; var tief := 0
		while tief < 3 and w.gv(c + Vector3i.DOWN) == 0: c += Vector3i.DOWN; tief += 1
		if tief > 0: if da.has(c): continue
		da[c] = true
		for y in range(1, 11): if DB.solid[w.gv(c + Vector3i(0, y, 0))] == 1: dach = true; break
		if not dach or w.gv(c + Vector3i.DOWN) == 0: continue
		f += 1; wert += minf(40, DB.blocks[w.gv(c + Vector3i.DOWN)].price)
		for d: Vector3i in DB.DIRS:
			if d.y != 0: continue
			var n := c + d; var id := w.gv(n)
			if da.has(n): continue
			da[n] = true
			if id == 0 or DB.solid[id] == 0: offen.append(n)
			else:
				wert += minf(60, DB.blocks[id].price)
				if n != z and betriebe.has(n): andere = n
	return {"f": f, "wert": wert, "andere": andere}

func _werte(k: Vector3i) -> void:
	var b: Dictionary = betriebe[k]; var r := raum(k); b.flaeche = r.f; b.luxus = int(r.wert); b.ertrag = int(float(ARTEN[b.k].basis) * clampf(.35 + r.f / 70.0, .35, 3.0) * (1.0 + clampf(r.wert / 2500.0, 0, 1.5)) * (1.0 + stufe() * .12) * game.stadt.faktor(b.k, Karte.viertel_bei(Vector3(k)))) if r.f > 0 else 0

func gesetzt(at: Vector3i, id: int) -> void:
	var k := str(DB.blocks[id].key)
	if not ARTEN.has(k): return
	var r := raum(at)
	if r.f < 6: Bus.toast.emit("Braucht einen Raum mit Dach, mindestens sechs Felder groß", k); betriebe[at] = _neu(k, at); _werte(at); return
	if r.andere.y > -50 and ARTEN[betriebe[r.andere].k].basis >= ARTEN[k].basis: Bus.toast.emit("Gehört jetzt zu %s und macht den Laden schicker" % betriebe[r.andere].name, k); return
	betriebe[at] = _neu(k, at); _werte(at); eroeffnet(at)
func _neu(k: String, _at: Vector3i) -> Dictionary: return {"k": k, "art": ARTEN[k].art, "name": ARTEN[k].namen[betriebe.values().filter(func(b: Dictionary) -> bool: return b.k == k).size() % ARTEN[k].namen.size()], "flaeche": 0, "luxus": 0, "ertrag": 0}
func eroeffnet(at: Vector3i) -> void:
	var b: Dictionary = betriebe[at]; Sfx.play("fanfare", .6); game.fx.confetti(Vector3(at) + Vector3(.5, 1, .5)); Bus.toast.emit("%s „%s“ eröffnet: %d $ pro Minute" % [b.art, b.name, b.ertrag], b.k); Bus.quest_event.emit("betrieb_" + str(b.k), 1); Bus.quest_event.emit("betrieb", 1); ruhm({"kasse": 40, "tresen": 90, "dj": 300, "klingel": 120, "rezeption": 500, "roulette": 900}.get(b.k, 50), "")
	game.post(People.NAMES.pick_random(), "Schon gesehen? „%s“ hat aufgemacht!" % b.name)

func schild(p: Vector3i) -> void:
	if nachbar or Karte.ch(Vector2i(p.x >> 5, p.z >> 5)) != "x": Bus.toast.emit("Hier steht nichts Wichtiges", "schild"); return
	if not game.zahle(3500, "Nachbargrundstück"): return
	nachbar = true; Sfx.play("fanfare"); game.hud.kapitel("Grundstück gekauft", "Doppelt so viel Platz für dein Reich"); var k := Karte.finde("x")
	for y in 2: for z in range(12, 31): game.world.set_block(Vector3i(k.x * 32 + 31, 25 + y, k.y * 32 + z), 0, false)
	game.world.set_block(p, 0, false); Bus.quest_event.emit("nachbar", 1)

# ---------- Viertel ----------
func _fahne(v: String) -> void:
	var m: Vector3i = game.gangs.mast(v); var c := UI.YELLOW if meins(v) else Color(Gangs.WER[v].farbe); var h := 5.4 if v != "bank" else 2.4
	if fahnen.has(v): fahnen[v].queue_free()
	var t := c.to_html(false); var n := Toon.node([["b", Vector3(.95, 0, 0), Vector3(1.7, 1.1, .05), t, Vector3.ZERO, false], ["b", Vector3(.95, -.1, 0), Vector3(.7, .26, .07), "17212c"], ["b", Vector3(.65, .14, 0), Vector3(.12, .26, .07), "17212c"], ["b", Vector3(.95, .14, 0), Vector3(.12, .3, .07), "17212c"], ["b", Vector3(1.25, .14, 0), Vector3(.12, .26, .07), "17212c"]], Toon.mat(), self, Vector3(m) + Vector3(.5, h, .5)); n.visibility_range_end = 260; n.scale = Vector3.ONE * 1.3; fahnen[v] = n
func erobern(v: String) -> void:
	for k: Vector2i in game.krieg.grund.keys(): if Karte.viertel(k) == v: game.krieg.grund.erase(k)
	for k: Vector2i in game.krieg.tuerme: if game.krieg.tuerme[k].v == v: game.krieg.tuerme[k].leer = true
	viertel[v] = true; Sfx.play("fanfare")
	if v != "kiez":
		_fahne(v); game.fx.confetti(Vector3(game.gangs.mast(v)) + Vector3(0, 3, 0)); ruhm(400 if v != "bank" else 5000, "")
	game.hud.kapitel("%s gehört dir" % Karte.VIERTEL[v], "Schutzgeld: %d $ pro Minute" % (60 if v == "kiez" else Gangs.WER[v].miete)); game.post("Stadtfunk", "Neue Fahne über %s. Die Mieten steigen trotzdem." % Karte.VIERTEL[v]); Bus.quest_event.emit("viertel_" + v, 1)

# ---------- Dein Zeichen ----------
func spruehen(z: Vector3i, n: Vector3i) -> void:
	Sfx.play("spray"); var k := Vector2i(z.x >> 5, z.z >> 5); var neu := not tags.any(func(t: Array) -> bool: return Vector2i(t[0].x >> 5, t[0].z >> 5) == k)
	tags.append([z, n]); _tag(z, n)
	if tags.size() > 60: tags.pop_front()
	Bus.quest_event.emit("tag", 1); game.krieg.gesprueht(k); ruhm(30 if neu else 6, "Dein Zeichen in %s" % Karte.VIERTEL.get(Karte.viertel(k), "der Stadt")); if neu: game.police.crime("Schmiererei", 1, 10)
func _tag(z: Vector3i, n: Vector3i) -> void:
	if _tagm.is_empty(): var m := StandardMaterial3D.new(); m.albedo_color = Color("ff2f92"); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; var t := TextMesh.new(); t.font = UI.bold; t.text = "LH"; t.font_size = 60; t.pixel_size = .02; t.depth = .01; _tagm = {"m": m, "t": t}
	var q := MeshInstance3D.new(); q.mesh = _tagm.t; q.material_override = _tagm.m; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.visibility_range_end = 70; q.position = Vector3(z) + Vector3.ONE * .5 + Vector3(n) * .515; add_child(q); q.look_at(q.position - Vector3(n)); q.rotate_object_local(Vector3.FORWARD, randf_range(-.2, .2)); q.set_meta("tag", z)

func save() -> Dictionary: return {"f": follower, "v": viertel, "b": betriebe, "n": nachbar, "t": tags, "s": seit}
func laden(d: Dictionary) -> void:
	follower = d.f; viertel = d.v; betriebe = d.b; nachbar = d.n; tags = d.t; seit = d.get("s", 0)
	for t: Array in tags: _tag(t[0], t[1])
	for v: String in Gangs.WER: if meins(v): _fahne(v)
