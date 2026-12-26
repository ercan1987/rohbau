class_name Leben
extends Node3D
## Abwechslung: Wetter, Abwürfe, Zufallsereignisse, goldene Tauben, kleine Geschichten und Tuning.
const WETTER := {
	"klar": {"name": "Klar", "grau": 0.0, "regen": 0.0, "nebel": 0.0}, "wolken": {"name": "Bewölkt", "grau": .45, "regen": 0.0, "nebel": .1},
	"regen": {"name": "Regen", "grau": .75, "regen": .6, "nebel": .3}, "gewitter": {"name": "Gewitter", "grau": 1.0, "regen": 1.0, "nebel": .4}, "nebel": {"name": "Nebel", "grau": .55, "regen": 0.0, "nebel": .8}}
const TAUBEN: Array[Vector3] = [Vector3(20, 0, 20), Vector3(84, 0, 84), Vector3(-44, 0, -44), Vector3(148, 0, -20), Vector3(-140, 0, -140), Vector3(52, 0, -108), Vector3(-12, 0, -108), Vector3(116, 0, 116), Vector3(-76, 0, 116), Vector3(180, 0, 60),
	Vector3(-172, 0, 84), Vector3(20, 0, 148), Vector3(84, 0, -172), Vector3(-108, 0, 20), Vector3(148, 0, 84), Vector3(-44, 0, 52), Vector3(52, 0, -44), Vector3(180, 0, -140), Vector3(-172, 0, -76), Vector3(-12, 0, 180)]
const TEILE := {
	"motor": {"name": "Motor", "text": "Schneller und spritziger", "max": 3, "preis": 1400, "k": "schrott"}, "reifen": {"name": "Reifen", "text": "Mehr Haftung, auch im Regen", "max": 3, "preis": 700, "k": "polster"},
	"panzer": {"name": "Panzerung", "text": "Hält mehr aus", "max": 3, "preis": 1600, "k": "stahl"}, "nitro": {"name": "Nitro", "text": "Umschalt oder Blitz-Knopf: kurzer Schub", "max": 1, "preis": 3200, "k": "granate"}, "neon": {"name": "Unterbodenlicht", "text": "Bringt nichts. Sieht großartig aus", "max": 5, "preis": 500, "k": "neon_cyan"}}
