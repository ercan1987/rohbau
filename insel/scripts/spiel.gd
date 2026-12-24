class_name Spiel
extends Node3D
## Rohbau: runde Insel. Aufsaugen, mischen, formen. Hier: Ablauf, Pistole, Formen, Aufträge, Licht, Eingabe
const FORMEN := [["strang", "Strang"], ["kuppel", "Kuppel"], ["wand", "Wand"], ["bruecke", "Brücke"]]
const ZUTAT := [["sand", "Sand"], ["lehm", "Lehm"], ["stein", "Stein"], ["pilz", "Leuchtpilz"], ["saft", "Blubberbeere"], ["glut", "Glutstein"]]
const REZEPT := {"sand+stein": Welt.BETON, "glut+sand": Welt.GLAS, "lehm+saft": Welt.GUMMI, "pilz+stein": Welt.LEUCHT, "glut+lehm": Welt.KERAMIK, "saft+sand": Welt.SEIFE, "lehm+pilz": Welt.MOOS, "glut+saft": -1}
const KANN := {Welt.BETON: "Fest und glatt. Der Klassiker.", Welt.GLAS: "Durchsichtig. Gut für Fenster.", Welt.GUMMI: "Spring drauf. Je tiefer der Fall, desto höher!", Welt.LEUCHT: "Leuchtet im Dunkeln.", Welt.KERAMIK: "Glänzt wie frisch glasiert.", Welt.SEIFE: "Rutschig! Bau eine Rutsche.", Welt.MOOS: "Weich, grün und gemütlich."}
const JE := 800                   # Menge je Mischung
const ROH := 80                   # Rohstoff je Mischung
static var frisch := false
var w := Welt.new()
var sp := Spieler.new()
var de := Deko.new()
var hud := Hud.new()
var tcam := Camera3D.new()
var sonne := DirectionalLight3D.new()
var himmel := MeshInstance3D.new()
var meer := MeshInstance3D.new()
var lampen: Array[OmniLight3D] = []
var geist := MeshInstance3D.new()
var geist_mat := StandardMaterial3D.new()
var info := {}
var stand := "titel"              # titel, spiel, misch
var t := 0.0
var lager := {}                   # Material -> Menge
var taschen := {"pilz": 0, "saft": 0, "glut": 0}
var mat := Welt.LEHM
var form := 0
var formen_frei := 1
var entdeckt := {}
var wahl: Array[String] = []
var misch_t := -1.0
var ergebnis := 0                 # 0 nichts, -1 Knall, -2 Matsch, sonst Material
var ergebnis_t := 0.0
var spruehen := false
var saugen := false
var jobs: Array = []
var gebaut := 0
var ziel: Variant = null
var _start: Variant = null        # Beginn von Kuppel, Wand, Brücke
var _halt := 0.0
var _weit := 4.0
var _letzt := Vector3.ZERO
var _biss := 0.0
var _teil := {"p": PackedVector3Array(), "v": PackedVector3Array(), "t": PackedFloat32Array(), "s": PackedByteArray()}
var _tm := MultiMeshInstance3D.new()
var leute: Array[Kiesel] = []
var rita: Kiesel
var ole: Kiesel
var auftrag := 0
var _pr := 0.0
var trocken := false
var nacht := 0.0
var nacht_soll := 0.0
var _morgen := 0.0
var licht_p: Array[Vector3] = []
var _tief := Image.create(128, 128, false, Image.FORMAT_R8)
var _tief_t: ImageTexture
var _tz := 0
var _sich := 0.0
var stufe := 0
var _lupe := .016
var _lahm := 0.0
var _finger := {}
var stick := Vector2.ZERO
var stick_o := Vector2.ZERO
var _nah := false
var konfetti := 0.0
var _boot := -1.0

# ---------- Aufträge ----------
var _txt := {}
var _txt_t := 0.0
func texte() -> Dictionary:
	if t > _txt_t or _txt.is_empty(): _txt = _texte(); _txt_t = t + .3
	return _txt
