class_name Krieg
extends Node3D
## Bandenkrieg: Jeder Straßenzug gehört jemandem. Zeichen sprühen, halten, verteidigen, sich verbünden, verraten werden.
const GABE := 1500
const BUND := 4000
var game: Main
var grund: Dictionary = {}         # Vector2i -> Gang, nur Abweichungen vom Stadtplan ("ich" = dir)
var bezug := {"hafen": -10.0, "neon": 0.0, "villen": -5.0, "bank": -20.0}
var bund: Dictionary = {}          # Gang -> true
var tuerme: Dictionary = {}        # Vector2i -> {v, pos, leer}
var streit: Dictionary = {}        # laufender Kampf um eine Straße
var _t := 0.0
var _zug := 260.0
var _bau := 200.0
var _min := 0.0
var _queue: Array = []
var _wachen: Dictionary = {}
var _boss: Dictionary = {}         # Zustand der Bosskämpfe
var _gen: Dictionary = {}          # Generator -> Lebenspunkte

func besitzer(k: Vector2i) -> String:
	if grund.has(k): return grund[k]
	var v := Karte.viertel(k)
	return "" if v == "" else "ich" if game.reich.meins(v) else v if v != "kiez" else ""
func farbe(k: Vector2i) -> Color:
	var b := besitzer(k); return UI.YELLOW if b == "ich" else Color(Gangs.WER[b].farbe) if b != "" else Color("8b949c")
func meine() -> int: return grund.values().count("ich")
func ertrag() -> int: return meine() * 25
func zahl(v: String) -> int:
	var n := 0
	for y in range(-6, 6): for x in range(-6, 6): if besitzer(Vector2i(x, y)) == v: n += 1
	return n
func verbuendet(v: String) -> bool: return bund.has(v)
func risiko(v: String) -> float:
	if v == "kiez" or not bezug.has(v): return 0.0
	return -.32 if verbuendet(v) else clampf(-bezug[v] / 250.0, -.1, .25)
func schwaeche(v: String) -> int: return mini(4, grund.keys().filter(func(k: Vector2i) -> bool: return grund[k] == "ich" and Karte.viertel(k) == v).size())
func aendern(v: String, n: float) -> void:
	if not bezug.has(v): return
	bezug[v] = clampf(bezug[v] + n, -100, 100)
	if verbuendet(v) and bezug[v] < 15: bund.erase(v); game.hud.kapitel("Bündnis gebrochen", "%s sind jetzt deine Feinde" % Gangs.WER[v].name); game.gangs.rache = minf(game.gangs.rache, 90)

# ---------- Diplomatie ----------
func schenken(v: String) -> void: if game.zahle(GABE, "Geschenk"): aendern(v, 22); Bus.toast.emit("%s: „Oh, für mich? Das vergesse ich dir nicht so schnell.“" % Gangs.WER[v].boss, "bargeld")
func verbuenden(v: String) -> void:
	if bezug[v] < 45: Bus.toast.emit("%s traut dir noch nicht" % Gangs.WER[v].boss, "fahne"); return
	if not game.zahle(BUND, "Bündnis"): return
	bund[v] = true; bezug[v] = maxf(bezug[v], 60)
	for m: Person in game.people.all(): if m.job == "gang" and m.gang == v: m.wut = 0; m.feind = null
	Sfx.play("fanfare", .7); game.hud.kapitel("Bündnis geschlossen", "%s lassen dich in Ruhe und helfen beim Verteidigen" % Gangs.WER[v].name); game.reich.ruhm(80, ""); Bus.quest_event.emit("bund", 1)
	for u: String in bezug: if u != v and not game.reich.meins(u): aendern(u, -12)
func kuendigen(v: String) -> void: bund.erase(v); bezug[v] = -30; Bus.toast.emit("Bündnis aufgekündigt", "fahne")

