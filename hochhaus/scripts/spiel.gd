class_name Spiel
extends Node3D
## Rohbau Hochhaus: Fundstücke mit dem Kran stapeln, Nachbarn glücklich machen, den Abend überstehen
const TAGE := [
	{"n": 3, "art": "wind", "k": 1.1, "zeit": 11.0, "name": "Eine steife Brise"},
	{"n": 3, "art": "party", "k": 1.5, "zeit": 12.0, "name": "Hausparty"},
	{"n": 4, "art": "beben", "k": 1.7, "zeit": 9.0, "name": "Ein kleines Erdbeben"},
	{"n": 4, "art": "wind", "k": 1.45, "zeit": 15.0, "name": "Herbststurm"}]
const PREIS := {"beton": 80, "seil": 120, "pfeiler": 60}
const RAND := 7.3
static var nochmal := false
var b := Buehne.new()
var cam := Camera3D.new()
var hud := Hud.new()
var info := {}
var stand := "titel"              # titel, wahl, haken, abend, bilanz
var tag := 1
var geld := 240
var rest := 3
var teile: Array[Teil] = []
var last: Teil
var soll := 0.0                   # gewünschter Winkel der Last
var zeig := Vector2(8, 12)        # wohin die Last soll
var kran := Vector2(8, 16)        # Haken
var kran_v := Vector2.ZERO
var angebot: Array[String] = []
var beutel: Array[String] = []
var gesehen := {}                 # schon gebaute Teile, danach kommen Cousins
var kontakte: Array = []          # {a, b (null = Platte), p}
var fugen: Array = []             # Beton: {a, b, j, n, pa, pb}
var taue: Array = []              # {t, lokal, anker, n}
var werkzeug := ""
var hoehe := 0.0
var bestes := 0.0
var rekord := 0.0
var ab := {}                      # laufender Abend
var ab_t := 0.0
var bericht := {}
var nacht := 0.0
var sturm := 0.0
var t := 0.0
var geschafft := false
var dreh := .32
var dreh_soll := .32
var _nick := .1
var _finger := {}
var _weg := 0.0
var _takt := 0.0
var _blick := Vector3(0, 6, 0)
var _hoch := 15.0
var _ruck := 0.0
var _werte := 0.0
var _lupe := 0.0
var abgestuerzt := 0
var tipps := {}

func _ready() -> void:
	_browser(); add_child(b); add_child(cam); cam.fov = 26; cam.far = 260; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6ab8d0"); e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(420, 130); q.mesh = qm; q.material_override = b.himmel; q.position.z = -240; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cam.add_child(q); q.sorting_offset = -100
	var cl := CanvasLayer.new(); add_child(cl); hud.g = self; cl.add_child(hud)
	var f := ConfigFile.new(); if f.load("user://stand.cfg") == OK: rekord = f.get_value("s", "rekord", 0.0)
	get_window().size_changed.connect(_fit); _fit()
	if nochmal: starte()
	else:
		for x in [["ubahn", 0, 1.36, 0], ["buch", -1.9, 4.32, 0], ["baecker", 2.1, 4.12, 0], ["oma", -1.7, 7.3, 0], ["probe", 2.3, 6.8, .0], ["halle", -.3, 10.6, 0], ["kirche", 1.1, 15.6, 0]]: var y := _neu(x[0]); y.position = Vector3(x[1], x[2], 0); y.freeze = true; y.zustand = "drin"; y.einziehen(); y.im_haus = true
		teile[-2].rotation.z = .07; teile[-1].rotation.z = -.16; teile[-1].position.y = 14.75; hoehe = 17

func _browser() -> void:
	if OS.has_feature("web"):
		var j: Variant = JavaScriptBridge.eval("window.rohbau ? JSON.stringify(window.rohbau.info()) : ''", true)
		if j is String and j != "": var d: Variant = JSON.parse_string(j); if d is Dictionary: info = d
	if "--touch" in OS.get_cmdline_user_args(): info = {"coarse": true, "dpr": 1.0}
