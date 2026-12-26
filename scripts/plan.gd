class_name Plan
extends Node3D
## Baupläne: Umriss anpeilen, setzen, und das Haus baut sich Stein für Stein selbst.
const LISTE := {
	"imbiss": {"name": "Imbiss", "preis": 600, "ruhm": 0, "g": Vector3i(7, 5, 6), "text": "Dein erster Laden", "k": "kasse"},
	"rampe": {"name": "Sprungrampe", "preis": 150, "ruhm": 0, "g": Vector3i(5, 1, 1), "text": "Mit Vollgas drüber", "k": "rampe"},
	"bar": {"name": "Bar", "preis": 2200, "ruhm": 100, "g": Vector3i(11, 6, 9), "text": "Neonlicht, starke Drinks", "k": "tresen"},
	"druckerei": {"name": "Gelddruckerei", "preis": 7500, "ruhm": 500, "g": Vector3i(8, 5, 8), "text": "Fensterlos, verdächtig", "k": "drucker"},
	"miet": {"name": "Mietshaus", "preis": 3600, "ruhm": 150, "g": Vector3i(12, 11, 9), "text": "Zwei Etagen Mieter, zahlen jeden Monat", "k": "klingel"},
	"park": {"name": "Park", "preis": 1400, "ruhm": 100, "g": Vector3i(14, 7, 14), "text": "Brunnen, Bäume, Bänke. Macht die Gegend schick", "k": "blume"},
	"mauer": {"name": "Schutzmauer", "preis": 500, "ruhm": 60, "g": Vector3i(9, 4, 1), "text": "Neun Meter Panzerbeton mit Stacheln", "k": "bunker"},
	"turm": {"name": "Wachturm", "preis": 2400, "ruhm": 200, "g": Vector3i(5, 11, 5), "text": "Zwei Geschütze halten die Straße", "k": "geschuetz"},
	"villa": {"name": "Villa", "preis": 14000, "ruhm": 2000, "g": Vector3i(16, 10, 14), "text": "Pool, Dachterrasse, Neid der Nachbarn", "k": "marmor"},
	"hotel": {"name": "Hotel", "preis": 16000, "ruhm": 1500, "g": Vector3i(14, 21, 12), "text": "Vier Etagen, Leuchtschrift, Seifenproben", "k": "rezeption"},
	"etage": {"name": "Turmetage", "preis": 2600, "ruhm": 500, "g": Vector3i(14, 5, 14), "text": "Stapelbar bis in die Wolken", "k": "fassade_dunkel"},
	"club": {"name": "Club", "preis": 9500, "ruhm": 1000, "g": Vector3i(15, 8, 13), "text": "DJ-Pult und Tanzfläche", "k": "dj"},
	"casino": {"name": "Casino", "preis": 32000, "ruhm": 5000, "g": Vector3i(17, 9, 13), "text": "Das Haus gewinnt immer", "k": "roulette"},
	"krone": {"name": "Turmspitze", "preis": 18000, "ruhm": 5000, "g": Vector3i(14, 9, 14), "text": "Kommt ganz oben drauf", "k": "gold"}}
var game: Main
var wahl := ""
var dreh := 0
var ort := Vector3i.ZERO
var ok := false
var warum := ""
var tuerme: Array = []             # {pos, etagen, fertig}
var bau: Array = []                # [[Zelle, id], ...] in Arbeit
var _fertig: Dictionary = {}
var _netz := MeshInstance3D.new()
var _tor := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _ton := 0.0
var _extra := 0

func _ready() -> void:
	_mat.shader = load("res://shaders/plan.gdshader")
	for n: MeshInstance3D in [_netz, _tor]: n.mesh = BoxMesh.new(); n.material_override = _mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visible = false; add_child(n)
