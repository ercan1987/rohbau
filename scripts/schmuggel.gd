class_name Schmuggel
extends Node3D
## Schwarzkäse rein, Trüffelkäse raus: Lager, Käseschmiede, Lieferwagen, Tunnel und Boot.
const NACH := {"kiez": Vector2i(-2, -1), "hafen": Vector2i(4, -1), "villen": Vector2i(-5, -3), "bank": Vector2i(-1, -5), "neon": Vector2i(-2, 3)}
const GRUND := {"kiez": 210, "hafen": 230, "villen": 330, "bank": 300, "neon": 270}
const STEG := Vector3(202, 25.02, 47.5)
const VAN := 12
var game: Main
var kaese := 0
var trueffel := 0
var kurs := {"kiez": 1.0, "hafen": 1.0, "villen": 1.0, "bank": 1.0, "neon": 1.0}
var tunnel_an := true
var tor := Vector3i(0, -1, 0)      # verbundenes Tor am Wasser
var fahrten: Array = []            # laufende Lieferungen
var fang: Dictionary = {}          # Kisten auf See {pos, haben, preis}
var gesamt := 0
var _t := 0.0
var _reif := 0.0
var _tun := 0.0
var _kurs := 0.0
var _theke := 0.0
var _boje: MeshInstance3D = null
# Suche nach einer begehbaren Verbindung zwischen zwei Toren
var _such: Array = []
var _bes: Dictionary = {}
var _ziele: Array = []
var _pl: Dictionary = {}
var _neu := true
var _warte := 0.0

func _ready() -> void: Bus.block_changed.connect(func(v: Vector3i, alt: int, neu: int) -> void: if v.y < 26 and (alt == 99 or neu == 99 or DB.solid[alt] != DB.solid[neu] and tor.y > 0): _neu = true; _warte = 1.5)
func platz() -> int: return game.versteck.teile.lager.size() * 10
func aktiv() -> bool: return tor.y > 0 and tunnel_an or fahrten.size() > 0
func preis(v: String) -> int: return int(GRUND[v] * float(kurs[v]) * (1.2 if game.reich.meins(v) else 1.0))
func offen() -> bool: return game.versteck.fertig.has("tiefe")

# ---------- Takt ----------
func _process(dt: float) -> void:
	if not game.laeuft(): return
	_kurs -= dt
	if _kurs <= 0:
		_kurs = 150
		for v: String in kurs: kurs[v] = clampf(lerpf(kurs[v], randf_range(.55, 1.75), .6), .5, 1.8)
	if _such.size(): _suche(1200)
	elif _neu and offen() and game.versteck.teile.tunneltor.size() > 1:
		_warte -= dt
		if _warte <= 0: _neu = false; _such_los()
	if offen():
		_reif += dt * game.versteck.teile.fabrik.size() / 12.0
		if _reif > 1: _reif = 0; if kaese > 0 and trueffel < platz(): kaese -= 1; trueffel += 1
		if tor.y > 0 and tunnel_an:
			_tun += dt
			if _tun > 10: _tun = 0; if kaese + trueffel < platz() and game.money >= 45: game.money -= 45; kaese += 1
		_theke += dt
		if _theke > 60 / maxf(1, game.reich.betriebe.size()):
			_theke = 0
			if game.reich.betriebe.size() and trueffel > 0 and game.reich.betriebe_pause <= 0: trueffel -= 1; game.money += 190; game.reich.seit += 190; game.hud.zufluss(190)
	_t -= dt; var takt := _t <= 0
	if takt: _t = .25
	for f: Dictionary in fahrten.duplicate(): _fahr(f, dt, takt)
	if takt and fang.size(): _see()

# ---------- Lieferungen ----------
func route(a: Vector2i, b: Vector2i) -> Array:
	var von := {a: a}; var q: Array = [a]
	while q.size():
		var k: Vector2i = q.pop_front()
		if k == b: break
		var d := Vehicle.DV.duplicate(); d.shuffle()
		for e: Vector2i in d: if Karte.fahrbar(k + e) and not von.has(k + e): von[k + e] = k; q.append(k + e)
	var o: Array = [b]
	while o[0] != a: o.push_front(von[o[0]])
	return o