func _texte() -> Dictionary:
	var h := hand()
	match auftrag:
		0: return {"wer": "Rita", "t": "Hallo! Saug mal Erde auf.", "tipp": "Ziel auf den Boden, halt Saugen" if h else "Ziel auf den Boden, halt die rechte Maustaste", "k": minf(1, roh() / 150.0)}
		1: return {"wer": "Rita", "t": "Und jetzt sprüh sie wieder raus!", "tipp": "Halt Sprühen und schau umher" if h else "Halt die linke Maustaste und schau umher", "k": minf(1, gebaut / 60.0)}
		2: return {"wer": "Rita", "t": "Der Betonmischer geht noch. Misch Sand und Stein!", "tipp": "Lila Fels ist Stein, am Strand liegt Sand. Dann ab zum Mischer", "k": -1.0, "ort": de.mischer.position + Vector3(0, 3.4, 0)}
		3: return {"wer": "Rita", "t": "Ich hab kein Dach! Bau eine Kuppel um mich.", "tipp": "Form Kuppel: Ziel auf Rita, halt Sprühen, lass los", "k": -1.0, "ort": rita.position + Vector3(0, 2, 0)}
		4: return {"wer": "Rita", "t": "Hilfe, ich komm nicht mehr raus!", "tipp": "Saug eine Tür in die Kuppel", "k": -1.0, "ort": rita.position + Vector3(0, 2, 0)}
		5: return {"wer": "Rita", "t": "Huch, dunkel. Mach mir Licht!", "tipp": "Leuchtpilz und Stein mischen, dann bei Rita sprühen", "k": minf(1, menge(rita.position, 6.0, Welt.LEUCHT) / 60.0), "ort": rita.position + Vector3(0, 2, 0)}
		6: return {"wer": "Ole", "t": "He! Hier drüben! Bau eine Brücke zu mir!", "tipp": "Form Brücke: Stell dich ans Ufer, halt Sprühen, ziel hinüber, lass los", "k": -1.0, "ort": ole.position + Vector3(0, 2, 0)}
		7: return {"wer": "Ole", "t": "Hol die Antenne vom Pilzfelsen, dann funk ich ein Boot.", "tipp": "Gummi aus Lehm und Blubberbeere federt dich hoch. Oder bau dir einen Weg", "k": -1.0, "ort": de.antenne.position + Vector3(0, 1.5, 0)}
		8: return {"wer": "Ole", "t": "Boot ist unterwegs! Schau aufs Meer.", "tipp": "Neue Nachbarn kommen", "k": -1.0, "ort": de.boot.position + Vector3(0, 3, 0)}
	var o: Kiesel = null
	for x in leute: if not x.hat_haus and x.wunsch and (o == null or x.position.distance_to(sp.position) < o.position.distance_to(sp.position)): o = x
	if o: return {"wer": o.name_, "t": o.wunsch.t, "tipp": "Runde Wände, Dach und eine Tür. Dazu " + str(Welt.NAME[o.wunsch.m]), "k": minf(1, menge(o.position, 5.5, o.wunsch.m) / 50.0) * .5 + (.5 if haus(o.position).gut else 0.0), "ort": o.position + Vector3(0, 2, 0)}
	return {"wer": "Rita", "t": "Alle haben ein Haus. Die Insel gehört dir!", "tipp": "Bau, was du willst. Entdeckt: %d von 8 Mischungen" % entdeckt.size(), "k": -1.0}
func _meist() -> int:
	var b := Welt.LEHM
	for m in [Welt.SAND, Welt.STEIN]: if lager.get(m, 0) > lager.get(b, 0): b = m
	return b
func roh() -> int: return lager.get(Welt.SAND, 0) + lager.get(Welt.LEHM, 0) + lager.get(Welt.STEIN, 0)
## Ist hier ein Haus? Strahlen nach oben und in zwölf Richtungen
func haus(p: Vector3) -> Dictionary:
	var a := p + Vector3(0, 1.0, 0); var dach := 0; var zu := 0; var auf := 0
	for r: Vector3 in [Vector3(0, 1, 0), Vector3(.3, 1, .2), Vector3(-.3, 1, -.2)]: if w.strahl(a, r.normalized(), 9.0) != null: dach += 1
	for i in 48: if w.strahl(a - Vector3(0, .45 * (i % 2), 0), Vector3(sin(TAU * i / 48), .02, cos(TAU * i / 48)), 5.9) != null: zu += 1
	return {"dach": dach >= 2, "zu": zu, "gut": dach >= 2 and zu >= 30 and zu < 48}
func menge(p: Vector3, r: float, m: int) -> int:
	var c := (p - Welt.O) / Welt.V; var g := int(r / Welt.V); var o := 0; var s := w.S; var k := w.M
	for y in range(maxi(0, int(c.y) - 4), mini(Welt.NY, int(c.y) + g)):
		for z in range(maxi(0, int(c.z) - g), mini(Welt.N, int(c.z) + g)):
			var i := z * Welt.N + y * Welt.NN
			for x in range(maxi(0, int(c.x) - g), mini(Welt.N, int(c.x) + g)): if k[i + x] == m and s[i + x] < 128: o += 1
	return o
func pruefe() -> void:
	match auftrag:
		0: if roh() >= 150: weiter("Lecker! Der Tank ist voll.")
		1: if gebaut >= 60: weiter("Ha! Eine Wurst! Sehr gut."); formen_frei = maxi(formen_frei, 1)
		2: if entdeckt.has(Welt.BETON): formen_frei = maxi(formen_frei, 2); form = 1; mat = Welt.BETON; weiter("Beton! Jetzt kannst du auch Kuppeln.")
		3: var h := haus(rita.position); if h.dach and h.zu >= 42: weiter("Ooh. Gemütlich. Und sehr rund.")
		4: var h := haus(rita.position); if h.gut: rita.hat_haus = true; nacht_soll = 1; formen_frei = maxi(formen_frei, 3); weiter("Frische Luft! Mein erstes Haus ohne Ecken!"); feier(rita.position)
		5: if menge(rita.position, 6.0, Welt.LEUCHT) >= 60: _morgen = 9; formen_frei = 4; form = 3; weiter("Wie schön das leuchtet!"); feier(rita.position)
		6:
			if sp.steht and Vector2(sp.position.x - ole.position.x, sp.position.z - ole.position.z).length() > 8.5: trocken = true
			if sp.schwimmt: trocken = false
			if trocken and sp.position.distance_to(ole.position) < 4.5: weiter("Endlich Besuch mit trockenen Füßen!"); feier(ole.position)
		7: if sp.position.distance_to(de.antenne.position) < 2.0: de.antenne.visible = false; weiter("Ich hab die Antenne!"); feier(sp.position); _boot = 0; de.boot.visible = true
		8: pass
		_:
			for x in leute:
				if x.wunsch and not x.hat_haus and x.weg.is_empty() and haus(x.position).gut and menge(x.position, 5.5, x.wunsch.m) >= 50: x.hat_haus = true; feier(x.position); hud.sage(x.name_ + ": Genau so hab ich es mir gewünscht!")