func aktiv() -> bool: return wahl != ""
func waehle(k: String) -> void: wahl = k; _extra = 0; Bus.toast.emit(UI.t("F: bauen, R: drehen, X: abbrechen"), "werkbank")
func abbrechen() -> void: wahl = ""; _netz.visible = false; _tor.visible = false
func drehe() -> void: _extra = (_extra + 1) % 4; Sfx.play("klick")
func eintrag(k: String) -> Dictionary: return LISTE[k] if LISTE.has(k) else {"name": game.stadt.eigen[int(k)].name, "preis": game.stadt.eigen[int(k)].preis, "ruhm": 0, "g": game.stadt.eigen[int(k)].g, "text": "", "k": "-"}
func preis(k: String) -> int: return int(eintrag(k).preis * (.8 if game.crew.hat("bau") else 1.0))
func gr() -> Vector3i: var g: Vector3i = eintrag(wahl).g; return g if dreh % 2 == 0 else Vector3i(g.z, g.y, g.x)

func _process(dt: float) -> void:
	_baue(dt)
	if wahl == "" or not game.playing(): _netz.visible = false; _tor.visible = false; return
	var pl := game.player; dreh = posmod(roundi((pl.yaw) / (PI / 2)) + _extra, 4); var g := gr()
	# Weit vor sich anpeilen, damit große Häuser ganz ins Bild passen
	var weit := 13.0 if wahl != "rampe" else 9.0; var h := game.world.ray(pl.eye(), pl.look(), 60); var p: Vector3; var flach := pl.pos()
	if h.size():
		p = Vector3(h.pos) + Vector3(.5, 0, .5)
		if h.normal.y == 0: p += Vector3(h.normal)
	else: p = pl.eye() + pl.look() * 22; p.y = pl.pos().y - 1
	# Nicht weiter weg als nötig: zu weite Ziele heranholen
	var ab := Vector2(p.x - flach.x, p.z - flach.z)
	if ab.length() > weit and not (h.size() and h.pos.y > pl.pos().y + 2): ab = ab.normalized() * weit; p = Vector3(flach.x + ab.x, pl.pos().y - 1, flach.z + ab.y)
	var vor := Vector3(-sin(pl.yaw), 0, -cos(pl.yaw)); var y := floori(p.y)
	if h.size() and h.normal.y == 0:
		while y > 2 and not game.world.solid(floori(p.x), y, floori(p.z)): y -= 1
	var mi := p + vor * (g.z if absf(vor.z) > absf(vor.x) else g.x) * .5
	ort = Vector3i(floori(mi.x - g.x * .5 + .5), y, floori(mi.z - g.z * .5 + .5)); ok = true; warum = ""
	if wahl == "rampe": ort.y += 1
	elif not wahl in ["etage", "krone"] or not tuerme.size(): _rueck(g)
	# Etagen rasten auf dem letzten Turm ein
	if wahl in ["etage", "krone"]:
		for t: Dictionary in tuerme:
			var q := Vector3(t.pos) + Vector3(7, t.etagen * 4, 7)
			if Vector2(q.x - p.x, q.z - p.z).length() < 15 or Vector2(q.x - pl.pos().x, q.z - pl.pos().z).length() < 14: ort = t.pos + Vector3i(0, t.etagen * 4, 0); if t.get("fertig", false): ok = false; warum = "Dieser Turm hat schon seine Spitze"
		if wahl == "krone" and not tuerme.any(func(t: Dictionary) -> bool: return t.pos.x == ort.x and t.pos.z == ort.z and t.etagen >= 5): ok = false; warum = "Die Spitze gehört auf einen Turm mit mindestens fünf Etagen"
	g = gr()
	for z: Vector3i in game.reich.betriebe: if AABB(Vector3(ort), Vector3(g)).has_point(Vector3(z) + Vector3.ONE * .5): ok = false; warum = "Da steht schon „%s“" % game.reich.betriebe[z].name
	if ort.y + g.y > 95: ok = false; warum = "Höher geht es nicht"
	if ok and wahl != "rampe" and _strasse(g): ok = false; warum = "Nicht auf der Straße. Dein Grundstück liegt am grünen Haus auf der Karte"
	if ok and not game.reich.nachbar and Karte.ch(Vector2i((ort.x + g.x / 2) >> 5, (ort.z + g.z / 2) >> 5)) == "x": ok = false; warum = "Das Nachbargrundstück gehört dir noch nicht. Am Schild kannst du es kaufen"
	if game.reich.follower < eintrag(wahl).ruhm: ok = false; warum = "Dafür kennt dich noch keiner"
	if AABB(Vector3(ort), Vector3(g)).grow(.3).has_point(pl.pos() + Vector3(0, .5, 0)) and wahl != "etage" and wahl != "krone": ok = false; warum = "Du stehst im Weg. Geh ein Stück zurück"
	(_netz.mesh as BoxMesh).size = Vector3(g) + Vector3.ONE * .06; _netz.position = Vector3(ort) + Vector3(g) * .5; _netz.visible = true
	var d := _dv(Vector3i(eintrag(wahl).g.x / 2, 1, -1)); (_tor.mesh as BoxMesh).size = Vector3(1.4, 2.2, 1.4); _tor.position = Vector3(d) + Vector3(.5, .6, .5); _tor.visible = wahl not in ["rampe", "etage", "krone"]
	_mat.set_shader_parameter("rot", 0.0 if ok and game.money >= preis(wahl) else 1.0)