const NEON: Array[String] = ["", "ff2f92", "12c8ff", "3dffb0", "ffc533", "b06bff"]
## Kleine Geschichten: wer, wo, Schritte. e = Ereignis, n = Anzahl, geh = Ort, bring = Gegenstand
const GESCH := {
	"hilde": {"wer": "Tante Hilde", "ort": Vector2i(1, -1), "ruhm": 40, "look": {"shirt": "8b5fbf", "pants": "4b4038", "hair": "c9ced4", "frisur": 1, "extra": "brille"}, "s": [
		{"sag": "Mein Kater Baron ist weg! Zuletzt saß er auf einem Dach im Kiez und hat gelacht.", "z": "Finde Baron: Schau an der markierten Stelle nach", "geh": Vector3(-44, 25, 20)},
		{"sag": "Nur ein Zettel: „Haben Kater. Wollen Döner.“ Wer entführt denn für Döner? Bring zwei!", "z": "Bring Tante Hilde zwei Döner", "bring": "doener", "n": 2},
		{"sag": "Der Kater war die ganze Zeit in der Dönerbude. Er arbeitet da jetzt. Hier, für dich, mein Schatz.", "geld": 1800, "ruhm": 150}]},
	"kevin": {"wer": "Kevin Klickgeil", "ort": Vector2i(1, 2), "ruhm": 250, "look": {"shirt": "12c8ff", "pants": "f7f5ee", "hair": "ff6a2b", "frisur": 2}, "s": [
		{"sag": "Digga, ich film dich! Drei fette Sprünge mit dem Auto und wir gehen beide durch die Decke!", "z": "Mach drei Sprünge mit einem Fahrzeug", "e": "sprung", "n": 3},
		{"sag": "Kommentar unter dem Video: „Langweilig, wo Explosion?“ Du weißt, was du zu tun hast.", "z": "Spreng etwas mit Dynamit in die Luft", "e": "knall", "n": 2},
		{"sag": "Jetzt das Finale: quer durch die Stadt driften. Fünfmal, richtig lang!", "z": "Fünf lange Drifts", "e": "drift", "n": 5},
		{"sag": "Zwei Millionen Aufrufe! Ich hab dich markiert. Und meine Mutter auch, aus Versehen.", "geld": 2500, "ruhm": 900}]},
	"egon": {"wer": "Taubenvater Egon", "ort": Vector2i(-3, 0), "ruhm": 100, "look": {"shirt": "7a8a5a", "pants": "4b4038", "hat": "6b5a3a", "extra": "bart", "hair": "c9ced4"}, "s": [
		{"sag": "Psst! Die goldenen Tauben sind echt. Zwanzig Stück. Sie sitzen ganz oben auf den Dächern. Fang fünf, dann reden wir.", "z": "Fang fünf goldene Tauben (auf Dächern, sie glitzern)", "e": "taube", "n": 5},
		{"sag": "Wunderschön! Sie bringen Glück. Und jetzt weiß ich, wer sie gezüchtet hat: Doktor Schnösel. Fünf weitere, bitte.", "z": "Fang noch fünf goldene Tauben", "e": "taube", "n": 5},
		{"sag": "Du hast ein Herz für Vögel. Nimm das hier, das hat mir mal eine Taube gebracht.", "geld": 6000, "ruhm": 500, "gib": {"goldbarren": 3}}]},
	"roland": {"wer": "Rohrleger Roland", "ort": Vector2i(2, 0), "ruhm": 400, "look": {"shirt": "2a73c4", "pants": "2a73c4", "hat": "d8432f", "extra": "bart", "hair": "2c2320"}, "s": [
		{"sag": "Nachts singt da unten im Kanal jemand. Ich geh da nicht mehr runter. Schau du mal nach!", "z": "Steig in den Kanal und such den Sänger", "geh": Vector3(-20, 17, 37.5)},
		{"sag": "Ein Radio? Mit einem Geist? Schalt vier von denen aus, die da oben an meiner Rohrzange interessiert sind.", "z": "Vertreibe die Bande", "jagd": 4},
		{"sag": "Das Radio lass ich an. Man gewöhnt sich dran. Hier ist dein Geld, und ein Bohrhammer.", "geld": 3500, "ruhm": 300, "gib": {"bohrhammer": 1}}]}}
var game: Main
var wetter := "klar"
var grau := 0.0
var regen := 0.0
var nebel := 0.0
var nass := 0.0
var _w_t := 160.0
var _blitz := -1.0
var _hell := 0.0
var _rm: MeshInstance3D
var _rmat := ShaderMaterial.new()
var _t := 0.0
var _ton := 0.0
# Abwurf
var kiste: Dictionary = {}
var _k_t := 220.0
var _kn: MeshInstance3D = null
# Zufallsereignisse
var _e_t := 100.0
var ereignis: Dictionary = {}
# Tauben und Geschichten
var tauben: Dictionary = {}
var _tn: Dictionary = {}
var stand: Dictionary = {}          # Kennung -> [Schritt, Zähler]; Schritt = Länge: fertig
var _nn: Dictionary = {}
var _aus: Dictionary = {}          # Aussehen