func _fit() -> void:
	_browser(); var w := get_window(); var px := Vector2(w.size); var css := px / float(info.get("dpr", 1.0)); var m := minf(css.x, css.y)
	var k := clampf(430.0 / m, .55, 1.4) if m < 620 else clampf(760.0 / m, .6, 1.2)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS; w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND; w.content_scale_size = Vector2i(css * k); hud.safe_k = k
	var mp := px.x * px.y / 1e6; get_viewport().scaling_3d_scale = clampf(sqrt((1.6 if info.get("coarse", false) else 3.2) / mp) * [1.0, 1.0, .8, .65][stufe], .4, 1.0)
	b.sonne.shadow_enabled = stufe < 1; get_viewport().msaa_3d = Viewport.MSAA_2X if stufe < 2 else Viewport.MSAA_DISABLED
func hand() -> bool: return info.get("coarse", false)

# ---------- Ablauf ----------
func starte() -> void:
	for x in teile: x.queue_free()
	teile.clear(); nochmal = true; beutel.assign(Teile.alle()); hoehe = 0; Sfx.song("bau"); _tag()
func heute() -> Dictionary:
	if tag <= TAGE.size(): return TAGE[tag - 1]
	var d: Dictionary = TAGE[[0, 2, 1][tag % 3]].duplicate(); d.k = 1.5 + (tag - 4) * .25; d.n = 4; return d
func _tag() -> void: rest = heute().n; _wahl(); hud.sage("Tag %d. Der Lieferwagen ist da!" % tag); Sfx.play("hupe")
func _wahl() -> void:
	stand = "wahl"; angebot.clear(); werkzeug = ""
	if rest <= 0: hud.karten([]); return
	if beutel.size() < 3: beutel.append_array(Teile.alle().filter(func(x: String) -> bool: return not beutel.has(x)))
	if tag == 1 and rest == heute().n: angebot.assign(["ubahn", "buch", "bad"])
	else:
		var a := beutel.duplicate(); a.shuffle(); angebot.assign(a.slice(0, 3))
	hud.karten(angebot)
func _neu(id: String) -> Teil:
	var x := Teil.new(id, b.haus); add_child(x); teile.append(x); x.knall.connect(_knall); return x
func nimm(id: String) -> void:
	if stand != "wahl": return
	var x := _neu(id); x.position = Vector3(9.5, hoehe + 9, 0); x.reset_physics_interpolation()
	if id == "pfeiler": geld -= PREIS.pfeiler
	else: beutel.erase(id); rest -= 1; if gesehen.has(id): x.name_z = "Cousin"
	gesehen[id] = true; _an_haken(x); zeig = Vector2(3.5, hoehe + 5)
	if id != "pfeiler": Sfx.play("hupe", -6)
	if not tipps.has("last"): tipps.last = 1; hud.sage("Zieh die Last mit dem Finger übers Haus" if hand() else "Die Last folgt der Maus. Klick lässt los")
func _an_haken(x: Teil) -> void:
	schau = 0; last = x; x.zustand = "haken"; x.freeze = false; x.sleeping = false; x.linear_damp = .0; soll = snappedf(x.neigung(), PI / 12); stand = "haken"; werkzeug = ""; Sfx.play("haken")
	kran = Vector2(x.position.x, x.position.y + _halb(x) + 2.0); zeig = Vector2(x.position.x, x.position.y); kran_v = Vector2.ZERO
func greife(x: Teil) -> void:
	for f: Dictionary in fugen.duplicate(): if f.a == x or f.b == x: _fuge_weg(f, false)
	for s: Dictionary in taue.duplicate(): if s.t == x: _tau_weg(s)
	_an_haken(x); zeig.y += 1.2
func los() -> void:
	if not last: return
	last.zustand = "drin" if last.wer else "frei"; last.linear_damp = .05; last.ruhe = 0; last.can_sleep = true; last = null; Sfx.play("los")
	stand = "wahl"
	if angebot.is_empty() or rest <= 0 or not beutel.has(angebot[0]) or angebot.any(func(k: String) -> bool: return not beutel.has(k)): _wahl()
func drehe(s: float) -> void: soll = wrapf(soll + s * PI / 12, -PI, PI); Sfx.play("klick")
func feierabend() -> void:
	if stand != "wahl" or teile.is_empty(): return
	stand = "abend"; werkzeug = ""; ab = heute(); ab_t = -3.0; abgestuerzt = 0; bericht = {"vor": hoehe}; hud.karten([]); hud.sage(ab.name + "!"); Sfx.song("sturm"); Sfx.loop("wind", ab.art == "wind", -8)
	for x in teile: x.sleeping = false