## Rutscht von selbst auf den nächsten freien Platz neben der Straße
const PLATZ := {"imbiss": Vector3i(12, 24, 13), "bar": Vector3i(12, 24, 21)}
var _rk := []
var _rv := Vector3i.ZERO
func _rueck(g: Vector3i) -> void:
	# Auf dem eigenen Grundstück gibt es feste Plätze, damit Imbiss und Bar nebeneinander passen
	var mi := Vector2i((ort.x + g.x / 2) >> 5, (ort.z + g.z / 2) >> 5)
	if mi == Vector2i.ZERO and PLATZ.has(wahl) and _extra == 0:
		var alt := ort; var ad := dreh; ort = PLATZ[wahl]; dreh = 2
		if _leer(eintrag(wahl).g): return
		ort = alt; dreh = ad
	var k := [ort, dreh, wahl]
	if k == _rk: ort += _rv; return
	_rk = k; _rv = Vector3i.ZERO; var a := ort; var notfall := Vector3i.MAX
	for r in range(0, 9): for x in range(-r, r + 1): for z in range(-r, r + 1):
		if maxi(absi(x), absi(z)) != r: continue
		ort = a + Vector3i(x, 0, z)
		if _strasse(g): continue
		if notfall == Vector3i.MAX: notfall = Vector3i(x, 0, z)
		if _leer(g): _rv = Vector3i(x, 0, z); return
	_rv = notfall if notfall != Vector3i.MAX else Vector3i.ZERO; ort = a + _rv
func _leer(g: Vector3i) -> bool:
	for y in range(1, mini(4, g.y)): for x in range(0, g.x): for z in range(0, g.z): if DB.solid[game.world.gb(ort.x + x, ort.y + y, ort.z + z)] == 1: return false
	return not AABB(Vector3(ort), Vector3(g)).grow(.3).has_point(game.player.pos() + Vector3(0, .5, 0))

## Liegt ein Teil auf der Fahrbahn?
func _strasse(g: Vector3i) -> bool:
	if ort.y > Karte.G + 2: return false
	for x in range(ort.x, ort.x + g.x): for z in range(ort.z, ort.z + g.z): if ((x & 31) < 10 or (z & 31) < 10) and Karte.stadt(Vector2i(x >> 5, z >> 5)): return true
	return false

## Lokale Zelle in die Welt drehen. Eingang liegt bei z = 0
func _dv(v: Vector3i) -> Vector3i:
	var g: Vector3i = eintrag(wahl).g; var q: Vector3i
	match dreh:
		0: q = Vector3i(g.x - 1 - v.x, v.y, g.z - 1 - v.z)
		1: q = Vector3i(g.z - 1 - v.z, v.y, v.x)
		2: q = v
		_: q = Vector3i(v.z, v.y, g.x - 1 - v.x)
	return ort + q