func spuren(r: Array) -> Array[Vector3]:
	var o: Array[Vector3] = []
	for i in r.size():
		var ein := _d(r[maxi(0, i - 1)], r[maxi(1, i)]); var aus := _d(r[mini(i, r.size() - 2)], r[mini(i + 1, r.size() - 1)]); o.append(Vehicle.lane(r[i], ein, aus))
	return o
func _d(a: Vector2i, b: Vector2i) -> int: return maxi(0, Vehicle.DV.find(b - a))
func fahrer() -> String:
	for k: String in ["fahrer", "wand", "schuss", "bumm", "dieb", "bau", "hehler", "doc", "hack"]:
		if game.crew.hat(k) and game.crew.da[k].job == "wache": return k
	return ""
## Schickt Trüffelkäse in ein Viertel. wer leer: du fährst selbst
func liefern(v: String, wer: String) -> void:
	var n := mini(VAN, trueffel)
	if n <= 0: Bus.toast.emit("Kein Trüffelkäse im Lager. Er reift in der Käseschmiede", "trueffel"); return
	if fahrten.any(func(f: Dictionary) -> bool: return f.wer == wer): Bus.toast.emit("Du fährst schon eine Lieferung" if wer == "" else "Schon unterwegs", "transporter"); return
	trueffel -= n; var ziel: Vector2i = NACH[v]; var f := {"v": v, "wer": wer, "n": n, "preis": preis(v), "rein": false, "node": null, "zeit": 0.0, "halt": -1.0, "leute": []}
	if wer == "":
		var w := game.traffic.recs.get("lieferwagen", {}) as Dictionary; if is_instance_valid(game.traffic.nodes.get("lieferwagen")) and not game.traffic.nodes["lieferwagen"].rider: game.traffic.nodes["lieferwagen"].queue_free(); game.traffic.nodes.erase("lieferwagen")
		var px := 14.5
		for q: float in [14.5, 20.5, 26.5, 32.5]: if not game.traffic.cars().any(func(c: Vehicle) -> bool: return c.body.pos.distance_to(Vector3(q, Karte.Y, 6.9)) < 5): px = q; break
		game.traffic.recs["lieferwagen"] = {"kind": "transporter", "color": "f4b41a", "pos": Vector3(px, Karte.Y, 6.9), "yaw": -PI / 2, "mine": true}
		f.zielort = Vector3(ziel.x * 32 + 9.5, Karte.Y, ziel.y * 32 + 9.5); f.falle = randf() < .6; Bus.toast.emit("Der Lieferwagen steht vor deinem Grundstück", "schluessel")
	else: _weg(f, Vector2i(1, 0), ziel); game.crew.da[wer].job = "tour"; Bus.toast.emit("%s fährt %d Kisten los" % [Crew.LEUTE[wer].name, n], "trueffel")
	fahrten.append(f); Bus.quest_event.emit("lieferung_los", 1)
## Großhändler schickt Schwarzkäse vom Hafen
func bestellen() -> void:
	if kaese + trueffel >= platz(): Bus.toast.emit("Das Lager ist voll", "lager"); return
	if fahrten.any(func(q: Dictionary) -> bool: return q.rein): Bus.toast.emit("Eine Bestellung ist schon unterwegs", "kaese"); return
	if not game.zahle(720, "Großhändler"): return
	var f := {"v": "kiez", "wer": "Großhändler", "n": VAN, "preis": 0, "rein": true, "node": null, "zeit": 0.0, "halt": -1.0, "leute": []}; _weg(f, Vector2i(5, 0), Vector2i(1, 0)); fahrten.append(f); Bus.toast.emit("Zwölf Kisten Schwarzkäse rollen vom Hafen an", "kaese")