func _bilanz() -> void:
	stand = "bilanz"; hud.bilanz_t = 0; Sfx.loop("wind", false); Sfx.song("bau"); b.platte.position = Vector3.ZERO; _pruefe()
	var miete := 0; var froh := 0; var sauer := 0; var n := 0
	for x in teile:
		if not x.wer: continue
		if not x.im_haus: continue
		n += 1; miete += 15 * maxi(0, 1 + x.punkte)
		if x.punkte > 0: froh += 1; x.wer.jubel = 3
		elif x.punkte < 0: sauer += 1
	var hb := int(hoehe) * 8; geld += miete + hb; bestes = maxf(bestes, hoehe); bericht.merge({"nach": hoehe, "miete": miete, "bonus": hb, "froh": froh, "sauer": sauer, "leute": n, "weg": abgestuerzt, "neu": hoehe > rekord}, true)
	if hoehe > rekord: rekord = hoehe; var f := ConfigFile.new(); f.set_value("s", "rekord", rekord); f.save("user://stand.cfg")
	if hoehe >= Buehne.ZIEL and not geschafft: geschafft = true; bericht.sieg = true; Sfx.play("sieg")
	else: Sfx.play("kasse" if hoehe > bericht.vor * .7 else "pech")
	for q in b.gaffer: q.jubel = 4
func weiter() -> void: tag += 1; _tag()

# ---------- Werkzeuge ----------
func waehle(w: String) -> void:
	Sfx.play("klick")
	if werkzeug == w: werkzeug = ""; return
	if geld < PREIS[w]: hud.sage("Dafür fehlt dir das Geld"); return
	if w == "pfeiler":
		if stand == "wahl": nimm("pfeiler")
	else: werkzeug = w; hud.sage("Tipp auf eine Fuge" if w == "beton" else "Tipp auf die Seite eines Teils")
func fugen_frei() -> Array: return kontakte.filter(func(k: Dictionary) -> bool: return k.a.zustand != "haken" and (k.b == null or k.b.zustand != "haken") and not fugen.any(func(f: Dictionary) -> bool: return (f.a == k.a and f.b == k.b) or (f.a == k.b and f.b == k.a)))
func betoniere(k: Dictionary) -> void:
	var p := Vector3(k.p.x, k.p.y, 0); var j := Generic6DOFJoint3D.new(); add_child(j); j.global_position = p; j.node_a = k.a.get_path(); j.node_b = (k.b if k.b else b.platte).get_path(); j.exclude_nodes_from_collision = false
	var n := MeshInstance3D.new(); var q := Bau.new(); var r := RandomNumberGenerator.new()
	for i in 7: q.ball(Vector3(r.randf_range(-.4, .4), r.randf_range(-.1, .1), 1.9 + r.randf_range(-.1, .2)), Vector3.ONE * r.randf_range(.16, .27), Color("c4c7c9"), 8)
	n.mesh = q.mesh(); n.material_override = b.haus; k.a.add_child(n); n.global_position = p; n.rotation.z = -k.a.rotation.z
	var o: Node3D = k.b if k.b else b.platte; fugen.append({"a": k.a, "b": k.b, "j": j, "n": n, "pa": k.a.to_local(p), "pb": o.to_local(p), "w": k.a.rotation.z - o.rotation.z}); geld -= PREIS.beton; werkzeug = ""; Sfx.play("beton"); hud.stern(p)
func _fuge_weg(f: Dictionary, laut := true) -> void: f.j.queue_free(); f.n.queue_free(); fugen.erase(f); if laut: Sfx.play("riss"); hud.sage("Der Beton ist gerissen!")
func spanne(x: Teil, p: Vector2) -> void:
	var s := signf(p.x - x.position.x); if s == 0: s = 1
	var v := Vector2.ZERO; var g := -INF
	for e in x.umriss(): var w: float = (e.x - x.position.x) * s + (e.y - x.position.y) * .6; if w > g: g = w; v = e
	var lok := x.to_local(Vector3(v.x, v.y, 0)); lok.z = 1.9; var n := MeshInstance3D.new(); n.mesh = b.seile[0].mesh; n.material_override = b.haus; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(n)
	var ak := Vector3(s * 9.2, -.4, 1.9); taue.append({"t": x, "lokal": lok, "anker": ak, "n": n, "l": (x.to_global(lok) - ak).length() * .995}); geld -= PREIS.seil; werkzeug = ""; Sfx.play("seil"); hud.stern(x.to_global(lok))
func _tau_weg(s: Dictionary) -> void: s.n.queue_free(); taue.erase(s)