func weiter(s: String) -> void: auftrag += 1; _txt_t = 0; hud.sage(s); hud.neu_t = 0; Sfx.play("auftrag", -3); _sich = 99; for x in [rita, ole]: x.redet = 2.5
func feier(p: Vector3) -> void:
	konfetti = 2.0; Sfx.play("sieg", -4)
	for x in leute: if x.position.distance_to(p) < 14: x.jubel = 3
	for i in 40: _funke(p + Vector3(randf_range(-1.5, 1.5), 2.5, randf_range(-1.5, 1.5)), Vector3(randf_range(-2.5, 2.5), randf_range(2, 6), randf_range(-2.5, 2.5)), [Welt.GUMMI, Welt.LEUCHT, Welt.KERAMIK, Welt.SEIFE][i % 4], 1.8)
func _bootfahrt(dt: float) -> void:
	if _boot < 0: return
	_boot += dt; var k := minf(1, _boot / 9.0); k = 1 - pow(1 - k, 2); de.boot.position = Vector3(lerpf(22, 5, k), de.boot.position.y, lerpf(64, 17.6, k)); de.boot.rotation.y = PI + .3
	if _boot > 9.5:
		_boot = -1; var L := [["Kiri", "7fc7e8", "brille", .85, Vector2(-3.5, 9.5), Welt.GLAS, "Ich hätte gern ein Haus mit Glas zum Rausschauen."], ["Bo", "8fcf7a", "blume", .75, Vector2(-6.5, 3.5), Welt.MOOS, "Mein Haus soll grün und moosig sein!"], ["Mina", "e8a0d0", "zopf", .7, Vector2(6, -11.5), Welt.KERAMIK, "Ich will eine glänzende Kugel aus Keramik!"]]
		for i in 3: var e: Array = L[i]; var x := _mensch(e[0], e[1], e[2], e[3], Vector2(3.5 + i * 1.2, 13.2)); x.position.y = 8; x.jubel = 2; x.wunsch = {"m": e[5], "t": e[6]}; x.heim = e[4]; x.weg = [Vector2(2 + i, 11), e[4]]
		auftrag = 9; hud.neu_t = 0; hud.sage("Drei neue Nachbarn sind da!"); Sfx.play("sieg", -4); _sich = 99

# ---------- Aufbau ----------
func _mensch(n: String, f: String, hut: String, g: float, p: Vector2) -> Kiesel: var x := Kiesel.new(f, hut, g, de.mat); x.name_ = n; x.position = Vector3(p.x, w.boden(p.x, p.y), p.y); x.heim = p; add_child(x); leute.append(x); return x
func _ready() -> void:
	_browser(); add_child(w); add_child(sp); var alt := not frisch and FileAccess.file_exists("user://insel.dat") and (not "--test" in OS.get_cmdline_user_args() or "--sichern" in OS.get_cmdline_user_args())
	w.laden("res://assets/welt/insel.bin"); add_child(de); de.bau(w); rita = _mensch("Rita", "ff8a5c", "helm", 1.0, Vector2(4.6, 4.0)); ole = _mensch("Ole", "5f8fd0", "suedwester", 1.1, Vector2(20, -15.6)); rita.redet = 99
	sp.bau(w, de.mat); sp.position = Vector3(7.0, w.boden(7.0, 11.8) + .1, 11.8); sp.dreh = .28
	if alt: _lade()
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("fac8b8"); e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var k := SphereMesh.new(); k.radius = 200; k.height = 400; k.radial_segments = 24; k.rings = 16; himmel.mesh = k; himmel.material_override = _sm("himmel"); himmel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; himmel.sorting_offset = -200; add_child(himmel)
	var pl := PlaneMesh.new(); pl.size = Vector2(420, 420); meer.mesh = pl; meer.material_override = _sm("wasser"); meer.position.y = Welt.WASSER; meer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(meer)
	for z in 128: _tiefe(z)
	_tief_t = ImageTexture.create_from_image(_tief); (meer.material_override as ShaderMaterial).set_shader_parameter("grund", _tief_t)
	sonne.rotation_degrees = Vector3(-46, 40, 0); sonne.light_color = Color("fff0d6"); sonne.shadow_enabled = true; sonne.directional_shadow_max_distance = 45; sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sonne.shadow_bias = .08; sonne.shadow_normal_bias = 2.0; add_child(sonne)
	for i in 4: var o := OmniLight3D.new(); o.omni_range = 9; o.light_color = Color("ffdf8a"); o.light_energy = 0; o.visible = false; add_child(o); lampen.append(o)
	geist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; geist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; geist_mat.albedo_color = Color(1, 1, 1, .28); geist_mat.cull_mode = BaseMaterial3D.CULL_BACK; geist.material_override = geist_mat; geist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(geist)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var sm := SphereMesh.new(); sm.radius = .06; sm.height = .12; sm.radial_segments = 7; sm.rings = 4; mm.mesh = sm; mm.instance_count = 120; mm.visible_instance_count = 0; _tm.multimesh = mm
	var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.vertex_color_use_as_albedo = true; pm.vertex_color_is_srgb = true; _tm.material_override = pm; _tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _tm.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 60, 80)); add_child(_tm)
	add_child(tcam); tcam.fov = 50; tcam.far = 400; tcam.make_current(); var cl := CanvasLayer.new(); add_child(cl); hud.g = self; cl.add_child(hud); get_window().size_changed.connect(_fit); _fit(); hud.alt = alt
	if frisch: los()