func _ready() -> void:
	for k: String in GESCH: _aus[k] = {"skin": "f2c9a0", "hair": "2c2320", "hat": "", "frisur": 0, "extra": ""}; _aus[k].merge(GESCH[k].look, true)
	_rmat.shader = load("res://shaders/regen.gdshader"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 900:
		var s := Vector3(r.randf(), r.randf(), 0); var c := Color(1, 1, i / 900.0, r.randf()); var d := Vector3(.012, 0, 0) if i % 2 else Vector3(0, 0, .012); var l := Vector3(0, r.randf_range(.35, .7), 0)
		for p: Vector3 in [-d, d, d + l, -d, d + l, -d + l]: st.set_normal(s); st.set_color(c); st.add_vertex(p)
	_rm = MeshInstance3D.new(); _rm.mesh = st.commit(); _rm.material_override = _rmat; _rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _rm.extra_cull_margin = 100; _rm.visible = false; add_child(_rm)
	Bus.quest_event.connect(_quest)

func _process(dt: float) -> void:
	if not game.laeuft(): return
	_wetter(dt); _t -= dt
	if kiste.size(): _kiste(dt)
	if ereignis.size() and ereignis.k == "dieb": _dieb(dt)
	if _t > 0: return
	_t = .3; _tauben(); _leute()
	var ruhig: bool = game.zeile() == "" and game.police.stars == 0 and game.story.idx > 5 and game.player.pos().y > 22
	if kiste.is_empty():
		_k_t -= .3 if ruhig else .06
		if _k_t < 0 and ruhig: _k_t = randf_range(260, 420); _kiste_los()
	if ereignis.size(): _ereignis_lauf()
	elif ruhig:
		_e_t -= .3
		if _e_t < 0: _e_t = randf_range(90, 170); _zufall()

# ---------- Wetter ----------
func sofort(k: String) -> void:
	if WETTER.has(k): wetter = k; _w_t = 600; grau = WETTER[k].grau; regen = WETTER[k].regen; nebel = WETTER[k].nebel
func setze(k: String) -> void: wetter = k; _w_t = randf_range(150, 300); if k != "klar": game.hud.plus(WETTER[k].name, Color("a8c8e8"))
func _wetter(dt: float) -> void:
	_w_t -= dt
	if _w_t < 0: setze({"klar": ["wolken", "wolken", "nebel", "regen"], "wolken": ["klar", "regen", "gewitter", "klar"], "regen": ["klar", "wolken", "gewitter"], "gewitter": ["regen", "wolken"], "nebel": ["klar", "wolken"]}[wetter].pick_random())
	var z: Dictionary = WETTER[wetter]; var k := dt * .07; grau = move_toward(grau, z.grau, k); regen = move_toward(regen, z.regen, k); nebel = move_toward(nebel, z.nebel, k); nass = move_toward(nass, 1.0 if regen > .2 else 0.0, dt * (.1 if regen > .2 else .015))
	var c := game.player.cam.global_position; var drin := game.world.light_at(c).x < .75 and not Vehicle.draussen(c); _rm.visible = regen > .03 and not drin
	if _rm.visible: _rm.global_position = c; _rmat.set_shader_parameter("stark", regen * (.45 if game.touch.on else 1.0)); _rmat.set_shader_parameter("ort", c)
	if regen > .05:
		_ton -= dt
		if _ton < 0: _ton = 1.7; Sfx.play("regen", regen * (.3 if drin else .75), randf_range(.95, 1.05))
	_hell = maxf(0, _hell - dt * 3.5); game.sky.grau = grau; game.sky.nebel = nebel; game.sky.blitz = _hell
	if wetter == "gewitter" and regen > .7:
		_blitz -= dt
		if _blitz < 0: _blitz = randf_range(9, 22); _hell = 1.0; get_tree().create_timer(randf_range(.4, 1.6)).timeout.connect(func() -> void: Sfx.play("bumm", .35, randf_range(.5, .7)))
	elif _blitz < 0: _blitz = 4
## Haftung der Reifen
func haftung() -> float: return 1.0 - nass * .42

# ---------- Abwurf ----------
func _kiste_los() -> void:
	var pp := game.player.pos()
	for i in 30:
		var k := Karte.bei(pp) + Vector2i(randi_range(-4, 4), randi_range(-4, 4)); if not Karte.stadt(k): continue
		var p := Vector3(k.x * 32 + 5, Karte.Y, k.y * 32 + 5); if p.distance_to(pp) < 60 or p.distance_to(pp) > 150: continue
		kiste = {"pos": p, "y": 78.0, "leute": [], "zeit": 130.0}; Sfx.play("rotor", .6); Bus.toast.emit("Ein Flugzeug hat eine Kiste verloren. Hol sie, bevor es andere tun!", "kiste"); return
func _kiste(dt: float) -> void:
	kiste.zeit -= dt; kiste.y = maxf(Karte.Y, kiste.y - dt * 4.5); var pp := game.player.pos(); var p := Vector3(kiste.pos.x, kiste.y, kiste.pos.z); var nah := pp.distance_to(p) < 110
	if nah and _kn == null: _kn = Toon.node([["r", Vector3(0, .5, 0), Vector3(1.3, 1, 1.3), "d8a12a", Vector3.ZERO, false, .06], ["b", Vector3(0, .5, 0), Vector3(1.36, .2, 1.36), "2b3038"], ["b", Vector3(0, .5, 0), Vector3(.2, 1.04, 1.36), "2b3038"], ["e", Vector3(0, 4.6, 0), Vector3(4.6, 2, 4.6), "e8552d"], ["b", Vector3(-.9, 2.6, 0), Vector3(.03, 3.4, .03), "f4f4f0", Vector3(0, 0, 26)], ["b", Vector3(.9, 2.6, 0), Vector3(.03, 3.4, .03), "f4f4f0", Vector3(0, 0, -26)]], Toon.mat(), self)
	if _kn: _kn.position = p; _kn.rotation.y += dt * .3
	if kiste.y <= Karte.Y + .1 and _kn and not kiste.has("unten"): kiste["unten"] = true; _kn.mesh = Toon.mesh([["r", Vector3(0, .5, 0), Vector3(1.3, 1, 1.3), "d8a12a", Vector3.ZERO, false, .06], ["b", Vector3(0, .5, 0), Vector3(1.36, .2, 1.36), "2b3038"], ["b", Vector3(0, .5, 0), Vector3(.2, 1.04, 1.36), "2b3038"]]); Sfx.at("rums", p, 1)
	if kiste.leute.is_empty() and pp.distance_to(kiste.pos) < 50 and game.world.is_loaded(floori(kiste.pos.x), floori(kiste.pos.z)) and game.krieg.feinde().size(): kiste.leute = game.krieg._truppe(game.krieg.feinde().pick_random(), kiste.pos, 3, 7, 15)
	if kiste.has("unten") and pp.distance_to(p) < 2.6:
		var g: Array = [["sturmgewehr", 1], ["granate", 4], ["rakete", 3], ["dynamit", 5], ["weste", 2], ["schmuck", 3], ["goldbarren", 2], ["munition", 120], ["beutesack", 1]]; g.shuffle(); for i in 3: game.fx.drop(p + Vector3(randf_range(-.6, .6), 1.2, randf_range(-.6, .6)), DB.id(g[i][0]), g[i][1])
		game.earn(randi_range(400, 1500), "Verlorene Kiste"); game.fx.confetti(p); game.reich.ruhm(50, "Schneller als alle"); Bus.quest_event.emit("kiste", 1); _kiste_weg()
	elif kiste.zeit < 0: Bus.toast.emit("Jemand anders hat die Kiste", "kiste"); _kiste_weg()
func _kiste_weg() -> void: kiste = {}; if _kn: _kn.queue_free(); _kn = null

# ---------- Zufall ----------
func _platz(a: float, b: float) -> Vector3:
	var pp := game.player.pos()
	for i in 20:
		var w := randf() * TAU; var q := pp + Vector3(cos(w), 0, sin(w)) * randf_range(a, b); var k := Karte.bei(q); q = Vector3(k.x * 32 + 9.5, Karte.Y, clampf(q.z, k.y * 32 + 11, k.y * 32 + 30))
		if Karte.stadt(k) and q.distance_to(pp) > a * .7 and not game.world.box_hits(q, Person.HW, Person.H) and game.world.solid(floori(q.x), 24, floori(q.z)): return q
	return Vector3.INF
func _zufall(was := "") -> void:
	var k: String = was if was != "" else ["dieb", "schiesserei", "konzert", "fluchtauto"].pick_random(); var p := _platz(18, 34)
	if p == Vector3.INF: return
	match k:
		"dieb":
			var o := Person.make(game, p, People.NAMES.pick_random()); o.job = "stehen"; game.people.add_child(o); o.sagt("Haltet den Dieb! Meine Handtasche!", 7)
			var d := Person.make(game, p + Vector3(.8, 0, 1.4), "Langfinger", {"shirt": "24272e", "pants": "4b4038", "hat": "24272e", "extra": "maske"}); d.job = "gehen"; d.angst = 60; d.hp = 30; game.people.add_child(d); ereignis = {"k": k, "opfer": o, "dieb": d, "zeit": 45.0}
		"schiesserei":
			var f := game.krieg.feinde(); if f.size() < 2: return
			f.shuffle(); var a := game.krieg._truppe(f[0], p, 3, 1, 5); var b := game.krieg._truppe(f[1], p + Vector3(0, 0, 14), 3, 1, 5)
			for m: Person in a: if b.size(): m.feind = b.pick_random(); m.wut = 0
			for m: Person in b: if a.size(): m.feind = a.pick_random(); m.wut = 0
			ereignis = {"k": k, "a": a, "b": b, "zeit": 40.0}; Bus.toast.emit("%s gegen %s, mitten auf der Straße!" % [Gangs.WER[f[0]].name, Gangs.WER[f[1]].name], "pistole")
		"konzert":
			var l: Array = []
			for i in 7:
				var q := p + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)); if game.world.box_hits(q, Person.HW, Person.H): continue
				var m := Person.make(game, q, People.NAMES.pick_random(), {"shirt": "ff2f92"} if i == 0 else {}); m.job = "tanz"; game.people.add_child(m); l.append(m)
			if l.size(): l[0].sagt("Und jetzt alle!", 6)
			ereignis = {"k": k, "leute": l, "pos": p, "zeit": 60.0, "tanz": 0.0}
		"fluchtauto":
			game.traffic._spawn(game.player.pos()); var c: Variant = null
			for v: Vehicle in game.traffic.cars(): if v.ai and not v.cop and not v.race and v.kind != "motorrad": c = v
			if c == null: return
			c._panik = 60; c.set_meta("flucht", true); ereignis = {"k": k, "auto": c, "zeit": 70.0}; Bus.toast.emit("Bankräuber auf der Flucht! Stopp den Wagen, dann gehört die Beute dir", "bargeld")