# ---------- Physik ----------
static func _halb(x: Teil) -> float: return x.oben() - x.global_position.y
func _physics_process(dt: float) -> void:
	if last:
		var h := _halb(last); var zi := Vector2(clampf(zeig.x, -8.5, 10.5), clampf(zeig.y, .3, hoehe + 14)) + Vector2(0, h + 2.0)
		var v := ((zi - kran) * 5.0).limit_length(11); kran_v = kran_v.lerp(v, minf(1, dt * 9)); kran += kran_v * dt
		var s := Vector2(last.position.x, last.position.y + h); var d := kran - s; var l := d.length(); var ex := l - 2.0; var ve := Vector2(last.linear_velocity.x, last.linear_velocity.y); var m := last.mass
		if ex > 0:
			var r := d / l; var f := clampf(m * (90 * ex + 13 * (kran_v - ve).dot(r)), 0, m * 34); last.apply_central_force(Vector3(r.x, r.y, 0) * f)
			var w := wrapf(soll - last.rotation.z, -PI, PI) + clampf(d.x * -.12, -.12, .12); last.apply_torque(Vector3(0, 0, clampf(last.trage * (70 * w - 14 * last.angular_velocity.z), -m * 22, m * 22)))
		last.apply_central_force(Vector3((kran_v.x - ve.x) * m * 1.5, -ve.y * m * .4, 0))
	for s: Dictionary in taue:
		var p: Vector3 = s.t.to_global(s.lokal); var d: Vector3 = s.anker - p; d.z = 0; var l: float = d.length(); var r := d / l
		if l > s.l: var ve: Vector3 = s.t.linear_velocity + s.t.angular_velocity.cross(p - s.t.global_position); s.t.apply_force(r * clampf(240 * (l - s.l) + 5 * -ve.dot(r), 0, 110), Vector3(p.x, p.y, 0) - s.t.global_position)
	for f: Dictionary in fugen.duplicate():
		var o: Node3D = f.b if f.b else b.platte; var pa: Vector3 = f.a.to_global(f.pa); var pb: Vector3 = o.to_global(f.pb)
		if pa.distance_to(pb) > .14 or absf(wrapf(f.a.rotation.z - o.rotation.z - f.w, -PI, PI)) > .12: _fuge_weg(f)
	if stand == "abend": _abend(dt)

func _abend(dt: float) -> void:
	ab_t += dt; sturm = move_toward(sturm, (1.0 if ab.art == "wind" else .35) if ab_t < ab.zeit else 0.0, dt * .5)
	var an := clampf(ab_t / 2.0, 0, 1) * clampf((ab.zeit - ab_t) / 1.5, 0, 1)
	match ab.art:
		"wind":
			boe = an * (.45 + .35 * sin(ab_t * 1.9) + .3 * sin(ab_t * 3.7 + 1)) * (1 if ab_t < ab.zeit * .5 else -1) * ab.k
			for x in teile:
				if x.zustand == "haken": continue
				var q := boe * (.26 + .085 * maxf(0, x.position.y)); var h := (x.oben() - x.unten()) * 4; x.apply_central_force(Vector3(h * q, 0, 0))
		"party":
			_takt -= dt
			if _takt <= 0 and an > 0:
				_takt = .5; _ruck = maxf(_ruck, .12); Sfx.play("bumm", -6)
				var li := int(ab_t * 2) % 2 * 2 - 1
				for x in teile: if x.im_haus: x.apply_central_impulse(Vector3(li * (.1 + .045 * x.position.y), .8, 0) * x.mass * an * ab.k); if x.wer: x.wer.jubel = .5
		"beben":
			var a: float = .2 * an * ab.k; b.platte.constant_linear_velocity = Vector3.ZERO; b.platte.position.x = a * sin(ab_t * 3.7); _ruck = maxf(_ruck, .16 * an)
			_takt -= dt; if _takt <= 0 and an > .1: _takt = .55; Sfx.play("grollen", -5)
	if ab_t > ab.zeit: boe = 0; b.platte.position.x = 0
	if ab_t > ab.zeit + 1.5 and (teile.all(func(x: Teil) -> bool: return x.ruhe > .4) or ab_t > ab.zeit + 7): _bilanz()
var boe := 0.0