func _weg(f: Dictionary, a: Vector2i, b: Vector2i) -> void:
	var r := route(a, b); f.way = spuren(r); f.lang = r.size() * 32.0; f.pos = f.way[0]; var ri: float = .16 + (0.0 if f.rein or game.reich.meins(f.v) else .16) + game.krieg_risiko(f.v) - (.1 if f.wer == "fahrer" else 0.0); f.falle_bei = randf_range(.35, .75) * f.lang if randf() < ri else -1.0; f.dir = _d(r[-2], r[-1]) if r.size() > 1 else 0; f.corner = r[-1]; f.weit = 0.0

func _fahr(f: Dictionary, dt: float, takt: bool) -> void:
	f.zeit += dt
	if f.wer != "": _tour(f, dt, takt)
	elif takt: _selbst(f)
## Du fährst
func _selbst(f: Dictionary) -> void:
	var pl := game.player; var pp := pl.pos(); var c: Variant = game.traffic.nodes.get("lieferwagen")
	if not game.traffic.recs.has("lieferwagen"): _aus(f, "Der Lieferwagen ist Schrott, die Ware auch"); return
	if c == null or not is_instance_valid(c) or c.rider == null: return
	if f.falle and pp.distance_to(f.zielort) < 75 and pp.distance_to(f.zielort) > 30: f.falle = false; game.jobs._hinterhalt(f.zielort, 3); Bus.toast.emit("Am Treffpunkt warten nicht nur Kunden", "pistole")
	if pp.distance_to(f.zielort) < 10 and absf(c.speed) < 2: _verkauft(f, 1.35); fahrten.erase(f); pl.dismount(); game.traffic.remove_rec(c); c.queue_free()
## Jemand anders fährt: weit weg nur gerechnet, in deiner Nähe ein echter Wagen
func _tour(f: Dictionary, dt: float, takt: bool) -> void:
	var c: Variant = f.node; var pp := game.player.pos()
	if c != null and not is_instance_valid(c):
		f.node = null
		if f.get("nah", false): _aus(f, "%s: Wagen explodiert, Ware weg" % name_von(f)); return
		c = null
	if f.halt >= 0:
		_ueberfall(f, dt, takt); return
	if c:
		var p: Vector3 = c.body.pos; f.weit += p.distance_to(f.pos); f.pos = p
		if c.rider: _aus(f, "Du hast deinen eigenen Lieferwagen geklaut"); return
		if not c.race: _ankunft(f); return
		f.way = c.way
		if p.distance_to(pp) > 92: f.nah = false; c.queue_free(); f.node = null
	else:
		var z: Vector3 = f.way[0] if f.way.size() else f.pos; var s := 9.5 * dt; f.weit += s; f.pos = (f.pos as Vector3).move_toward(z, s)
		if (f.pos as Vector3).distance_to(z) < .1: f.way = f.way.slice(1)
		if takt and (f.pos as Vector3).distance_to(pp) < 72 and (f.pos as Vector3).distance_to(pp) > 14 and f.way.size() and game.world.is_loaded(floori(f.pos.x), floori(f.pos.z)) and not game.world.box_hits(f.pos, .9, 1.4):
			var to: Vector3 = f.way[0] - f.pos; var v := Vehicle.neu(game, "transporter", "f4b41a" if not f.rein else "8d99a6", f.pos, atan2(-to.x, -to.z)); v.ai = true; v.race = true; v.way.assign(f.way); v.dir = f.dir; v.corner = f.corner; v.speed = 7; game.traffic.add_child(v); f.node = v; f.nah = true; v.set_meta("bote", true)
	if f.falle_bei > 0 and f.weit > f.falle_bei:
		f.falle_bei = -1.0; f.halt = 80.0; f.leute = []; Bus.toast.emit("%s wird überfallen! Hilf, wenn dir die Ware lieb ist" % name_von(f), "kamera"); Sfx.play("alarm", .5)
		if f.node: f.node.hold = true
	elif f.way.is_empty() or f.zeit > 240: _ankunft(f)