func _dieb(_dt: float) -> void:
	var d: Variant = ereignis.dieb; if is_instance_valid(d) and d.tot < 0: d.angst = 20
func _ereignis_lauf() -> void:
	var e := ereignis; e.zeit -= .3; var pp := game.player.pos()
	match e.k:
		"dieb":
			if not is_instance_valid(e.dieb) or e.dieb.tot >= 0:
				if is_instance_valid(e.opfer) and e.has("dieb"): e.opfer.sagt("Mein Held! Hier, nimm!", 5); game.earn(180, "Handtasche gerettet"); game.reich.ruhm(35, "Held des Tages"); Bus.quest_event.emit("held", 1)
				ereignis = {}
		"schiesserei":
			for q: Array in [[e.a, e.b], [e.b, e.a]]: for m: Variant in q[0]: if is_instance_valid(m) and m.tot < 0 and m.feind == null and m.wut <= 0: var r: Array = q[1].filter(func(x: Variant) -> bool: return is_instance_valid(x) and x.tot < 0); if r.size(): m.feind = r.pick_random()
		"konzert":
			if pp.distance_to(e.pos) < 6 and game.player.riding == null: e.tanz += .3; if e.tanz > 5 and not e.has("gut"): e["gut"] = true; game.reich.ruhm(45, "Die Menge tobt"); Sfx.play("menge"); game.fx.confetti(e.pos)
		"fluchtauto":
			if not is_instance_valid(e.auto): ereignis = {}; return
			e.auto._panik = 20
			if e.auto.hp < Vehicle.KINDS[e.auto.kind].hp * .55 or e.auto.rider: game.fx.drop(e.auto.body.pos + Vector3(0, 1.6, 0), DB.id("beutesack"), 1); game.fx.geld(e.auto.body.pos + Vector3(0, 1.4, 0), 700, 8); game.reich.ruhm(40, "Beute umgeleitet"); Bus.quest_event.emit("fluchtauto", 1); ereignis = {}; return
	if e.zeit < 0:
		if e.k == "konzert": for m: Variant in e.leute: if is_instance_valid(m): m.job = "gehen"
		ereignis = {}