# ---------- Takt ----------
func _process(dt: float) -> void:
	if not game.laeuft(): return
	for i in mini(_queue.size(), 4): var e: Array = _queue.pop_front(); game.world.set_block(e[0], e[1], false)
	_t -= dt; _min += dt
	if _min > 60:
		_min = 0
		for v: String in bezug: if absf(bezug[v]) > 1: bezug[v] = move_toward(bezug[v], 0, 1.5 if verbuendet(v) else .5)
		_verrat()
	if _t > 0: return
	_t = .4; _turmwachen()
	if streit.size(): _streit_lauf(.4); return
	if game.story.idx <= game.story.schritt("boss_hafen") or game.police.stars > 2 or game.coups.phase > 1 or game.versteck.raub.size() or game.gangs.angriff != "": return
	_zug -= .4; _bau -= .4
	if _bau < 0: _bau = randf_range(200, 300); _turm_neu()
	if _zug < 0: _zug = randf_range(260, 420); _angriff()
func feinde() -> Array: return bezug.keys().filter(func(v: String) -> bool: return not verbuendet(v))
func nachbarn(k: Vector2i) -> Array: return Karte.DV.map(func(d: Vector2i) -> Vector2i: return k + d).filter(func(q: Vector2i) -> bool: return Karte.stadt(q))

## Ein Verbündeter, der zu viel Beute riecht, fällt dir in den Rücken
func _verrat() -> void:
	for v: String in bund.keys():
		if game.reich.meins(v) or randf() > .02 + game.versteck.beute / 700000.0 or bezug[v] > 85: continue
		bund.erase(v); bezug[v] = -60; game.post(Gangs.WER[v].boss, "Nichts Persönliches. Nur Geschäft."); game.hud.kapitel("Verrat!", "%s kennen den Weg zu deinem Tresor" % Gangs.WER[v].name)
		if game.versteck.da() and game.versteck.raub.is_empty() and game.coups.phase < 2: game.versteck.ueberfall(v, 25)
		return

# ---------- Straßen ----------
## Dein Zeichen an einer Wand auf fremdem Boden: Jetzt kommen sie
func gesprueht(k: Vector2i) -> void:
	var b := besitzer(k)
	if b == "ich" or not Karte.stadt(k) or streit.size() or game.story.idx < game.story.schritt("boss_hafen"): return
	if Gangs.WER.has(b) and k == game.gangs.hq(b): Bus.toast.emit("Das ist das Hauptquartier. Hier hilft nur der Boss", "spraydose"); return
	if verbuendet(b): aendern(b, -60)
	elif b != "": aendern(b, -12)
	streit = {"k": k, "von": b if b != "" else feinde().pick_random() if feinde().size() else "hafen", "ich": true, "zeit": 75.0, "leute": [], "n": 3 + mini(2, meine() / 4), "vor": 3.0}; Sfx.play("alarm", .4); Bus.toast.emit("Dein Zeichen steht. Halte die Straße, bis keiner mehr kommt!", "spraydose")
func mitte(k: Vector2i) -> Vector3: return Vector3(k.x * 32 + 9.5, Karte.Y, k.y * 32 + 9.5)
func _truppe(v: String, o: Vector3, n: int, a := 12.0, b := 22.0) -> Array:
	var r: Array = []
	for i in n:
		for j in 14:
			var w := randf() * TAU; var at := o + Vector3(cos(w), 0, sin(w)) * randf_range(a, b); at.y = Karte.Y
			if game.world.box_hits(at, Person.HW, Person.H) or not game.world.solid(floori(at.x), 24, floori(at.z)): continue
			var m := game.gangs.neu(v, at); m.wut = 200; if m.gun == "raketenwerfer": m.ruesten("mp")
			r.append(m); break
	return r