func _sm(n: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n); return m
func _tiefe(z: int) -> void:
	for x in 128:
		var y := 14
		while y > 3 and w.S[x + z * Welt.N + y * Welt.NN] > 127: y -= 1
		var i := x + z * Welt.N + y * Welt.NN; var a: int = w.S[i]; var b: int = w.S[i + Welt.NN]; var h := (y + (clampf((128.0 - a) / maxf(1, b - a), 0, 1) if b > 127 else 1.0)) * Welt.V; _tief.set_pixel(x, z, Color(h / 25.6, 0, 0))
func _browser() -> void:
	if OS.has_feature("web"):
		var j: Variant = JavaScriptBridge.eval("window.rohbau ? JSON.stringify(window.rohbau.info()) : ''", true)
		if j is String and j != "": var d: Variant = JSON.parse_string(j); if d is Dictionary: info = d
	if "--touch" in OS.get_cmdline_user_args(): info = {"coarse": true, "dpr": 1.0}
func hand() -> bool: return info.get("coarse", false)
func _fit() -> void:
	_browser(); var f := get_window(); var px := Vector2(f.size); var css := px / float(info.get("dpr", 1.0)); var m := minf(css.x, css.y); var k := clampf(430.0 / m, .55, 1.4) if m < 620 else clampf(760.0 / m, .6, 1.2)
	f.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS; f.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND; f.content_scale_size = Vector2i(css * k); hud.safe_k = k
	get_viewport().scaling_3d_scale = clampf(sqrt((1.4 if hand() else 2.6) / (px.x * px.y / 1e6)) * [1.0, 1.0, .8, .62][stufe], .35, 1.0); sonne.shadow_enabled = stufe < 1 and not hand(); get_viewport().msaa_3d = Viewport.MSAA_2X if stufe < 2 else Viewport.MSAA_DISABLED
	sp.cam.fov = 72 if px.x > px.y else 88