func setzen() -> void:
	if not ok: Bus.toast.emit(warum, "werkbank"); return
	if bau.size(): Bus.toast.emit("Der letzte Bau läuft noch", "werkbank"); return
	var e: Dictionary = eintrag(wahl)
	if not game.zahle(preis(wahl), e.name): return
	var t := vorlage(wahl); var g: Vector3i = e.g; var kern := Vector3i(0, -99, 0)
	for y in g.y: for x in g.x: for z in g.z:
		var v := Vector3i(x, y, z); var k: String = t.get(v, ""); var w := _dv(v)
		if k == "*" or wahl in ["etage", "krone"] and y == 0 and k == "": continue
		if k == e.k and kern.y < 0 and Reich.ARTEN.has(k): kern = w
		bau.append([w, DB.id(k) if k != "" else 0])
	_fertig = {"k": wahl, "kern": kern, "mitte": Vector3(ort) + Vector3(gr()) * .5}
	if wahl == "etage":
		var da := tuerme.filter(func(q: Dictionary) -> bool: return q.pos.x == ort.x and q.pos.z == ort.z)
		if da.size(): da[0].etagen += 1
		else: tuerme.append({"pos": ort, "etagen": 1})
	elif wahl == "krone": for q: Dictionary in tuerme: if q.pos.x == ort.x and q.pos.z == ort.z: q["fertig"] = true
	var oben := game.player.pos(); abbrechen(); Sfx.play("kiste"); game.reich.ruhm(5, "")
	# Wer auf der Baustelle steht, fährt mit nach oben
	if AABB(_fertig.mitte - Vector3(8, 6, 8), Vector3(16, 14, 16)).has_point(oben) and _fertig.k in ["etage", "krone"]: _fertig["mit"] = true

func _baue(dt: float) -> void:
	if bau.is_empty() or game.paused or not game.active: return
	var t0 := Time.get_ticks_usec(); var n := 0; _ton -= dt; var pl := game.player
	while bau.size() and Time.get_ticks_usec() - t0 < (3500 if not game.touch.on else 2200) and n < 26:
		var e: Array = bau.pop_front(); var c: Vector3i = e[0]; var alt := game.world.gv(c)
		if alt == e[1] or alt in [75, 2]: continue
		game.world.set_block(c, e[1], true); n += 1
		if e[1] and DB.solid[e[1]] == 1 and pl.riding == null and pl._overlaps(c): pl.body.pos.y = c.y + 1.02; pl.body.vel.y = 0
		if _ton < 0 and e[1]: _ton = .07; Sfx.at("setz_" + str(DB.blocks[e[1]].snd), Vector3(c), .55); game.fx.chips(Vector3(c) + Vector3.ONE * .5, e[1], 3)
	if bau.is_empty():
		var f := _fertig; Bus.quest_event.emit("plan_" + str(f.k), 1)
		if f.k in ["miet", "hotel", "park", "villa"]: Bus.quest_event.emit("neubau", 1)
		Sfx.play("fertig")
		if f.kern.y > 0: var kk := str(LISTE[f.k].k); game.reich.betriebe[f.kern] = game.reich._neu(kk, f.kern); game.reich._werte(f.kern); game.reich.eroeffnet(f.kern)
		elif f.k in ["park", "villa", "turm"]: game.stadt.gebaut(f.k, Vector3i(f.mitte)); game.reich.ruhm({"park": 80, "villa": 600, "turm": 60}[f.k], LISTE[f.k].name)
		elif f.k == "etage": game.reich.ruhm(60, "Dein Turm wächst"); Bus.quest_event.emit("etage", 1)
		elif f.k == "krone": game.reich.ruhm(8000, ""); for i in 5: game.fx.confetti(f.mitte + Vector3(randf_range(-6, 6), 4, randf_range(-6, 6)))