func _angriff() -> void:
	var kand: Array = []; var fe := feinde()
	for y in range(-6, 6): for x in range(-6, 6):
		var k := Vector2i(x, y)
		if besitzer(k) != "ich" or k == Vector2i.ZERO or k == Vector2i(1, 0): continue
		for q: Vector2i in nachbarn(k): if besitzer(q) in fe: kand.append([k, besitzer(q)]); break
	if kand.is_empty():
		# Alle Viertel gehören dir: Reste der alten Gangs versuchen es trotzdem
		for k: Vector2i in Karte.finde_alle("RDSOWNPL"): if besitzer(k) == "ich" and fe.size(): kand.append([k, fe.pick_random()])
	if kand.is_empty(): return
	var pk := Karte.bei(game.player.pos()); kand.shuffle(); kand.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] - pk).length() < (b[0] - pk).length()); var e: Array = kand[mini(randi() % 4, kand.size() - 1)]
	streit = {"k": e[0], "von": e[1], "ich": false, "zeit": 95.0, "leute": [], "n": 4, "vor": 0.0}; Sfx.play("alarm", .5); Bus.toast.emit("%s wollen eine deiner Straßen" % Gangs.WER[e[1]].name, "fahne")
## Eigene Geschütze oder ein Laden auf dem Grundstück halten die Straße auch ohne dich
func gehalten(k: Vector2i) -> bool:
	for v: Vector3i in game.versteck.teile.geschuetz: if Vector2i(v.x >> 5, v.z >> 5) == k: return true
	return randf() < .15 * minf(3, game.crew.wachen())
func _streit_lauf(dt: float) -> void:
	var s := streit; var o := mitte(s.k); var d := o.distance_to(game.player.pos()); s.zeit -= dt; s.vor -= dt
	if s.leute.is_empty() and s.vor <= 0 and d < 58 and game.world.is_loaded(floori(o.x), floori(o.z)): s.leute = _truppe(s.von, game.player.pos() if s.ich and d < 40 else o, s.n); if s.leute.is_empty(): s.zeit -= 5
	if s.leute.size() and s.leute.all(func(m: Variant) -> bool: return not is_instance_valid(m) or m.tot >= 0):
		if s.ich: nimm(s.k)
		else: game.earn(350, "Straße gehalten"); game.reich.ruhm(50, "Straße gehalten"); Bus.quest_event.emit("strasse_halten", 1)
		streit = {}; return
	if s.ich and d > 75: streit = {}; Bus.toast.emit("Straße aufgegeben", "spraydose"); return
	if s.zeit > 0: return
	if s.ich:
		if s.leute.is_empty(): nimm(s.k)
		else: Bus.toast.emit("Zu lange gebraucht. Die Straße bleibt, wem sie war", "spraydose")
	elif gehalten(s.k): Bus.toast.emit("Deine Leute haben die Straße gehalten", "geschuetz"); game.reich.ruhm(20, "")
	else: grund[s.k] = s.von; Bus.toast.emit("Straße an %s verloren. Hol sie dir mit der Spraydose zurück" % Gangs.WER[s.von].name, "fahne"); game.minimap.queue_redraw()
	for m: Variant in s.leute: if is_instance_valid(m) and m.tot < 0: m.flieht = true
	streit = {}
func nimm(k: Vector2i) -> void:
	grund[k] = "ich"
	if Karte.viertel(k) != "" and game.reich.meins(Karte.viertel(k)): grund.erase(k)
	if tuerme.has(k): tuerme[k].leer = true
	Sfx.play("fanfare", .6); game.reich.ruhm(60, "Straße übernommen"); game.hud.plus("Diese Straße gehört dir", UI.YELLOW); Bus.quest_event.emit("strasse", 1)

# ---------- Gangs bauen ----------
func _turm_neu() -> void:
	var fe: Array = feinde().filter(func(v: String) -> bool: return not game.reich.meins(v) and tuerme.values().filter(func(t: Dictionary) -> bool: return t.v == v and not t.leer).size() < 3)
	if fe.is_empty(): return
	var v: String = fe.pick_random(); var kand: Array = []
	for y in range(-6, 6): for x in range(-6, 6): var k := Vector2i(x, y); if besitzer(k) == v and k != game.gangs.hq(v) and not tuerme.has(k) and nachbarn(k).any(func(q: Vector2i) -> bool: return besitzer(q) != v): kand.append(k)
	kand.shuffle()
	for k: Vector2i in kand.slice(0, 3):
		var p := _turmplatz(k)
		if p.y < 0: continue
		_turm(p, v); tuerme[k] = {"v": v, "pos": p, "leer": false}
		if mitte(k).distance_to(game.player.pos()) < 160: Bus.toast.emit("%s bauen einen Wachturm" % Gangs.WER[v].name, "kamera")
		return