func name_von(f: Dictionary) -> String: return "Dein Käselaster" if f.rein else str(Crew.LEUTE[f.wer].name)
func _ueberfall(f: Dictionary, dt: float, takt: bool) -> void:
	f.halt -= dt
	if not takt: return
	var pp := game.player.pos(); var p: Vector3 = f.pos
	if f.leute.is_empty() and p.distance_to(pp) < 62 and game.world.is_loaded(floori(p.x), floori(p.z)):
		if f.node == null: var v := Vehicle.neu(game, "transporter", "f4b41a", p, 0); v.ai = true; v.race = true; v.hold = true; v.way.assign(f.way); v.dir = f.dir; v.corner = f.corner; game.traffic.add_child(v); f.node = v; f.nah = true; v.set_meta("bote", true)
		game.jobs._ziele.clear(); game.jobs._hinterhalt(p, 3); f.leute = game.jobs._ziele.duplicate(); game.jobs._ziele.clear()
	if f.leute.size() and f.leute.all(func(m: Variant) -> bool: return not is_instance_valid(m) or m.tot >= 0):
		f.halt = -1.0; if is_instance_valid(f.node): f.node.hold = false
		game.reich.ruhm(40, "Lieferung gerettet"); if not f.rein: game.crew.da[f.wer].laune = minf(100, game.crew.da[f.wer].laune + 10)
	elif f.halt <= 0:
		f.halt = -1.0; f.n = int(f.n * .35); Bus.toast.emit("%s musste das meiste zurücklassen" % name_von(f), "trueffel"); if is_instance_valid(f.node): f.node.hold = false
func _ankunft(f: Dictionary) -> void:
	fahrten.erase(f); if is_instance_valid(f.node): f.node.race = false; f.node.remove_meta("bote")
	if f.rein: var n: int = mini(f.n, platz() - kaese - trueffel); kaese += n; Bus.toast.emit("%d Kisten Schwarzkäse sind im Lager" % n, "kaese"); return
	game.crew.da[f.wer].job = "wache"; game.crew.da[f.wer].xp += 5; _verkauft(f, 1.0)
func _verkauft(f: Dictionary, m: float) -> void:
	var g := int(f.n * f.preis * m); if g > 0: game.earn(g, "Trüffelkäse")
	gesamt += f.n; kurs[f.v] = maxf(.45, kurs[f.v] - f.n * .035); game.versteck.verdacht = minf(100, game.versteck.verdacht + 3); game.reich.ruhm(25, ""); Bus.quest_event.emit("lieferung", 1)
func _aus(f: Dictionary, t: String) -> void:
	fahrten.erase(f); Bus.toast.emit(t, "trueffel")
	if game.crew.da.has(f.wer): game.crew.da[f.wer].job = "wache"; game.crew.da[f.wer].laune -= 10

# ---------- Kisten auf See ----------
func see_los() -> void:
	if fang.size() or not game.zahle(360, "Kisten auf See"): return
	var o: Array = [Vector3(207, 22.6, -150), Vector3(208, 22.6, 150), Vector3(100, 22.6, -206), Vector3(-90, 22.6, -207), Vector3(208, 22.6, -90), Vector3(150, 22.6, -207)]
	fang = {"pos": o.pick_random(), "haben": false}; Bus.toast.emit("Ein Boot liegt am Krummen Steg im Osten. Hol die Kisten an der Boje", "ware")