# ---------- Tauben ----------
func _tauben() -> void:
	var pp := game.player.pos()
	for i in TAUBEN.size():
		if tauben.has(i): continue
		var t := TAUBEN[i]; var d := Vector2(t.x - pp.x, t.z - pp.z).length()
		if d > 80:
			if _tn.has(i): _tn[i].queue_free(); _tn.erase(i)
			continue
		if not game.world.is_loaded(floori(t.x), floori(t.z)): continue
		var y := game.world.top_y(floori(t.x), floori(t.z)) + 1.0
		if not _tn.has(i): _tn[i] = Toon.node([["e", Vector3(0, .28, 0), Vector3(.34, .34, .56), "ffd35a", Vector3.ZERO, true], ["e", Vector3(0, .56, -.2), Vector3(.22, .22, .22), "ffe08a", Vector3.ZERO, true], ["b", Vector3(0, .55, -.34), Vector3(.05, .05, .1), "ff8a1f"], ["b", Vector3(0, .34, .34), Vector3(.2, .05, .26), "ffc533", Vector3(18, 0, 0), true]], Toon.mat(), self)
		var n: MeshInstance3D = _tn[i]; n.position = Vector3(t.x + .5, y, t.z + .5); n.rotation.y = Time.get_ticks_msec() * .001 + i
		if randf() < .3: game.fx.teil(n.position + Vector3(randf_range(-.4, .4), randf_range(.2, 1), randf_range(-.4, .4)), Vector3(0, .6, 0), .07, Color("ffe08a"), .9, 0)
		if n.position.distance_to(pp) < 2.2:
			tauben[i] = true; _tn.erase(i); n.queue_free(); Sfx.play("hallo", .8, 1.8); game.fx.confetti(n.position); game.earn(300, "Goldene Taube"); game.reich.ruhm(100, "Goldene Taube %d von %d" % [tauben.size(), TAUBEN.size()]); Bus.quest_event.emit("taube", 1)
			if tauben.size() == TAUBEN.size(): game.earn(50000, "Alle goldenen Tauben"); game.hud.kapitel("Taubenkönig", "Alle zwanzig gefunden")