func _turmplatz(k: Vector2i) -> Vector3i:
	if not game.world.is_loaded(k.x * 32 + 12, k.y * 32 + 12): return Vector3i(0, -1, 0)
	for x in range(10, 29): for z in range(10, 29):
		if x > 13 and z > 13: continue
		var o := Vector3i(k.x * 32 + x, 25, k.y * 32 + z); var ok := true
		for dx in 3: for dz in 3:
			if not ok: break
			if DB.solid[game.world.gv(o + Vector3i(dx, -1, dz))] == 0: ok = false
			for dy in 8: if game.world.gv(o + Vector3i(dx, dy, dz)) != 0: ok = false; break
		if ok: return o
	return Vector3i(0, -1, 0)
func _turm(o: Vector3i, v: String) -> void:
	var c: String = {"hafen": "cont_rot", "neon": "neon_pink", "villen": "cont_gruen", "bank": "cont_blau"}[v]; var q := func(x: int, y: int, z: int, k: String) -> void: _queue.append([o + Vector3i(x, y, z), DB.id(k)])
	for y in 5: for e: Array in [[0, 0], [2, 0], [0, 2], [2, 2]]: q.call(e[0], y, e[1], "kran" if y else "beton")
	for y in 6: q.call(1, y, 2, "geruest")
	for x in 3: for z in 3: if not (x == 1 and z == 2): q.call(x, 5, z, "stahl")
	for e: Array in [[0, 0], [1, 0], [2, 0], [0, 2], [2, 2]]: q.call(e[0], 6, e[1], "sandsack")
	q.call(0, 7, 0, c); q.call(2, 7, 2, c)
func _turmwachen() -> void:
	var pp := game.player.pos()
	for k: Vector2i in tuerme:
		var t: Dictionary = tuerme[k]
		if t.leer or besitzer(k) == "ich": continue
		var o := Vector3(t.pos); var d := o.distance_to(pp)
		if d < 58 and not _wachen.has(k) and game.world.is_loaded(t.pos.x, t.pos.z) and _queue.is_empty():
			var r: Array = []
			for i in 2:
				var at := o + (Vector3(1.5, 6.05, 1.5) if i == 0 else Vector3(1.5, .05, 4.2)); if game.world.box_hits(at, Person.HW, Person.H): continue
				var m := game.gangs.neu(t.v, at); if i == 0: m.ruesten("sturmgewehr"); m.set_meta("turm", true)
				m.home = at; r.append(m)
			_wachen[k] = r
		elif d > 80 and _wachen.has(k):
			for m: Variant in _wachen[k]: if is_instance_valid(m): m.queue_free()
			_wachen.erase(k)
		elif _wachen.has(k) and _wachen[k].size() and _wachen[k].all(func(m: Variant) -> bool: return not is_instance_valid(m) or m.tot >= 0): _wachen.erase(k); t.leer = true; nimm(k); Bus.toast.emit("Wachturm ausgeschaltet", "kamera")
		elif _wachen.has(k) and d < 26 and not verbuendet(t.v) and game.player.bewaffnet(): for m: Variant in _wachen[k]: if is_instance_valid(m): m.wut = maxf(m.wut, 12)