func _see() -> void:
	var pl := game.player; var pp := pl.pos(); var b: bool = pl.riding != null and pl.riding.kind == "boot"
	if not fang.haben:
		if _boje == null and (fang.pos as Vector3).distance_to(pp) < 90: _boje = Toon.node([["c", Vector3(0, .4, 0), Vector3(1.4, .8, 1.4), "e8552d"], ["c", Vector3(0, 1.3, 0), Vector3(.5, 1.2, .5), "f4f4f0"], ["e", Vector3(0, 2.1, 0), Vector3(.5, .5, .5), "ffd35a", Vector3.ZERO, true], ["b", Vector3(1.6, .4, 0), Vector3(1.1, .9, 1.1), "8a5a2b"], ["b", Vector3(-1.5, .4, .6), Vector3(1.1, .9, 1.1), "8a5a2b"]], Toon.mat(), self, fang.pos)
		if b and (fang.pos as Vector3).distance_to(pp) < 8:
			fang.haben = true; Sfx.play("plopp"); if _boje: _boje.queue_free(); _boje = null
			Bus.toast.emit("Kisten an Bord. Zurück zum Steg, da kommt jemand!", "ware"); _kutter(pp)
	elif b and pp.distance_to(Vector3(STEG.x, pp.y, STEG.z)) < 13:
		var n: int = clampi(platz() - kaese - trueffel, 0, 15); kaese += n; fang = {}; Sfx.play("kasse"); game.reich.ruhm(40, "Seeräuberei"); game.hud.plus("+%d Kisten Schwarzkäse" % n, Color("ffd35a")); Bus.quest_event.emit("see", 1)
	elif pl.hp <= 0: fang = {}; Bus.toast.emit("Die Kisten sind im Meer", "ware")
func _kutter(pp: Vector3) -> void:
	for i in 12:
		var a := randf() * TAU; var q := pp + Vector3(cos(a), 0, sin(a)) * randf_range(28, 44); q.y = 22.6
		if game.world.gb(floori(q.x), 22, floori(q.z)) != 50 or game.world.box_hits(q, 1.2, 1.4): continue
		var v := Vehicle.neu(game, "boot", "1d2026", q, randf() * TAU); v.ai = true; v.race = true; v.set_meta("jagd", true); game.traffic.add_child(v); return

# ---------- Tunnel ----------
## Sucht vom Tor im Versteck aus einen begehbaren Weg zu einem Tor am Wasser, auch durch nicht geladene Teile der Stadt
func _such_los() -> void:
	_bes.clear(); _pl.clear(); _such.clear(); _ziele.clear(); var heim := Vector3i(0, -1, 0)
	for v: Vector3i in game.versteck.teile.tunneltor:
		if Vector2i(v.x >> 5, v.z >> 5) == Vector2i.ZERO: heim = v
		elif am_wasser(v): _ziele.append(v)
	if heim.y < 0 or _ziele.is_empty(): _fertig(Vector3i(0, -1, 0)); return
	for d: Vector3i in Wegfeld.DV: _such.append(heim + d); _bes[heim + d] = true
func am_wasser(v: Vector3i) -> bool: return mini(mini(v.x + 192, 191 - v.x), mini(v.z + 192, 191 - v.z)) < 16
func _zelle(v: Vector3i) -> int:
	if v.y < 1 or v.y > 94: return 2
	if game.world.is_loaded(v.x, v.z): return game.world.gv(v)
	var k := Vector2i(v.x >> 5, v.z >> 5); var p: Plot = _pl.get(k)
	if p == null:
		if Karte.nr(k) < 0: return 2
		p = Plot.new(); p.key = k; game.world._fill_plot(p); _pl[k] = p
	return p.blocks[((v.x & 31) * 32 + (v.z & 31)) * 96 + v.y]