func los() -> void: stand = "spiel"; sp.cam.make_current(); rita.redet = 3; Sfx.song("insel"); Sfx.loop("meer", true, -24); hud.neu_t = 0; if not hand(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func neu() -> void: DirAccess.remove_absolute("user://insel.dat"); DirAccess.remove_absolute("user://insel.cfg"); frisch = true; get_tree().reload_current_scene()

# ---------- Speichern ----------
func _sichere() -> void:
	if ("--test" in OS.get_cmdline_user_args() and not "--sichern" in OS.get_cmdline_user_args()) or not w.fertig() or jobs.size(): return
	w.sichern("user://insel.dat", false); var c := ConfigFile.new(); var L := []; for x in leute: L.append([x.name_, x.position, x.hat_haus])
	for a: Array in [["lager", lager], ["taschen", taschen], ["mat", mat], ["form", form], ["frei", formen_frei], ["entdeckt", entdeckt], ["auftrag", auftrag], ["pos", sp.position], ["dreh", sp.dreh], ["leute", L], ["licht", licht_p], ["nacht", nacht_soll], ["gebaut", gebaut]]: c.set_value("s", a[0], a[1])
	c.save("user://insel.cfg")
func _lade() -> void:
	var c := ConfigFile.new(); if c.load("user://insel.cfg") != OK or not w.laden("user://insel.dat"): w.laden("res://assets/welt/insel.bin"); return
	w.rechne(100000000); lager = c.get_value("s", "lager", {}); taschen = c.get_value("s", "taschen", taschen); mat = c.get_value("s", "mat", mat); form = c.get_value("s", "form", 0); formen_frei = c.get_value("s", "frei", 1); entdeckt = c.get_value("s", "entdeckt", {}); auftrag = c.get_value("s", "auftrag", 0); sp.position = c.get_value("s", "pos", sp.position) + Vector3(0, .2, 0); sp.dreh = c.get_value("s", "dreh", 0.0); licht_p.assign(c.get_value("s", "licht", [])); nacht_soll = c.get_value("s", "nacht", 0.0); nacht = nacht_soll; gebaut = c.get_value("s", "gebaut", 0)
	if auftrag > 7: de.antenne.visible = false
	if auftrag == 8: _boot = 0; de.boot.visible = true
	if auftrag > 8: _boot = 9.4; de.boot.visible = true; _bootfahrt(.2)
	for e: Array in c.get_value("s", "leute", []): for x in leute: if x.name_ == e[0]: x.position = e[1]; x.hat_haus = e[2]; x.weg = []

# ---------- Mischer ----------
func menge_von(z: String) -> int: return lager.get({"sand": Welt.SAND, "lehm": Welt.LEHM, "stein": Welt.STEIN}[z], 0) / ROH if z in ["sand", "lehm", "stein"] else taschen[z]
func mische_auf() -> void:
	if stand != "spiel": return
	stand = "misch"; wahl.clear(); ergebnis = 0; spruehen = false; saugen = false; stick = Vector2.ZERO; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Sfx.play("tuer")
func mische_zu() -> void: if misch_t < 0: stand = "spiel"; if not hand(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func zutat(z: String) -> void:
	if misch_t >= 0: return
	if z in wahl: wahl.erase(z); Sfx.play("klick"); return
	if menge_von(z) < 1: hud.sage("Davon hast du zu wenig"); Sfx.play("nein", -6); return
	if wahl.size() < 2: wahl.append(z); Sfx.play("plopp", -4); ergebnis = 0
	if wahl.size() == 2: misch_t = 0; Sfx.play("misch", -2)
func _mische(dt: float) -> void:
	de.trommel.rotate_object_local(Vector3.UP, dt * (9.0 if misch_t >= 0 else .5)); de.mischer.scale = Vector3.ONE * (1 + (sin(t * 45) * .012 if misch_t >= 0 else 0.0)); ergebnis_t += dt
	if misch_t < 0: return
	misch_t += dt
	if misch_t < 1.5: return
	misch_t = -1; ergebnis_t = 0; var s := wahl.duplicate(); s.sort(); var e: int = REZEPT.get("+".join(s), -2); ergebnis = e
	for z in wahl:
		if z in ["sand", "lehm", "stein"]: lager[{"sand": Welt.SAND, "lehm": Welt.LEHM, "stein": Welt.STEIN}[z]] -= ROH
		else: taschen[z] -= 1
	wahl.clear(); var p := de.mischer.position + Vector3(0, 2.6, 0)
	if e == -2:
		Sfx.play("matsch")
		lager[Welt.LEHM] = lager.get(Welt.LEHM, 0) + ROH
		for i in 25: _funke(p, Vector3(randf_range(-3, 3), randf_range(2, 6), randf_range(-3, 3)), Welt.LEHM, 1.2)
	elif e == -1:
		Sfx.play("bumm"); entdeckt[-1] = true; stand = "spiel"; if not hand(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var r := sp.position - de.mischer.position; r.y = 0; sp.v = r.normalized() * 9 + Vector3(0, 13, 0); hud.blitz = .8; hud.sage("KAWUMM! Das merken wir uns."); for i in 60: _funke(p, Vector3(randf_range(-6, 6), randf_range(2, 10), randf_range(-6, 6)), Welt.GUMMI if i % 2 else Welt.LEUCHT, 1.5)
	else: Sfx.play("sieg" if not entdeckt.has(e) else "auftrag", -4); entdeckt[e] = true; lager[e] = lager.get(e, 0) + JE; mat = e; for i in 25: _funke(p, Vector3(randf_range(-3, 3), randf_range(3, 7), randf_range(-3, 3)), e, 1.3)

# ---------- Pistole ----------
func _funke(p: Vector3, v: Vector3, m: int, d := .5) -> void:
	if _teil.p.size() >= 120: return
	_teil.p.append(p); _teil.v.append(v); _teil.t.append(d); _teil.s.append(m)
func _funken(dt: float) -> void:
	var n: int = _teil.p.size(); var j := 0; var mm := _tm.multimesh
	for i in n:
		var l: float = _teil.t[i] - dt
		if l <= 0: continue
		var v: Vector3 = _teil.v[i]; if _teil.s[i] < 100: v.y -= 11 * dt
		var p: Vector3 = _teil.p[i] + v * dt; var m: int = _teil.s[i] % 100; _teil.p[j] = p; _teil.v[j] = v; _teil.t[j] = l; _teil.s[j] = _teil.s[i]
		mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3.ONE * minf(1, l * 5)), p)); var f := Welt.PAL[m]; mm.set_instance_color(j, Color(f.x, f.y, f.z)); j += 1
	mm.visible_instance_count = j; for k: String in ["p", "v", "t", "s"]: _teil[k].resize(j)