# ---------- Bosskämpfe: jeder anders ----------
const GEN: Array[Vector3i] = [Vector3i(12, 25, 13), Vector3i(29, 25, 13), Vector3i(12, 25, 28)]
## Wahr, wenn der Treffer abprallt
func bosstreffer(m: Person) -> bool:
	var s: Dictionary = _boss.get_or_add(m.gang, {}); var h := m.hp / m.maxhp
	match m.gang:
		"villen":
			if not s.has("gen"): _schutzfeld(s)
			if _gen.size():
				if s.get("ruf", 0.0) < Time.get_ticks_msec(): s["ruf"] = Time.get_ticks_msec() + 3500; m.sagt("Mein Schutzfeld! Beste Ware!"); Bus.toast.emit("Schutzfeld! Zerstöre die %d Generatoren" % _gen.size(), "generator")
				game.fx.funken(m.body.pos + Vector3(0, 1.2, 0), Color("7fe8ff"), 6); return true
		"hafen": if h < .55 and not s.has("ruf"): s["ruf"] = 1; m.sagt("Alle Mann an Deck!", 4); _truppe("hafen", m.body.pos, 4, 7, 14); Bus.toast.emit("Kapitänin Krake ruft Verstärkung und wirft Granaten", "granate")
		"neon": if h < .5 and not s.has("flucht"): _flucht(m, s)
		"bank": if h < .5 and not s.has("ruf"): s["ruf"] = 1; m.hp += m.maxhp * .2; m.sagt("Aufzug! Sofort!", 4); _turmgarde(m)
	return s.has("weg")
func _turmgarde(m: Person) -> void:
	for i in 4:
		for j in 10:
			var at := m.body.pos + Vector3(randf_range(-7, 7), .05, randf_range(-7, 7)) as Vector3
			if game.world.box_hits(at, Person.HW, Person.H) or not game.world.solid(floori(at.x), floori(at.y - .3), floori(at.z)): continue
			var p := game.gangs.neu("bank", at); p.wut = 200; break
func bosstakt(m: Person, dt: float) -> void:
	var s: Dictionary = _boss.get_or_add(m.gang, {})
	if m.gang == "villen" and m.wut > 0 and not s.has("gen"): _schutzfeld(s)
	if m.gang == "hafen" and s.has("ruf"):
		s["gr"] = s.get("gr", 2.0) - dt
		if s.gr < 0: s.gr = randf_range(3.2, 5); var to := game.player.pos() - m.body.pos as Vector3; if to.length() < 26 and to.length() > 5: game.kampf.werfen("granate", m.body.pos + Vector3(0, 1.6, 0), to.normalized() * minf(to.length() * .75, 15) + Vector3(0, 6.5, 0), m)
func _schutzfeld(s: Dictionary) -> void:
	s["gen"] = true; var k := game.gangs.hq("villen")
	for g: Vector3i in GEN:
		var v := Vector3i(k.x * 32 + g.x, g.y, k.y * 32 + g.z)
		for y in 6: if DB.solid[game.world.gv(v)] == 1: v.y += 1
		game.world.set_block(v, DB.id("generator"), false); _gen[v] = 90.0
func generator(v: Vector3i, dmg: float) -> void:
	if not _gen.has(v): return
	_gen[v] -= dmg; game.fx.funken(Vector3(v) + Vector3.ONE * .5, Color("7fe8ff"), 5)
	if _gen[v] <= 0: gen_weg(v)
func gen_weg(v: Vector3i) -> void:
	if not _gen.has(v): return
	_gen.erase(v); game.world.set_block(v, 0, false); Sfx.at("zisch", Vector3(v), 1); game.fx.rauch(Vector3(v) + Vector3.ONE * .5, 1.2, Color(.5, .9, 1, .7)); Bus.toast.emit("Generator aus, noch %d" % _gen.size() if _gen.size() else "Das Schutzfeld ist weg. Jetzt der Doktor!", "generator")