func _frei(v: Vector3i) -> bool: var id := _zelle(v); return DB.solid[id] == 0 and id != 50 or id in [94, 101]
func _suche(us: int) -> void:
	var t0 := Time.get_ticks_usec()
	while _such.size() and Time.get_ticks_usec() - t0 < us:
		var c: Vector3i = _such.pop_back()
		if not _frei(c) or not _frei(c + Vector3i.UP): continue
		for z: Vector3i in _ziele: if absi(z.x - c.x) + absi(z.y - c.y) + absi(z.z - c.z) <= 2: _fertig(z); return
		var halt := DB.solid[_zelle(c + Vector3i.DOWN)] == 1; var kl := false
		for d: Vector3i in Wegfeld.DV: if DB.climb[_zelle(c + d)] == 1: kl = true
		var n: Array = []
		if halt or kl: for d: Vector3i in Wegfeld.DV: n.append(c + d); n.append(c + d + Vector3i.UP)
		if kl: n.append(c + Vector3i.UP)
		n.append(c + Vector3i.DOWN)
		for q: Vector3i in n:
			if q.y > 23 or _bes.has(q): continue
			_bes[q] = true
			# In Richtung Wasser zuerst weitersuchen
			if _ziele[0].x * signi(q.x - c.x) + _ziele[0].z * signi(q.z - c.z) >= 0: _such.append(q)
			else: _such.push_front(q)
	if _bes.size() > 90000: _such.clear()
	if _such.is_empty(): _fertig(Vector3i(0, -1, 0))
func _fertig(z: Vector3i) -> void:
	var war := tor.y > 0; tor = z; _such.clear(); _bes.clear(); _pl.clear()
	if z.y > 0 and not war: game.hud.kapitel("Der Tunnel steht!", "Schwarzkäse kommt jetzt von allein ins Lager"); Sfx.play("fanfare"); game.reich.ruhm(150, "Schmugglertunnel"); Bus.quest_event.emit("tunnel", 1)
	elif war and z.y < 0: Bus.toast.emit("Der Schmugglertunnel ist unterbrochen", "tunneltor")
func tor_info(v: Vector3i) -> void:
	if tor.y > 0: Bus.toast.emit("Tunnel verbunden: alle zehn Sekunden eine Kiste", "tunneltor")
	elif Vector2i(v.x >> 5, v.z >> 5) == Vector2i.ZERO: Bus.toast.emit("Stell ein zweites Tunneltor ans Wasser. Der alte Kanal unter der Südstraße führt fast bis hin", "tunneltor")
	else: Bus.toast.emit("Kein begehbarer Weg zum Versteck" if am_wasser(v) else "Zu weit weg vom Wasser", "tunneltor"); _neu = true; _warte = .2

func marken() -> Array:
	var o: Array = []; var c := Color("ffd35a")
	for f: Dictionary in fahrten:
		if f.wer == "": var w: Variant = game.traffic.nodes.get("lieferwagen"); o.append([f.zielort + Vector3(0, 2, 0) if w != null and is_instance_valid(w) and w.rider else (game.traffic.recs.get("lieferwagen", {"pos": f.zielort}).pos as Vector3) + Vector3(0, 2.6, 0), c])
		elif f.halt >= 0: o.append([f.pos + Vector3(0, 2.6, 0), Color("ff3020")])
	if fang.size(): o.append([fang.pos + Vector3(0, 2.4, 0) if not fang.haben else STEG + Vector3(0, 1, 0), c])
	return o
func zeile() -> String:
	for f: Dictionary in fahrten:
		if f.halt >= 0: return "%s wird überfallen: noch %d s" % [name_von(f), ceili(f.halt)]
		if f.wer == "": return "Bring %d Kisten nach %s" % [f.n, Karte.VIERTEL[f.v]]
	if fang.size(): return "Hol die Kisten an der Boje" if not fang.haben else "Bring die Kisten zum Krummen Steg"
	return ""
func save() -> Dictionary: return {"k": kaese, "t": trueffel, "ku": kurs, "an": tunnel_an, "tor": tor, "g": gesamt, "unterwegs": fahrten.reduce(func(s: int, f: Dictionary) -> int: return s + (0 if f.rein else int(f.n)), 0)}
func laden(d: Dictionary) -> void:
	kaese = d.k; trueffel = d.t + d.unterwegs; kurs = d.ku; tunnel_an = d.an; tor = d.tor; gesamt = d.g; _neu = false; game.traffic.recs.erase("lieferwagen")