func _pistole(dt: float) -> void:
	var a := sp.auge(); var r := sp.blick(); ziel = w.strahl(a, r, 9.0); _biss -= dt; var mu := sp.muendung.global_position
	Sfx.loop("saug", saugen, -13); Sfx.loop("spruehen", spruehen and lager.get(mat, 0) > 0 and FORMEN[form][0] in ["strang", "wand"], -13)
	(sp.kugel.material_override as ShaderMaterial).set_shader_parameter("farbe", Color(Welt.FARBE[mat])); sp.kugel.scale = sp.kugel.scale.lerp(Vector3.ONE * (.62 + .36 * minf(1, lager.get(mat, 0) / 400.0)), minf(1, dt * 6))
	if saugen: _saug(dt, a, r, mu); return
	geist.visible = false; var f: String = FORMEN[form][0]
	if not spruehen:
		if _start != null and f in ["kuppel", "bruecke"]: _baue_ab(f)
		_start = null; _halt = 0; return
	if lager.get(mat, 0) <= 0 and mat < 4 and roh() > 0: mat = _meist()
	if lager.get(mat, 0) <= 0: if _halt == 0: hud.sage(str(Welt.NAME[mat]) + " ist leer. " + ("Saug etwas auf" if mat < 4 else "Misch neues")); Sfx.play("nein", -8)
	if lager.get(mat, 0) <= 0: _halt += dt; _start = null; return
	sp.ruck = maxf(sp.ruck, .12 + sin(t * 40) * .05)
	match f:
		"strang":
			if _start == null: _weit = clampf(a.distance_to(ziel) - .1 if ziel != null else 3.5, 1.7, 6.5); _start = a + r * _weit; _letzt = _start; jobs.append(_job("strang", _letzt, _letzt, .5, 0)); return
			var z := a + r * _weit
			if ziel != null and a.distance_to(ziel) < _weit - .9 and a.distance_to(ziel) > 1.7: z = ziel
			for i in 2: _funke(mu, (z - mu) * 3.2 + Vector3(randf() - .5, randf() - .5, randf() - .5), 100 + mat, .3)
			if z.distance_to(_letzt) > .3: var q := _letzt.move_toward(z, minf(1.6, 9 * maxf(dt, .03))); if q.distance_to(_letzt) > .1: jobs.append(_job("strang", _letzt, q, .5, 0)); _letzt = q
		"wand":
			if _start == null: if ziel != null: _start = ziel; _letzt = ziel
			if _start == null: return
			if absf(r.y) > .02:
				var l: float = (_start.y - a.y) / r.y; if l < 0 or l > 10: l = 8.0 / maxf(.3, Vector2(r.x, r.z).length())
				var z := a + r * l; z.y = _letzt.y; var d := z - _letzt; d.y = 0
				for i in 2: _funke(mu, (z + Vector3(0, randf() * 2, 0) - mu) * 3, 100 + mat, .33)
				if d.length() > .5: var q := _letzt + d.limit_length(1.2); var b: Variant = w.strahl(q + Vector3(0, 1.1, 0), Vector3.DOWN, 4.0); if b != null: q.y = b.y
				if d.length() > .5: var q := _letzt + d.limit_length(1.2); var b: Variant = w.strahl(q + Vector3(0, 1.1, 0), Vector3.DOWN, 4.0); q.y = b.y if b != null else _letzt.y; jobs.append(_job("wand", _letzt, q, .38, 2.7)); _letzt = q
		"kuppel":
			if _start == null:
				if ziel == null: return
				_start = _mitte(ziel); _halt = 0
			_halt += dt; _zeige("kuppel", _start, _start, _kr()); if _halt > .4 and _kr() < 5.4 and _kr() < 1.7 + _halt * 1.9 - .3: hud.sage("Größer geht erst mit mehr " + str(Welt.NAME[mat]))
		"bruecke":
			_start = _fuss(r); _halt += dt; _zeige("bruecke", _start, _ende(a, r), 1.0)
## Kuppelradius: wächst beim Halten, höchstens so groß wie das Material reicht
func _kr() -> float: return minf(clampf(1.7 + _halt * 1.9, 1.7, 5.5), maxf(1.7, sqrt(lager.get(mat, 0) / 58.0)))
## Kuppel über einem Bewohner automatisch auf ihn ausrichten
func _mitte(p: Vector3) -> Vector3:
	for x in leute: if Vector2(x.position.x - p.x, x.position.z - p.z).length() < 2.6: return x.position
	return p
## Die Brücke beginnt immer vor den Füßen
func _fuss(r: Vector3) -> Vector3: return Vector3(sp.position.x, maxf(sp.position.y, Welt.WASSER + .1) - .12, sp.position.z) + Vector3(r.x, 0, r.z).normalized() * 1.0
func _ende(a: Vector3, r: Vector3) -> Vector3:
	var z: Variant = w.strahl(a, r, 20.0); var e: Vector3 = z if z != null else a + r * 9
	if z == null and r.y < 0: var l := (Welt.WASSER + .5 - a.y) / r.y; if l < 20: e = a + r * l
	var d := e - (_start as Vector3); return (_start as Vector3) + d.limit_length(15)
func _job(f: String, a: Vector3, b: Vector3, r: float, h: float) -> Dictionary:
	var A := (a - Welt.O) / Welt.V; var B := (b - Welt.O) / Welt.V; var k := Welt.rahmen(f, A, B, r / Welt.V, h / Welt.V); return {"f": f, "a": A, "b": B, "r": r / Welt.V, "h": h / Welt.V, "m": mat, "y": floori(k.position.y), "y1": ceili(k.end.y), "p": (a + b) * .5}
func _baue_ab(f: String) -> void:
	if f == "kuppel": jobs.append(_job("kuppel", _start, _start, .37, _kr())); Sfx.play("kuppel", -3)
	else:
		var e := _ende(sp.auge(), sp.blick()); var l := Vector2(e.x - _start.x, e.z - _start.z).length()
		if l < 1.5: hud.sage("Weiter weg zielen und dann loslassen"); return
		jobs.append(_job("bruecke", _start, e + Vector3(0, .1, 0), .45, .95)); Sfx.play("kuppel", -3)
func _zeige(f: String, a: Vector3, b: Vector3, r: float) -> void:
	geist.visible = true; geist_mat.albedo_color = Color(Color(Welt.FARBE[mat]).lightened(.2), .30 + sin(t * 7) * .06)
	if f == "kuppel": if not geist.mesh is SphereMesh: geist.mesh = SphereMesh.new()
	if f == "bruecke": if not geist.mesh is BoxMesh: geist.mesh = BoxMesh.new()
	if f == "kuppel": geist.transform = Transform3D(Basis.from_scale(Vector3.ONE * r * 2.08), a)
	else: var d := b - a; var l := maxf(.1, d.length()); var z := d / l; var x := Vector3.UP.cross(z).normalized() if absf(z.y) < .98 else Vector3.RIGHT; geist.transform = Transform3D(Basis(x * 1.9, z.cross(x) * .4, z * l), (a + b) * .5 + Vector3(0, l * .06, 0))