## Lady Lametta haut mit dem Sportwagen ab
func _flucht(m: Person, s: Dictionary) -> void:
	var a := Karte.bei(m.body.pos); var ziele: Array[Vector2i] = [Vector2i(-5, 1), Vector2i(5, 1), Vector2i(0, -2), Vector2i(-5, 4), Vector2i(4, 4)]; ziele.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return (x - a).length() > (y - a).length()); var r := game.schmuggel.route(Vector2i(a.x, mini(4, a.y)), ziele[1]); var w := game.schmuggel.spuren(r)
	if w.size() < 2: s["flucht"] = true; return
	var p: Vector3 = w[0].lerp(w[1], .35); if game.world.box_hits(p, .9, 1.4): p = w[1]
	var to: Vector3 = w[1] - w[0]; var v := Vehicle.neu(game, "sportwagen", "ff4f9a", p, atan2(-to.x, -to.z)); v.ai = true; v.race = true; v.way.assign(w.slice(1)); v.dir = game.schmuggel._d(r[-2], r[-1]); v.corner = r[-1]; v.hp = 170; v.set_meta("bote", true); v.set_meta("lametta", true); game.traffic.add_child(v)
	s["flucht"] = v; s["hp"] = m.hp; s["weg"] = true; m.boss = false; m.tot = 8.5; m.visible = false; game.hud.kapitel("Lady Lametta haut ab!", "Stopp den rosa Sportwagen"); Bus.toast.emit("Schieß auf den Wagen, ramm ihn oder bleib dran, bis sie hält", "sportwagen")
func _jagd() -> void:
	var s: Dictionary = _boss.get("neon", {}); var v: Variant = s.get("flucht")
	if not s.has("weg"): return
	if v is Vehicle and is_instance_valid(v) and v.race and v.hp > 60 and not v.rider: s["ort"] = v.body.pos; s["zeit"] = s.get("zeit", 0.0) + .4; if s.zeit < 100: return
	s.erase("weg"); var o: Vector3 = s.get("ort", mitte(game.gangs.hq("neon"))); if v is Vehicle and is_instance_valid(v): o = v.body.pos; v.race = false; v.hold = true; v.remove_meta("bote")
	var at := o
	for i in 20: at = o + Vector3(randf_range(-4, 4), .1, randf_range(-4, 4)); if not game.world.box_hits(at, Person.HW, Person.H): break
	if not game.world.is_loaded(floori(at.x), floori(at.z)): s["warte"] = at; return
	_lady(at, s)
func _lady(at: Vector3, s: Dictionary) -> void: var m := game.gangs.neu("neon", at, true); m.hp = maxf(90, s.get("hp", 120)); m.wut = 400; s.erase("warte"); s["da"] = m; m.sagt("Mein Auto! Weißt du, was das kostet?", 4); game.hud.kapitel("Letzte Runde", "Lady Lametta ist ausgestiegen")
func _ready() -> void: var t := Timer.new(); t.wait_time = .4; t.autostart = true; add_child(t); t.timeout.connect(func() -> void:
	if not game.laeuft(): return
	_jagd(); var s: Dictionary = _boss.get("neon", {})
	if s.has("warte") and (s.warte as Vector3).distance_to(game.player.pos()) < 60 and game.world.is_loaded(floori(s.warte.x), floori(s.warte.z)): _lady(s.warte, s))

func marken() -> Array:
	var o: Array = []
	if streit.size(): var l: Array = streit.leute.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.tot < 0); o.append([(l[0].body.pos if l.size() else mitte(streit.k)) + Vector3(0, 2.6, 0), Color("ff3020")])
	for v: Vector3i in _gen: o.append([Vector3(v) + Vector3(.5, 1.8, .5), Color("7fe8ff")])
	var s: Dictionary = _boss.get("neon", {})
	if s.has("weg") and s.flucht is Vehicle and is_instance_valid(s.flucht): o.append([s.flucht.body.pos + Vector3(0, 2.4, 0), Color("ff4f9a")])
	elif s.has("warte"): o.append([s.warte + Vector3(0, 2, 0), Color("ff4f9a")])
	return o
func zeile() -> String:
	var s: Dictionary = _boss.get("neon", {})
	if s.has("weg"): return "Stopp Lady Lamettas Sportwagen"
	if streit.is_empty(): return ""
	var n: int = streit.leute.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.tot < 0).size(); return ("Halte die Straße" if streit.ich else "Verteidige deine Straße") + (": noch %d" % n if n else "") + ", %d s" % ceili(streit.zeit)
func save() -> Dictionary: return {"g": grund, "b": bezug, "bu": bund, "t": tuerme}
func laden(d: Dictionary) -> void: grund = d.g; bezug = d.b; bund = d.bu; tuerme = d.t