func _knall(k: float, wo: Vector3) -> void:
	if stand == "titel": return
	Sfx.play("rumms", linear_to_db(clampf(k, .1, 1)) - 2, lerpf(1.25, .8, k)); _ruck = maxf(_ruck, k * .35)
	if k > .25: hud.staub(wo, k)

# ---------- Statik und Nachbarn ----------
static func _abstand(p: PackedVector2Array, q: PackedVector2Array, o: PackedVector2Array) -> void:
	for a in p:
		for i in q.size():
			var c := Geometry2D.get_closest_point_to_segment(a, q[i], q[(i + 1) % q.size()])
			if c.distance_squared_to(a) < .013: o.append(c)
func _pruefe() -> void:
	kontakte.clear(); var U: Array = []; var K: Array = []
	for x in teile:
		var hs := x.hüllen(); U.append(hs); var ks: Array = []
		for h: PackedVector2Array in hs:
			var r := Rect2(h[0], Vector2.ZERO)
			for e in h: r = r.expand(e)
			ks.append(r.grow(.08))
		K.append(ks)
	for i in teile.size():
		var x := teile[i]; x.im_haus = false; x.frei_oben = true; x.auf_boden = false
		if x.zustand == "haken": continue
		var s := Vector2.ZERO; var n := 0
		for h: PackedVector2Array in U[i]: for e in h: if e.y < .12 and e.y > -.2 and absf(e.x) < RAND: s += e; n += 1
		if n: x.auf_boden = true; kontakte.append({"a": x, "b": null, "p": s / n})
		for j in i:
			var y := teile[j]; if y.zustand == "haken" or absf(x.position.x - y.position.x) > 9 or absf(x.position.y - y.position.y) > 7: continue
			var o := PackedVector2Array(); 
			for m in U[i].size(): for n2 in U[j].size(): if K[i][m].intersects(K[j][n2]): _abstand(U[i][m], U[j][n2], o); _abstand(U[j][n2], U[i][m], o)
			if o.is_empty(): continue
			var m := Vector2.ZERO
			for e in o: m += e / o.size()
			kontakte.append({"a": x, "b": y, "p": m})
	var offen: Array = teile.filter(func(x: Teil) -> bool: return x.auf_boden)
	while offen.size():
		var x: Teil = offen.pop_back(); if x.im_haus: continue
		x.im_haus = true
		for k in kontakte: if k.b and (k.a == x or k.b == x): offen.append(k.b if k.a == x else k.a)
	hoehe = 0
	for x in teile: if x.im_haus and (x.ruhe > .3 or stand == "abend"): hoehe = maxf(hoehe, x.oben())
	if stand == "abend": var n := teile.filter(func(x: Teil) -> bool: return not x.im_haus and absf(x.position.x) > 6).size(); abgestuerzt = maxi(abgestuerzt, n)

func _lage(x: Teil, p: Vector2) -> String:
	var r := Teile.maß(x.id).size.y * .5; var y := p.y - x.position.y; return "unter" if y < -r * .6 else "über" if y > r * .6 else "neben"
func _nachbarn() -> void:
	for k in kontakte: if k.b: for x: Teil in [k.a, k.b]: if _lage(x, k.p) == "über": x.frei_oben = false
	for x in teile:
		if not x.wer: continue
		var g: Array = []
		if x.im_haus:
			for k in kontakte:
				if not k.b or (k.a != x and k.b != x): continue
				var o: Teil = k.b if k.a == x else k.a; if not o.wer: continue
				var l := _lage(x, k.p)
				if o.id == "bad" and l == "unter" and x.unten() < o.oben() - .6: g.append([-2, "Wir stehen im Schwimmbecken!"])
				for r: Array in Teile.REGELN: if r[0] == x.id and r[1] == o.id and (r[2] == "egal" or r[2] == l): g.append([r[3], r[4]])
			var y := x.position.y
			match x.id:
				"garten": g.append([1, "Sonne satt!"] if x.frei_oben else [-2, "Mir fehlt das Licht!"])
				"stern": g.append([-2, "Ich sehe nur Beton!"] if not x.frei_oben else [2, "Freie Sicht bis zum Saturn!"] if x.oben() > hoehe - .5 else [0, ""])
				"kirche": g.append([1, "Freie Spitze. So gehört das."] if x.frei_oben else [-1, "Au! Meine Turmspitze!"])
				"ubahn": if x.auf_boden: g.append([1, "Unten. Da gehöre ich hin."])
				"camper": if y > 7: g.append([2, "Stellplatz mit Aussicht!"])
				"flugzeug": if y > 10: g.append([2, "Reiseflughöhe erreicht!"]) 
				elif x.auf_boden: g.append([-1, "Wann heben wir endlich ab?"])
			if absf(x.neigung()) > .17: g.append([1, "Schräg ist Kunst!"] if x.id == "probe" else [-1, "Hier rutscht alles weg!"])
			g = g.filter(func(e: Array) -> bool: return e[0] != 0)
		var alt := x.gruende.map(func(e: Array) -> String: return e[1])
		for e: Array in g: if not e[1] in alt and stand != "abend": hud.blase(x, e[1], e[0])
		x.gruende = g; x.punkte = 0; for e: Array in g: x.punkte += e[0]