# ---------- Kleine Geschichten ----------
func schritt(k: String) -> Dictionary: var s: Array = stand.get(k, [-1, 0]); return GESCH[k].s[s[0]] if s[0] >= 0 and s[0] < GESCH[k].s.size() else {}
func fertig(k: String) -> bool: return stand.has(k) and stand[k][0] >= GESCH[k].s.size()
func ort(k: String) -> Vector3: var o: Vector2i = GESCH[k].ort; return Vector3(o.x * 32 + 10.6, Karte.Y, o.y * 32 + 21.5)
func _leute() -> void:
	var pp := game.player.pos()
	for k: String in GESCH:
		var n: Variant = _nn.get(k)
		if n != null and (not is_instance_valid(n) or n.is_queued_for_deletion() or n.tot >= 0): _nn.erase(k); n = null
		var d := ort(k).distance_to(pp); var soll: bool = d < 60 and not fertig(k) and game.reich.follower >= GESCH[k].ruhm and game.story.idx > 5
		if n and not soll: n.queue_free(); _nn.erase(k)
		elif n == null and soll and game.world.is_loaded(floori(ort(k).x), floori(ort(k).z)):
			var at := ort(k); for i in 12: if game.world.box_hits(at, Person.HW, Person.H): at = ort(k) + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-6, 6))
			var m := Person.make(game, at, GESCH[k].wer, _aus[k]); m.job = "stehen"; m.hp = 9999; m.set_meta("gesch", k); game.people.add_child(m); _nn[k] = m
		elif n and d < 14 and n._bubble_t <= 0 and not stand.has(k): n.sagt("Hey, du! Hast du kurz Zeit?", 4)
		var s := schritt(k)
		if s.has("geh") and pp.distance_to(s.geh) < 5: _weiter(k)
		if s.has("jagd") and stand[k].size() > 2 and stand[k][2].size() and stand[k][2].all(func(m: Variant) -> bool: return not is_instance_valid(m) or m.tot >= 0): stand[k] = [stand[k][0], 0]; _weiter(k)
func reden(p: Person) -> void:
	var k: String = p.get_meta("gesch")
	if not stand.has(k): stand[k] = [0, 0]; _sag(k); return
	var s := schritt(k)
	if s.has("bring") and game.player.inv.count(DB.id(s.bring)) >= int(s.n): game.player.inv.take(DB.id(s.bring), s.n); _weiter(k); return
	Bus.say.emit(p.who, s.get("sag", "Danke nochmal!"), p.look)