func _baue() -> void:
	var t0 := Time.get_ticks_usec(); var us := 5000 if not hand() else 6500
	while jobs.size():
		var j: Dictionary = jobs[0]; var n := w.auftrag(j.f, j.a, j.b, j.r, j.h, j.m, j.y, j.y); gebaut += n; lager[j.m] = maxi(0, lager.get(j.m, 0) - ceili(n * .6))
		if j.f == "kuppel" and n > 0: for i in 3: var a := randf() * TAU; var q := sqrt(maxf(0, j.h * j.h - pow(j.y - j.a.y, 2))) * Welt.V; _funke(Welt.O + j.a * Welt.V + Vector3(cos(a) * q, (j.y - j.a.y) * Welt.V, sin(a) * q), Vector3(cos(a), 1.5, sin(a)), j.m, .5)
		if n > 0 and j.m == Welt.LEUCHT and not licht_p.any(func(q: Vector3) -> bool: return q.distance_to(j.p) < 2.5): licht_p.append(j.p + Vector3(0, .8, 0))
		if j.y == int(j.a.y): de.maehe(j.p, 1.0 if j.f != "kuppel" else j.h * Welt.V)
		j.y += 1; if lager[j.m] <= 0 and n > 0: j.y = 999; hud.sage(str(Welt.NAME[j.m]) + " ist leer")
		if j.y > j.y1: jobs.pop_front()
		elif j.f == "kuppel": break      # eine Schicht je Bild: man sieht sie wachsen
		if Time.get_ticks_usec() - t0 > us: break

func _saug(dt: float, a: Vector3, r: Vector3, mu: Vector3) -> void:
	geist.visible = false; _start = null; sp.ruck = maxf(sp.ruck, .1 + sin(t * 50) * .06); var best := {}; var bd := 99.0
	for e: Dictionary in de.zutaten + de.pflanzen:
		if e.get("weg", 0.0) > 0: continue
		var c: Vector3 = e.n.position + Vector3(0, .3 if e.art != "baum" else 2.2 * e.n.scale.x, 0); var l := (c - a).dot(r); if l < 0 or l > 6.5: continue
		var q := (a + r * l).distance_to(c); if q < (.6 if e.art != "baum" else 1.0) and l < bd and (ziel == null or a.distance_to(ziel) > l - 1.2): bd = l; best = e
	if best:
		best.zug = best.get("zug", 0.0) + dt * (2.4 if best.art != "baum" else 1.1); best.n.rotation.z = sin(t * 38) * .12; best.n.position += (mu - best.n.position).normalized() * dt * 3 * best.zug
		if best.zug >= 1:
			best.zug = 0; Sfx.play("plopp"); best.n.rotation.z = 0
			if best.art == "baum":
				taschen.saft += 1
				hud.sage("Blubberbeeren aus dem Baum!")
				for i in 14: _funke(best.p + Vector3(randf() - .5, 2.4 + randf(), randf() - .5), Vector3(randf_range(-2, 2), 2, randf_range(-2, 2)), Welt.GUMMI, .8)
			else: taschen[best.art] += 1; best.weg = 45.0; hud.plus(best.art)
			if best.art == "baum": best.n.queue_free(); de.pflanzen.erase(best)
		return
	if ziel == null or a.distance_to(ziel) > 7.5: return
	# Niemandem den Boden unter den Füßen wegziehen
	for x in leute: if Vector2(ziel.x - x.position.x, ziel.z - x.position.z).length() < 1.7 and ziel.y < x.position.y + .35: return
	for i in 2: var q: Vector3 = ziel + Vector3(randf() - .5, randf() * .4, randf() - .5); _funke(q, (mu - q) * 3.0, 100 + maxi(1, w.stoff(ziel - r * -.2)), .32)
	if _biss <= 0:
		_biss = .1; var o := w.saug(ziel - r * .3, .95); de.maehe(ziel, 1.3)
		for m: int in o: var k := Welt.LEHM if m == Welt.GRAS else m; lager[k] = lager.get(k, 0) + o[m] * 2
		if mat < 4 and (lager.get(mat, 0) < 40 or auftrag == 0): mat = _meist()
		licht_p = licht_p.filter(func(q: Vector3) -> bool: return q.distance_to(ziel) > 1.6 or w.abstand(q - Vector3(0, .8, 0)) < .3)

# ---------- Ablauf ----------
func _process(dt: float) -> void:
	dt = minf(dt, .05); t += dt; _lupe = lerpf(_lupe, dt, .05)
	if stand == "titel":
		var a := t * .07 + .5; tcam.position = Vector3(cos(a) * 34, 17 + sin(t * .2), sin(a) * 34); tcam.look_at(Vector3(0, 6.2, 0)); himmel.position = tcam.position
	else:
		if stand == "spiel":
			var k := Vector2(Input.get_axis("ui_left", "ui_right"), 0) * 0.0
			if not hand(): k = Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), int(Input.is_physical_key_pressed(KEY_W)) - int(Input.is_physical_key_pressed(KEY_S)))
			if k == Vector2.ZERO: k = stick
			sp.will = k; _pistole(dt)
		else: sp.will = Vector2.ZERO; Sfx.loop("saug", false); Sfx.loop("spruehen", false)
		sp.schritt(dt); himmel.position = sp.position; _nah = sp.position.distance_to(de.mischer.position) < 4.4; _pr += dt
		if _pr > .5: _pr = 0; pruefe()
		_bootfahrt(dt); _sich += dt; if _sich > 20 and w.fertig() and jobs.is_empty(): _sich = 0; _sichere()
		if t > 5 and not "--test" in OS.get_cmdline_user_args():
			_lahm = _lahm + dt if _lupe > 1 / 40.0 else maxf(0, _lahm - dt)
			if _lahm > 2.5 and stufe < 3: stufe += 1; _lahm = 0; _fit()
	_baue(); w.rechne(6000); _mische(dt); _funken(dt); konfetti -= dt
	if info.get("werte", false) and Engine.get_process_frames() % 20 == 0: JavaScriptBridge.eval("window.rohbauWerte=" + werte())
	var au := sp.position if stand != "titel" else Vector3(0, 50, 0); de.schritt(dt, au, nacht); for x in leute: x.schritt(dt, w, au)
	_licht(dt); _tz = (_tz + 1) % 128; _tiefe(_tz); if _tz % 32 == 0: _tief_t.update(_tief)