func _process(dt: float) -> void:
	t += dt; _werte += dt; _lupe = lerpf(_lupe, dt, .05)
	if stand != "titel" and _werte > .2:
		_werte = 0; _pruefe()
		for x in teile:
			if x.zustand == "frei" and x.ruhe > .55 and x.im_haus: x.einziehen(); if x.d.da != "": hud.blase(x, x.d.da, 0); Sfx.play("tuer")
		_nachbarn()
	if t > 4 and not "--test" in OS.get_cmdline_user_args():
		_lahm = _lahm + dt if _lupe > 1 / 42.0 else maxf(0, _lahm - dt)
		if _lahm > 2.5 and stufe < 3: stufe += 1; _lahm = 0; _fit()
	for x in teile: x.heb = move_toward(x.heb, 1.0 if x == _unter and werkzeug != "beton" else 0.0, dt * 6)
	nacht = move_toward(nacht, {"abend": 1.0, "bilanz": .85}.get(stand, 0.0), dt * .5); b.licht(nacht, sturm, clampf(_blick.y / 30, 0, 1), teile.map(func(x: Teil) -> ShaderMaterial: return x.mat))
	for q in b.gaffer: q.schritt(dt, 0, 0)
	if stand == "titel": dreh_soll = .34 + sin(t * .25) * .3
	dreh = lerpf(dreh, dreh_soll, minf(1, dt * 6)); _kamera(dt); _zeichne_kran(dt)
	Sfx.loop("motor", last != null and kran_v.length() > 1.0, -20)
var _unter: Teil

func _zeichne_kran(dt: float) -> void:
	if not last: kran = kran.lerp(Vector2(6.5, maxf(hoehe + 7, 12)), minf(1, dt * 1.5))
	var y := maxf(14, maxf(hoehe + 10, kran.y + 2)); _kh = lerpf(_kh, y, minf(1, dt * 2)); var a := Vector3.ZERO; var c := Vector3.ZERO
	if last:
		var g := last.get_global_transform_interpolated(); var r := Teile.maß(last.id); var pts: Array = [Vector3(r.position.x * .8, r.end.y, 0), Vector3(r.end.x * .8, r.end.y, 0)]
		if absf(wrapf(last.rotation.z, -PI, PI)) > .8: var P: PackedVector2Array = last.d.p; var o := Array(P); o.sort_custom(func(u: Vector2, v: Vector2) -> bool: return (g * Vector3(u.x, u.y, 0)).y > (g * Vector3(v.x, v.y, 0)).y); pts = [Vector3(o[0].x, o[0].y, 0), Vector3(o[1].x, o[1].y, 0)]
		a = g * pts[0]; c = g * pts[1]
	b.kran(maxf(_kh, kran.y + 1.2), Vector3(kran.x, kran.y, 0), a, c, last != null)
	for s: Dictionary in taue: Buehne.spanne(s.n, s.t.get_global_transform_interpolated() * s.lokal, s.anker, 1.6)
var _kh := 14.0
var _ho := 0.0
var schau := 0.0                  # hoch und runter schauen
var stufe := 0                    # Sparstufe für langsame Geräte
var _lahm := 0.0