# ---------- Vorlagen ----------
var _v: Dictionary
func _f(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, k: String) -> void: for x in range(x0, x1 + 1): for y in range(y0, y1 + 1): for z in range(z0, z1 + 1): _v[Vector3i(x, y, z)] = k
func _w(x1: int, z1: int, y0: int, y1: int, k: String) -> void: _f(0, y0, 0, x1, y1, 0, k); _f(0, y0, z1, x1, y1, z1, k); _f(0, y0, 0, 0, y1, z1, k); _f(x1, y0, 0, x1, y1, z1, k)
func vorlage(k: String) -> Dictionary:
	_v = {}
	if not LISTE.has(k):
		for q: Vector3i in game.stadt.eigen[int(k)].t: _v[q] = DB.blocks[game.stadt.eigen[int(k)].t[q]].key
		return _v
	var g: Vector3i = eintrag(k).g; var x := g.x - 1; var y := g.y - 1; var z := g.z - 1
	match k:
		"rampe": _f(0, 0, 0, x, 0, 0, "rampe")
		"imbiss":
			_f(0, 0, 0, x, 0, z, "marmor"); _w(x, z, 1, 3, "putz_gelb"); _f(1, 1, 0, 5, 3, 0, "glas"); _f(3, 1, 0, 3, 2, 0, ""); _f(0, 2, 2, 0, 3, 3, "glas"); _f(x, 2, 2, x, 3, 3, "glas"); _f(0, 4, 0, x, 4, z, "cont_rot"); _f(1, 4, 0, 5, 4, 0, "neon_gelb"); _v[Vector3i(3, 4, 3)] = "lampe"
			_f(1, 1, 3, 1, 1, 3, "tresen"); _f(3, 1, 3, 5, 1, 3, "tresen"); _v[Vector3i(4, 1, 3)] = "kasse"
		"bar":
			_f(0, 0, 0, x, 0, z, "parkett"); _w(x, z, 1, 4, "klinker"); _f(1, 2, 0, 3, 3, 0, "glas"); _f(7, 2, 0, 9, 3, 0, "glas"); _f(5, 1, 0, 5, 3, 0, ""); _f(0, 5, 0, x, 5, z, "holz"); _w(x, z, 5, 5, "neon_pink"); _v[Vector3i(3, 5, 4)] = "lampe"; _v[Vector3i(7, 5, 4)] = "lampe"
			_f(2, 1, 5, 8, 1, 5, "marmor_schwarz"); _v[Vector3i(5, 1, 5)] = "tresen"; _f(1, 1, 7, 9, 2, 7, "holz"); _v[Vector3i(1, 1, 5)] = ""; _f(1, 1, 1, 1, 1, 3, "polster"); _f(9, 1, 1, 9, 1, 3, "polster"); _v[Vector3i(5, 3, 7)] = "neon_cyan"
		"druckerei":
			_f(0, 0, 0, x, 0, z, "beton_dunkel"); _w(x, z, 1, 3, "beton_dunkel"); _f(4, 1, 0, 4, 2, 0, ""); _f(0, 4, 0, x, 4, z, "wellblech"); _v[Vector3i(3, 4, 3)] = "lampe"; _v[Vector3i(2, 1, 5)] = "drucker"; _v[Vector3i(5, 1, 5)] = "stahl"; _f(1, 1, 6, 6, 1, 6, "holz")
		"club":
			_f(0, 0, 0, x, 0, z, "marmor_schwarz"); _w(x, z, 1, 6, "beton_dunkel"); _f(6, 1, 0, 8, 3, 0, ""); _f(0, 7, 0, x, 7, z, "beton_dunkel"); _w(x, z, 6, 6, "neon_pink"); _w(x, z, 1, 1, "neon_cyan"); _f(6, 1, 0, 8, 3, 0, ""); _f(5, 4, 0, 9, 4, 0, "neon_gelb"); _f(4, 0, 3, 10, 0, 8, "tanzflaeche")
			_f(5, 1, 10, 9, 1, 11, "dielen"); _v[Vector3i(7, 2, 10)] = "dj"; _f(1, 1, 3, 1, 1, 9, "marmor_schwarz"); _f(13, 1, 3, 13, 1, 9, "polster"); for q: Array in [[3, 4], [11, 4], [3, 8], [11, 8]]: _v[Vector3i(q[0], 7, q[1])] = "neon_pink"
		"casino":
			_f(0, 0, 0, x, 0, z, "marmor"); _f(1, 0, 1, x - 1, 0, z - 1, "teppich"); _w(x, z, 1, 7, "marmor"); _f(7, 1, 0, 9, 4, 0, ""); _f(2, 2, 0, 4, 4, 0, "glas"); _f(12, 2, 0, 14, 4, 0, "glas"); _f(0, 8, 0, x, 8, z, "marmor"); _w(x, z, 7, 7, "neon_gelb"); _f(6, 5, 0, 10, 6, 0, "gold")
			for q: Array in [[4, 4], [8, 6], [12, 4], [4, 9], [12, 9]]: _v[Vector3i(q[0], 1, q[1])] = "roulette"; _v[Vector3i(q[0], 8, q[1])] = "lampe"
			_f(6, 1, 10, 10, 1, 10, "marmor_schwarz"); _f(1, 1, 11, 3, 1, 11, "polster"); _f(13, 1, 11, 15, 1, 11, "polster")
		"etage":
			_f(0, 0, 0, x, 0, z, "beton"); _f(1, 0, 1, x - 1, 0, z - 1, "parkett"); _w(x, z, 1, 3, "fassade_dunkel"); _f(6, 1, 0, 7, 3, 0, "glas"); _f(0, 1, 6, 0, 3, 7, "glas"); _f(x, 1, 6, x, 3, 7, "glas"); _f(0, 4, 0, x, 4, z, "beton"); _f(1, 4, 1, x - 1, 4, z - 1, "dachkies"); _v[Vector3i(4, 4, 5)] = "lampe"; _v[Vector3i(9, 4, 5)] = "lampe"; _v[Vector3i(6, 1, 11)] = "aufzug"; _f(6, 2, 11, 6, 3, 11, "beton_dunkel"); _f(1, 1, 12, 4, 1, 12, "polster")
			if ort.y <= Karte.G + 1: _f(6, 1, 0, 7, 3, 0, "")
			else: for q: Array in [[4, 5], [9, 5]]: _v[Vector3i(q[0], 0, q[1])] = "lampe"
		"miet":
			_f(0, 0, 0, x, 0, z, "parkett"); _w(x, z, 1, 8, "klinker"); _f(5, 1, 0, 6, 3, 0, ""); _f(0, 5, 0, x, 5, z, "holz"); _f(9, 5, 5, 9, 5, 5, ""); _f(10, 1, 5, 10, 8, 5, "geruest"); _f(0, 9, 0, x, 9, z, "dachziegel"); _f(2, 10, 2, x - 2, 10, z - 2, "dachziegel"); _v[Vector3i(3, 1, 1)] = "klingel"
			for a: int in [1, 3, 8, 10]: _f(a, 2, 0, a, 3, 0, "glas"); _f(a, 6, 0, a, 7, 0, "glas"); _f(a, 6, z, a, 7, z, "glas")
			for q: Array in [[3, 5, 4], [8, 5, 3], [3, 9, 4], [8, 9, 3]]: _v[Vector3i(q[0], q[1], q[2])] = "lampe"
			_v[Vector3i(1, 6, 7)] = "bett"; _v[Vector3i(5, 6, 7)] = "bett"; _f(1, 1, 7, 4, 1, 7, "polster");
		"park":
			_f(0, 0, 0, x, 0, z, "gras"); _f(6, 0, 0, 7, 0, z, "gehweg"); _f(0, 0, 6, x, 0, 7, "gehweg"); _f(5, 0, 5, 8, 0, 8, "marmor"); _f(5, 1, 5, 8, 1, 8, "marmor"); _f(6, 1, 6, 7, 1, 7, "wasser"); _f(6, 1, 6, 6, 3, 6, "marmor")
			for q: Array in [[2, 2], [x - 2, 2], [2, z - 2], [x - 2, z - 2]]: _f(q[0], 1, q[1], q[0], 4, q[1], "stamm"); _f(q[0] - 1, 4, q[1] - 1, q[0] + 1, 5, q[1] + 1, "laub"); _v[Vector3i(q[0], 4, q[1])] = "stamm"; _v[Vector3i(q[0], 6, q[1])] = "laub"
			for i in [1, 3, 4, 9, 10, 12]: _v[Vector3i(i, 1, 4)] = "blume"; _v[Vector3i(i, 1, 9)] = "farn"
			_f(4, 1, 0, 5, 1, 0, "hecke"); _f(8, 1, 0, 9, 1, 0, "hecke"); _f(4, 1, 6, 4, 1, 7, "holz"); _f(9, 1, 6, 9, 1, 7, "holz"); for i in [4, 9]: _f(i, 1, 11, i, 3, 11, "mast"); _v[Vector3i(i, 4, 11)] = "laterne"
		"mauer": _f(0, 0, 0, x, 2, 0, "bunker"); _f(0, 3, 0, x, 3, 0, "stachel")
		"turm":
			_f(0, 0, 0, x, 0, z, "beton"); _f(1, 1, 1, 3, 6, 3, "beton_dunkel"); _f(2, 1, 2, 2, 6, 2, ""); _f(2, 1, 1, 2, 2, 1, ""); _f(2, 1, 3, 2, 7, 3, "geruest"); _f(0, 7, 0, x, 7, z, "stahl"); _f(2, 7, 2, 2, 7, 2, ""); _f(2, 7, 3, 2, 7, 3, "geruest"); _w(x, z, 8, 8, "sandsack"); _v[Vector3i(0, 9, 0)] = "geschuetz"; _v[Vector3i(x, 9, z)] = "geschuetz"; _v[Vector3i(x, 9, 0)] = "neon_gelb"; _v[Vector3i(0, 9, z)] = "neon_gelb"
		"villa":
			_f(0, 0, 0, x, 0, z, "marmor"); _f(0, 1, 4, 10, 8, z, ""); _f(0, 0, 4, 10, 0, z, "parkett")
			for y2 in [1, 5]: for q: Array in [[0, 4, 10, 4], [0, z, 10, z], [0, 4, 0, z], [10, 4, 10, z]]: _f(q[0], y2, q[1], q[2], y2 + 2, q[3], "putz_weiss")
			_f(0, 4, 4, 10, 4, z, "beton"); _f(0, 8, 4, 10, 8, z, "beton"); _f(1, 1, 4, 4, 3, 4, "glas"); _f(7, 1, 4, 9, 3, 4, "glas"); _f(5, 1, 4, 6, 3, 4, ""); _f(1, 5, 4, 9, 7, 4, "glas"); _f(10, 1, 6, 10, 3, 11, "glas"); _f(9, 1, 12, 9, 8, 12, "geruest"); _f(8, 4, 12, 8, 4, 12, ""); _f(8, 8, 12, 8, 8, 12, "")
			_f(11, 0, 5, x, 0, 12, "poolfliese"); _f(12, 0, 6, x - 1, 0, 11, "wasser"); _f(0, 1, 0, 0, 1, 3, "hecke"); _f(x, 1, 0, x, 1, 3, "hecke"); _f(2, 1, 10, 5, 1, 10, "polster"); _v[Vector3i(2, 5, 11)] = "bett"; _f(1, 1, 12, 4, 2, 12, "holz"); _v[Vector3i(7, 1, 9)] = "vitrine"
			for q: Array in [[3, 4, 8], [7, 4, 8], [3, 8, 8], [7, 8, 8]]: _v[Vector3i(q[0], q[1], q[2])] = "lampe"
			for a: int in [1, 13]: _f(a, 1, 1, a, 5, 1, "palme"); for q: Array in [[1, 0], [-1, 0], [0, 1], [0, -1]]: var h := Vector3i(clampi(a + q[0], 0, x), 5, 1 + q[1]); _v[h] = "palmblatt"
			_f(0, 9, 4, 10, 9, 4, "neon_gelb")
		"hotel":
			_f(0, 0, 0, x, 0, z, "marmor"); _f(1, 0, 1, x - 1, 0, z - 1, "teppich"); _w(x, z, 1, 18, "putz_creme"); _f(6, 1, 0, 7, 3, 0, ""); _f(2, 1, 0, 4, 3, 0, "glas"); _f(9, 1, 0, 11, 3, 0, "glas"); _f(5, 4, 0, 8, 4, 0, "gold")
			for e2 in 4: var y3 := 4 + e2 * 4; _f(1, y3, 1, x - 1, y3, z - 1, "holz"); _f(1, y3, 4, 1, y3, 4, "lampe"); _f(5, y3, 6, 5, y3, 6, "lampe"); _f(9, y3, 6, 9, y3, 6, "lampe")
			for e2 in range(1, 4): for a: int in [1, 4, 7, 10]: _f(a, 2 + e2 * 4, 0, a + 1, 3 + e2 * 4, 0, "glas"); _f(a, 2 + e2 * 4, z, a + 1, 3 + e2 * 4, z, "glas"); _v[Vector3i(a, 1 + e2 * 4, z - 1)] = "bett"
			_f(12, 1, 9, 12, 17, 9, "geruest"); for e2 in 4: _v[Vector3i(11, 4 + e2 * 4, 9)] = ""
			_f(0, 19, 0, x, 19, z, "beton"); _f(2, 20, 0, x - 2, 20, 0, "neon_pink"); _w(x, z, 16, 16, "neon_gelb"); _v[Vector3i(9, 1, 7)] = "rezeption"; _f(7, 1, 7, 8, 1, 7, "marmor_schwarz"); _f(10, 1, 7, 10, 1, 7, "marmor_schwarz"); _f(1, 1, 2, 1, 1, 5, "polster"); _v[Vector3i(1, 1, 10)] = "farn"; _v[Vector3i(1, 1, 1)] = "farn"
		"krone":
			_f(0, 0, 0, x, 0, z, "marmor_schwarz"); _w(x, z, 1, 4, "fassade_gold"); _f(3, 1, 0, 10, 4, 0, "glas"); _f(0, 5, 0, x, 5, z, "marmor_schwarz"); _w(x, z, 5, 5, "neon_gelb"); _f(4, 0, 4, 9, 0, 8, "tanzflaeche"); _v[Vector3i(6, 1, 11)] = "aufzug"; _f(6, 2, 11, 6, 4, 11, "gold"); _v[Vector3i(6, 6, 11)] = "aufzug"; _v[Vector3i(6, 7, 11)] = "beton_dunkel"; _f(1, 1, 12, 4, 1, 12, "polster"); _v[Vector3i(3, 5, 4)] = "lampe"; _v[Vector3i(10, 5, 4)] = "lampe"
			_f(3, 5, 2, 10, 5, 9, "asphalt"); _f(5, 5, 3, 5, 5, 8, "neon_gelb"); _f(8, 5, 3, 8, 5, 8, "neon_gelb"); _f(6, 5, 5, 7, 5, 5, "neon_gelb")
			for q: Array in [[0, 0], [x, 0], [0, z], [x, z]]: _f(q[0], 6, q[1], q[0], 8, q[1], "gold")
			for i in [4, 9]: _f(i, 6, 0, i, 7, 0, "gold"); _f(i, 6, z, i, 7, z, "gold"); _f(0, 6, i, 0, 7, i, "gold"); _f(x, 6, i, x, 7, i, "gold")
	return _v