func werte() -> String: return JSON.stringify({"bild": _lupe * 1000, "netz": w.ms, "stufe": stufe, "auftrag": auftrag, "stand": stand, "rufe": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "cpu": Performance.get_monitor(Performance.TIME_PROCESS) * 1000})
func _licht(dt: float) -> void:
	if _morgen > 0: _morgen -= dt; if _morgen <= 0: nacht_soll = 0
	nacht = move_toward(nacht, nacht_soll, dt * .22); var so := lerpf(.17, .05, nacht) * (1.0 if sonne.shadow_enabled else 6.0); var du := Color("fac8b8").lerp(Color("55406e"), nacht); sonne.light_color = Color("fff0d6").lerp(Color("a8b8ff"), nacht)
	for m: ShaderMaterial in [w.fest, w.glas, de.mat, de.pmat, sp.kugel.material_override, himmel.material_override, meer.material_override]: m.set_shader_parameter("nacht", nacht); m.set_shader_parameter("sonne", so); m.set_shader_parameter("dunst", du)
	var p := sp.position; var L := licht_p.duplicate(); L.sort_custom(func(a: Vector3, c: Vector3) -> bool: return a.distance_squared_to(p) < c.distance_squared_to(p))
	for i in 4: var o := lampen[i]; o.visible = i < L.size() and nacht > .05; if o.visible: o.position = L[i]; o.light_energy = nacht * 1.6

# ---------- Eingabe ----------
func _notification(n: int) -> void: if n == NOTIFICATION_APPLICATION_FOCUS_OUT: spruehen = false; saugen = false; _finger.clear(); stick = Vector2.ZERO
func form_wahl(i: int) -> void: if i < formen_frei: form = i; _start = null; Sfx.play("klick")
func mat_wahl(d: int) -> void:
	var L := vorrat(); if L.is_empty(): return
	mat = L[wrapi(L.find(mat) + d, 0, L.size())]; Sfx.play("klick", -6)
func vorrat() -> Array: var L := lager.keys().filter(func(m: int) -> bool: return lager[m] > 0 or m == mat); L.sort(); return L
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch: _touch(e)
	elif e is InputEventScreenDrag:
		var r: String = _finger.get(e.index, "")
		if r == "stick":
			var d: Vector2 = (e.position - stick_o) / 52.0
			stick = Vector2(d.x, -d.y).limit_length(1.0)
			if d.length() > 1.5: stick_o = e.position - d.normalized() * 78
		elif r != "" and stand == "spiel": sp.schaue(e.relative * (.0058 if r == "blick" else .0044) * (430.0 / minf(hud.size.x, hud.size.y)))
	elif hand(): return
	elif e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or "--test" in OS.get_cmdline_user_args(): if stand == "spiel": sp.schaue(e.screen_relative * .0024)
	elif e is InputEventMouseButton:
		if stand == "spiel" and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or "--test" in OS.get_cmdline_user_args()):
			match e.button_index:
				MOUSE_BUTTON_LEFT: spruehen = e.pressed
				MOUSE_BUTTON_RIGHT: saugen = e.pressed
				MOUSE_BUTTON_WHEEL_UP: if e.pressed: mat_wahl(-1)
				MOUSE_BUTTON_WHEEL_DOWN: if e.pressed: mat_wahl(1)
		elif e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if not hud.tippe(e.position) and stand == "spiel": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE: sp.sprung = true
			KEY_1, KEY_2, KEY_3, KEY_4: if stand == "spiel": form_wahl(e.physical_keycode - KEY_1)
			KEY_E:
				if stand == "misch": mische_zu()
				elif _nah: mische_auf()
			KEY_ESCAPE: if stand == "misch": mische_zu()
			KEY_M: Sfx.toggle()
func _touch(e: InputEventScreenTouch) -> void:
	if e.pressed:
		if stand != "spiel": hud.tippe(e.position); return
		var k: String = hud.knopf_bei(e.position)
		match k:
			"spr": spruehen = true; _finger[e.index] = "spr"
			"sau": saugen = true; _finger[e.index] = "sau"
			"hopp": sp.sprung = true; _finger[e.index] = "hopp"
			"": if e.position.x < hud.size.x * .42 and not _finger.values().has("stick"): _finger[e.index] = "stick"; stick_o = e.position; stick = Vector2.ZERO
			_: hud.tippe(e.position); return
		if k == "" and not _finger.has(e.index): _finger[e.index] = "blick"
	else:
		match _finger.get(e.index, ""):
			"spr": spruehen = false
			"sau": saugen = false
			"stick": stick = Vector2.ZERO
		_finger.erase(e.index)