func _kamera(dt: float) -> void:
	var sz := Vector2(get_window().size); var asp := sz.x / sz.y; var y := 0.0; var H := 0.0; var hoch := asp < .9
	if stand in ["titel", "abend", "bilanz"]: _ho = maxf(hoehe, lerpf(_ho, hoehe, dt * .4)); H = maxf(15, _ho * 1.22 + 4.5); y = H * (.40 if stand != "titel" else .43) - .8
	else:
		# Unten liegen Karten oder Knöpfe: das Haus steht darüber
		H = 17.0; var f := .2 if stand == "haken" else .24 if rest <= 0 else .43
		if hoch: H = maxf(H, 17.5 / asp); f = .26
		H = maxf(H, 23.0 / asp if not hoch else 0.0); var sp := hoehe
		if last: sp = clampf(last.oben(), hoehe + 1, hoehe + 5)
		y = maxf(H * (.5 - f) - 1.0, sp + .8 - H * (.36 if not hoch else .22))
		schau = clampf(schau, minf(0, H * .3 - y), 6); y += schau
	H = maxf(H, (17.5 if hoch else 23.0) / asp); var bx := 0.0 if hoch else H * asp * .19 if stand == "bilanz" else -H * asp * .14 if stand == "titel" else .4
	_hoch = lerpf(_hoch, H, minf(1, dt * 2.2)); _blick = _blick.lerp(Vector3(bx, y, 0), minf(1, dt * 2.6)); var d := _hoch * .5 / tan(deg_to_rad(cam.fov * .5)) + 2
	_ruck = maxf(0, _ruck - dt * 1.3); var w := Vector3(randf() - .5, randf() - .5, 0) * _ruck * .5
	cam.position = _blick + Basis(Vector3.UP, dreh) * Basis(Vector3.RIGHT, -_nick) * Vector3(0, 0, d); cam.position.y = maxf(cam.position.y, .8); cam.look_at(_blick); cam.position += w

# ---------- Eingabe ----------
func auf_ebene(p: Vector2) -> Vector2:
	var o := cam.project_ray_origin(p); var r := cam.project_ray_normal(p); if absf(r.z) < .01: return Vector2.ZERO
	var q := o + r * ((1.4 - o.z) / r.z); return Vector2(q.x, q.y)
func teil_bei(p: Vector2) -> Teil:
	var q := auf_ebene(p); for x in teile: if x.trifft(q): return x
	return null
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if _finger.is_empty(): _weg = 0
			_finger[e.index] = e.position
		else:
			var kurz: bool = _finger.size() == 1 and _weg < 14; _finger.erase(e.index); if kurz: tippe(e.position)
	elif e is InputEventScreenDrag:
		_weg += e.relative.length()
		if last and _finger.size() == 1: var a := auf_ebene(e.position - e.relative); var c := auf_ebene(e.position); zeig += (c - a) * 1.25; _klemme()
		elif _weg > 14: _schwenk(e.relative.x / maxi(1, _finger.size())); _heb(e.relative.y / maxi(1, _finger.size()))
	elif not hand() and e is InputEventMouseMotion:
		if e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE) or (e.button_mask & MOUSE_BUTTON_MASK_LEFT and not last): 
			_weg += e.relative.length()
			if _weg > 8: _schwenk(e.relative.x); _heb(e.relative.y)
		elif last: zeig = auf_ebene(e.position); _klemme()
		_unter = teil_bei(e.position) if not last and stand in ["wahl", "abend"] else null
	elif not hand() and e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _weg = 0
			elif _weg < 8: tippe(e.position, true)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and last: drehe(1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _heb(40 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -40)
		elif e.pressed: _weg = 0
	elif e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_Q, KEY_LEFT: if last: drehe(1)
			KEY_E, KEY_RIGHT: if last: drehe(-1)
			KEY_SPACE: if last: los()
			KEY_ESCAPE: werkzeug = ""
func _klemme() -> void: zeig = zeig.clamp(Vector2(-8.5, .3), Vector2(10.5, hoehe + 12))
func _schwenk(x: float) -> void: dreh_soll = clampf(dreh_soll - x * .006, -.85, .85)
func _heb(y: float) -> void: if stand == "wahl": schau += y * _hoch / hud.size.y
func tippe(p: Vector2, maus := false) -> void:
	if hud.tippe(p): return
	if werkzeug == "beton":
		var g := 46.0; var z := {}
		for k in fugen_frei(): var s := cam.unproject_position(Vector3(k.p.x, k.p.y, 1.9)).distance_to(p); if s < g: g = s; z = k
		if z: betoniere(z)
		else: werkzeug = ""
	elif werkzeug == "seil":
		var x := teil_bei(p); if x and x.im_haus: spanne(x, auf_ebene(p))
		else: werkzeug = ""
	elif stand == "haken":
		if maus: los()
	elif stand == "wahl":
		var x := teil_bei(p)
		if x: greife(x)