func _sag(k: String) -> void:
	var s := schritt(k); Bus.say.emit(GESCH[k].wer, s.sag, _aus[k])
	if s.has("jagd"): stand[k] = [stand[k][0], 0, game.krieg._truppe("hafen" if game.krieg.feinde().is_empty() else game.krieg.feinde().pick_random(), game.player.pos() if game.player.pos().y > 22 else ort(k), s.jagd, 10, 18)]
	if s.has("geld"): game.earn(s.geld, GESCH[k].wer); game.reich.ruhm(s.ruhm, ""); for g: String in s.get("gib", {}): game.give(DB.id(g), s.gib[g])
	if s.has("geld"): stand[k][0] += 1; Sfx.play("auftrag"); Bus.quest_event.emit("geschichte", 1); game.post(GESCH[k].wer, "Es gibt noch gute Menschen in dieser Stadt. Also, einen.")
func _weiter(k: String) -> void: stand[k] = [stand[k][0] + 1, 0]; Sfx.play("plopp"); _sag(k)
func _quest(e: String, n: int) -> void:
	for k: String in stand:
		var s := schritt(k); if s.get("e", "") != e: continue
		stand[k][1] += n
		if stand[k][1] >= int(s.n): _weiter(k)
		else: game.hud.plus("%s: %d von %d" % [GESCH[k].wer, stand[k][1], s.n], UI.YELLOW)

# ---------- Tuning ----------
static func t(v: Vehicle, k: String) -> int: return int(v.rec.get("tuning", {}).get(k, 0))
func preis(v: Vehicle, k: String) -> int: return int(TEILE[k].preis * (1 + t(v, k)) if k != "neon" else TEILE[k].preis)
func kann() -> bool: var v := game.player.riding; return v != null and not v.fliegt() and v.rec.size() > 0 and (v.body.pos.distance_to(Karte.WERKSTATT) < 26 or game.crew.hat("fahrer"))
func tunen(k: String) -> void:
	var v := game.player.riding; if not kann() or k != "neon" and t(v, k) >= int(TEILE[k].max) or not game.zahle(preis(v, k), TEILE[k].name): return
	var d: Dictionary = v.rec.get_or_add("tuning", {}); d[k] = (t(v, k) + 1) % (int(TEILE[k].max) + 1) if k == "neon" else t(v, k) + 1
	if k == "panzer": v.hp = v.maxhp()
	v.neonlicht(); Sfx.play("fertig"); Bus.quest_event.emit("tuning", 1)

func marken() -> Array:
	var o: Array = []; var c := Color("8fe0a4")
	if kiste.size(): o.append([Vector3(kiste.pos.x, kiste.y + 2, kiste.pos.z), Color("ffd35a")])
	match ereignis.get("k", ""):
		"dieb": if is_instance_valid(ereignis.dieb): o.append([ereignis.dieb.body.pos + Vector3(0, 2.3, 0), c])
		"fluchtauto": if is_instance_valid(ereignis.auto): o.append([ereignis.auto.body.pos + Vector3(0, 2.4, 0), c])
	for k: String in stand:
		var s := schritt(k)
		if s.has("geh"): o.append([s.geh + Vector3(0, 1.8, 0), c])
		elif s.has("bring") and game.player.inv.count(DB.id(s.bring)) >= int(s.n): o.append([ort(k) + Vector3(0, 2.4, 0), c])
	return o
func zeile() -> String:
	for k: String in stand:
		var s := schritt(k); if s.has("z"): return str(s.z) + (": %d von %d" % [stand[k][1], s.n] if s.has("e") else "")
	return ""
func offene() -> Array: return GESCH.keys().filter(func(k: String) -> bool: return not stand.has(k) and game.reich.follower >= GESCH[k].ruhm and game.story.idx > 5)
func save() -> Dictionary:
	var s := {}
	for k: String in stand: s[k] = [stand[k][0], stand[k][1]]
	return {"w": wetter, "t": tauben, "s": s}
func laden(d: Dictionary) -> void: wetter = d.w; tauben = d.t; stand = d.s; for k: String in stand: if schritt(k).has("jagd"): stand[k] = [stand[k][0] + 1, 0]; _sag.call_deferred(k)
