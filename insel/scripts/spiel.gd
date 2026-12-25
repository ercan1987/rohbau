class_name Spiel
extends Node3D
## Rohbau: runde Insel. Aufsaugen, mischen, formen. Hier: Ablauf, Pistole, Formen, Aufträge, Licht, Eingabe
const FORMEN := [["strang", "Strang"], ["kuppel", "Kuppel"], ["wand", "Wand"], ["bruecke", "Brücke"], ["moebel", "Möbel"], ["turm", "Turm"], ["roehre", "Röhre"], ["stempel", "Vorlage"], ["fahrzeug", "Fahrzeug"]]
const ZUTAT := [["sand", "Sand"], ["lehm", "Lehm"], ["stein", "Stein"], ["pilz", "Leuchtpilz"], ["saft", "Blubberbeere"], ["glut", "Glutstein"], ["honig", "Honig"], ["watte", "Watte"]]
const REZEPT := {"sand+stein": Welt.BETON, "glut+sand": Welt.GLAS, "lehm+saft": Welt.GUMMI, "pilz+stein": Welt.LEUCHT, "glut+lehm": Welt.KERAMIK, "saft+sand": Welt.SEIFE, "lehm+pilz": Welt.MOOS, "honig+lehm": Welt.HONIG, "glut+honig": Welt.TURBO, "saft+watte": Welt.WOLKE, "pilz+watte": Welt.REGEN, "glut+saft": -1}
const KANN := {Welt.BETON: "Fest und glatt. Der Klassiker.", Welt.GLAS: "Durchsichtig. Gut für Fenster.", Welt.GUMMI: "Spring drauf. Je tiefer der Fall, desto höher!", Welt.LEUCHT: "Leuchtet im Dunkeln.", Welt.KERAMIK: "Glänzt wie frisch glasiert.", Welt.SEIFE: "Rutschig! Bau eine Rutsche.", Welt.MOOS: "Weich, grün und gemütlich.", Welt.HONIG: "Klebt! Damit kletterst du Wände hoch.", Welt.TURBO: "Macht Füße und Räder schnell.", Welt.WOLKE: "Macht dich federleicht.", Welt.REGEN: "Alle Farben auf einmal."}
const JE := 800                   # Menge je Mischung
const ROH := 80                   # Rohstoff je Mischung
static var frisch := false
static var test_link := ""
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
var taschen := {"pilz": 0, "saft": 0, "glut": 0, "honig": 0, "watte": 0}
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
var au := Auftraege.new()
var auftrag: int:                 # Kurzform für den laufenden Auftrag
	get: return au.nr
	set(v): au.nr = v
var _pr := 0.0
var gegraben := 0.0
var moebel_i := 0
var vorlagen: Array = []          # kopierte Bauten
var vorlage_i := 0                # 0 = neu kopieren
var eigene: Array[Fahrzeug] = []  # selbst gebaute Flitzer, höchstens drei
var rennen := Rennen.new()
var wetter := Wetter.new()
var bogen_fest := false
var besuch := ""                  # Name, wenn das hier die Insel von jemand anderem ist
var link_fehler := ""
var einst := {"grafik": 0, "blick": 1, "musik": true, "links": false, "gross": false, "vibra": true}
var tageszeit := 0.0
var nacht := 0.0
var nacht_soll := 0.0
var morgen := 0.0
var licht_p: Array[Vector3] = []
var _tief := Image.create_empty(Welt.N, Welt.N, false, Image.FORMAT_R8)
var _tief_t: ImageTexture
var sich := 0.0
var stufe := 0
var _lupe := .016
var _lahm := 0.0
var _finger := {}
var stick := Vector2.ZERO
var stick_o := Vector2.ZERO
var _nah := false
var konfetti := 0.0
var _nah_f: Fahrzeug = null
var _wisch := 0

# ---------- Aufträge ----------
var _txt := {}
var txt_t := 0.0
func texte() -> Dictionary:
	if t > txt_t or _txt.is_empty(): _txt = au.text(); txt_t = t + .3
	return _txt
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
func feier(p: Vector3) -> void:
	brumm(60)
	konfetti = 2.0; Sfx.play("sieg", -4)
	for x in leute: if x.position.distance_to(p) < 14: x.jubel = 3
	for i in 40: funke(p + Vector3(randf_range(-1.5, 1.5), 2.5, randf_range(-1.5, 1.5)), Vector3(randf_range(-2.5, 2.5), randf_range(2, 6), randf_range(-2.5, 2.5)), [Welt.GUMMI, Welt.LEUCHT, Welt.KERAMIK, Welt.SEIFE][i % 4], 1.8)
# ---------- Aufbau ----------
func mensch(n: String, f: String, hut: String, g: float, p: Vector2) -> Kiesel: var x := Kiesel.new(f, hut, g, de.mat); x.name_ = n; x.position = Vector3(p.x, w.boden(p.x, p.y), p.y); x.heim = p; add_child(x); leute.append(x); return x
func _ready() -> void:
	_browser(); add_child(w); add_child(sp); var probe := "--test" in OS.get_cmdline_user_args() and not "--sichern" in OS.get_cmdline_user_args(); var alt: bool = not frisch and not probe and (FileAccess.file_exists("user://insel2.dat") or FileAccess.file_exists("user://insel.dat"))
	w.laden("res://assets/welt/insel.bin"); add_child(de); de.bau(w); au.g = self; add_child(rennen); rennen.bau(self); add_child(wetter); wetter.bau(self)
	au.rita = mensch("Rita", "ff8a5c", "helm", 1.0, Vector2(4.6, 4.0)); au.ole = mensch("Ole", "5f8fd0", "suedwester", 1.1, Vector2(20, -15.6)); au.asch = mensch("Frau Asch", "d85a6a", "brille", 1.05, Vector2(-27.5, -15.0)); au.bruno = mensch("Bruno", "ffc53d", "imker", 1.2, Vector2(22.5, 20.5)); au.nuri = mensch("Nuri", "c9b8f5", "zopf", .8, Vector2(35, -32)); au.rita.redet = 99
	sp.bau(w, de.mat); sp.position = Vector3(7.0, w.boden(7.0, 11.8) + .1, 11.8); sp.dreh = .28
	if info.get("insel", "") != "" and not frisch: if _besuche(): alt = false      # kaputter Link: die eigene Insel laden
	if alt: _lade()
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("fac8b8"); e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var k := SphereMesh.new(); k.radius = 240; k.height = 480; k.radial_segments = 24; k.rings = 16; himmel.mesh = k; himmel.material_override = _sm("himmel"); himmel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; himmel.sorting_offset = -200; add_child(himmel)
	var pl := PlaneMesh.new(); pl.size = Vector2(620, 620); meer.mesh = pl; meer.material_override = _sm("wasser"); meer.position.y = Welt.WASSER; meer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(meer)
	for z in Welt.N: _tiefe(z)
	w.tief.clear()
	_tief_t = ImageTexture.create_from_image(_tief); (meer.material_override as ShaderMaterial).set_shader_parameter("grund", _tief_t)
	sonne.rotation_degrees = Vector3(-46, 40, 0); sonne.light_color = Color("fff0d6"); sonne.shadow_enabled = true; sonne.directional_shadow_max_distance = 45; sonne.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sonne.shadow_bias = .08; sonne.shadow_normal_bias = 2.0; add_child(sonne)
	for i in 4: var o := OmniLight3D.new(); o.omni_range = 9; o.distance_fade_enabled = true; o.distance_fade_begin = 30; o.distance_fade_length = 10; o.light_color = Color("ffdf8a"); o.light_energy = 0; o.visible = false; add_child(o); lampen.append(o)
	geist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; geist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; geist_mat.albedo_color = Color(1, 1, 1, .28); geist_mat.cull_mode = BaseMaterial3D.CULL_BACK; geist.material_override = geist_mat; geist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(geist)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var sm := SphereMesh.new(); sm.radius = .06; sm.height = .12; sm.radial_segments = 7; sm.rings = 4; mm.mesh = sm; mm.instance_count = 170; mm.visible_instance_count = 0; _tm.multimesh = mm
	var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.vertex_color_use_as_albedo = true; pm.vertex_color_is_srgb = true; _tm.material_override = pm; _tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _tm.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 70, 120)); add_child(_tm)
	add_child(tcam); tcam.fov = 50; tcam.far = 520; tcam.make_current(); var cl := CanvasLayer.new(); add_child(cl); hud.g = self; cl.add_child(hud); get_window().size_changed.connect(_fit); _fit(); hud.alt = alt
	if frisch: los()
func _sm(n: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n); return m
func _tiefe(z: int) -> void:
	for x in Welt.N:
		var y := 14
		while y > 3 and w.S[x + z * Welt.N + y * Welt.NN] > 127: y -= 1
		var i := x + z * Welt.N + y * Welt.NN; var a: int = w.S[i]; var b: int = w.S[i + Welt.NN]; var h := (y + (clampf((128.0 - a) / maxf(1, b - a), 0, 1) if b > 127 else 1.0)) * Welt.V; _tief.set_pixel(x, z, Color(clampf((h - 1.5) / 4.0, 0, 1), 0, 0))
func _browser() -> void:
	if OS.has_feature("web"):
		var j: Variant = JavaScriptBridge.eval("window.rohbau ? JSON.stringify(window.rohbau.info()) : ''", true)
		if j is String and j != "": var d: Variant = JSON.parse_string(j); if d is Dictionary: info = d
	if test_link != "": info.insel = test_link
	if "--touch" in OS.get_cmdline_user_args(): info = {"coarse": true, "dpr": 1.0}
func hand() -> bool: return info.get("coarse", false)
func _fit() -> void:
	_browser(); var f := get_window(); var px := Vector2(f.size); var css := px / float(info.get("dpr", 1.0)); var m := minf(css.x, css.y); var k := clampf(430.0 / m, .55, 1.4) if m < 620 else clampf(760.0 / m, .6, 1.2)
	f.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS; f.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND; f.content_scale_size = Vector2i(css * k); hud.safe_k = k
	get_viewport().scaling_3d_scale = clampf(sqrt((1.4 if hand() else 2.6) / (px.x * px.y / 1e6)) * [1.0, 1.0, .8, .62][mini(3, stufe)], .35, 1.0); sonne.shadow_enabled = stufe < 1 and not hand(); get_viewport().msaa_3d = Viewport.MSAA_2X if stufe < 2 else Viewport.MSAA_DISABLED
	get_viewport().mesh_lod_threshold = [2.0, 2.5, 4.0, 6.0][mini(3, stufe)] * (1.5 if hand() else 1.0)
	for h in de.halme: h.visibility_range_end = [60, 45, 32, 20][mini(3, stufe)]
	sp.cam.fov = 72 if px.x > px.y else 88
func los() -> void: stand = "spiel"; sp.cam.make_current(); au.rita.redet = 3; Sfx.song("insel" if einst.musik else ""); Sfx.loop("meer", true, -24); hud.neu_t = 0; if not hand(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func neu() -> void:
	for n in ["insel.dat", "insel.cfg", "insel2.dat", "insel2.cfg"]: DirAccess.remove_absolute("user://" + n)
	frisch = true; get_tree().reload_current_scene()

# ---------- Insel teilen ----------
func beschreibung() -> Dictionary:
	var L := []; var D := []
	for x in leute: L.append([x.position, x.hat_haus])
	for m: Dictionary in de.moebel: D.append([Moebel.ARTEN.find_custom(func(a: Array) -> bool: return a[0] == m.art), m.m, m.p, m.d])
	return {"pos": sp.position, "dreh": sp.dreh, "moebel": D, "licht": licht_p, "leute": L, "wagen": eigene.map(func(f: Fahrzeug) -> Array: return [f.bau, f.position, f.gier]), "rennen": rennen.best if rennen.hier() else {}, "bogen": bogen_fest, "kalt": de.lava_kalt > .5}
func teile() -> void:
	if not w.fertig() or jobs.size(): return
	var s := Teilen.packen(w, beschreibung()); if OS.has_feature("web"): JavaScriptBridge.eval("window.rohbau.teile('%s')" % s)
func heim() -> void: if OS.has_feature("web"): JavaScriptBridge.eval("window.rohbau.heim()")
func _besuche() -> bool:
	var d: Variant = Teilen.auspacken(w, info.insel); var c := ConfigFile.new(); if c.load("user://insel2.cfg") == OK: einst.merge(c.get_value("s", "einst", {}), true)
	if d is String: link_fehler = d; w.laden("res://assets/welt/insel.bin"); w._offen.clear(); w._geaendert.clear(); return false
	besuch = str(info.get("name", "")).strip_edges().left(20); if besuch == "": besuch = "einem Freund"
	au.nachbarn(); auftrag = Auftraege.FREI; formen_frei = FORMEN.size(); lager = {Welt.LEHM: 200, Welt.BETON: 600, Welt.GUMMI: 500, Welt.WOLKE: 400}; mat = Welt.GUMMI; w.rechne(100000000); sp.position = d.pos + Vector3(0, .2, 0); sp.dreh = d.dreh; licht_p.assign(d.licht); de.antenne.visible = false; bogen_fest = d.bogen; de.lava_kalt = 1.0 if d.kalt else 0.0
	if w.abstand(sp.position + Vector3(0, 1, 0)) < 0: sp.position.y = w.boden(sp.position.x, sp.position.z) + .1
	for i in mini(leute.size(), d.leute.size()): var x := leute[i]; x.position = d.leute[i][0]; x.hat_haus = d.leute[i][1]; x.weg = []; x.heim = Vector2(x.position.x, x.position.z)
	for e: Array in d.wagen: flitzer_neu(e[0], e[1], e[2])
	for e: Array in d.moebel: _stelle(Moebel.ARTEN[mini(e[0], Moebel.ARTEN.size() - 1)][0], clampi(e[1], 1, Welt.FARBE.size() - 1), e[2], e[3])
	if d.rennen: rennen.best = d.rennen; rennen.best.k = rennen.kennung(rennen.tore()); rennen.best.wer = besuch
	return true

# ---------- Speichern ----------
func _sichere() -> void:
	if ("--test" in OS.get_cmdline_user_args() and not "--sichern" in OS.get_cmdline_user_args()) or not w.fertig() or jobs.size() or besuch != "": return
	w.stand_sichern("user://insel2.dat"); var c := ConfigFile.new(); var L := []; var D := []; var W := []
	for x in leute: L.append([x.name_, x.position, x.hat_haus])
	for m: Dictionary in de.moebel: D.append([m.art, m.m, m.p, m.d])
	for e: Dictionary in de.dinge: if e.art == "baum" and e.weg > 0: W.append(e.p)
	for a: Array in [["lager", lager], ["taschen", taschen], ["mat", mat], ["form", form], ["frei", formen_frei], ["entdeckt", entdeckt], ["auftrag", auftrag], ["pos", sp.position], ["dreh", sp.dreh], ["leute", L], ["licht", licht_p], ["nacht", nacht_soll], ["gebaut", gebaut], ["moebel", D], ["erfolge", au.stand], ["ord", 1], ["wege", au.wege], ["blasen", de.geplatzt], ["vorlagen", vorlagen.map(_pack)], ["besucht", au.besucht], ["eigene", eigene.map(func(f: Fahrzeug) -> Array: return [_pack(f.bau), f.position, f.gier])], ["rennen", [rennen.best, rennen.siege]], ["wagen", au.stoffe], ["gegraben", gegraben], ["einst", einst], ["mischer", [de.mischer.position, de.mischer.gier]], ["kahn", [de.kahn.position, de.kahn.gier]], ["baeume", W]]: c.set_value("s", a[0], a[1])
	c.save("user://insel2.cfg")
func _pack(v: Dictionary) -> Dictionary: var o := v.duplicate(); o.erase("netz"); o.s = v.s.compress(FileAccess.COMPRESSION_ZSTD); o.m = v.m.compress(FileAccess.COMPRESSION_ZSTD); o.l = v.s.size(); return o
func _aus(v: Dictionary) -> Dictionary: v.s = v.s.decompress(v.l, FileAccess.COMPRESSION_ZSTD); v.m = v.m.decompress(v.l, FileAccess.COMPRESSION_ZSTD); return v
## Spielstände der ersten, kleineren Insel übernehmen: deren Mitte liegt genau in der neuen Welt
func _uebernimm() -> bool:
	var f := FileAccess.open_compressed("user://insel.dat", FileAccess.READ, FileAccess.COMPRESSION_ZSTD); if not f: return false
	var n := 128 * 128 * 64; var a := f.get_buffer(n); var b := f.get_buffer(n); if b.size() != n: return false
	for y in range(9, 62):
		for z in 128:
			var i := z * 128 + y * 16384; var j := 64 + (z + 64) * Welt.N + y * Welt.NN
			if a.slice(i, i + 128) == w.S.slice(j, j + 128) and b.slice(i, i + 128) == w.M.slice(j, j + 128): continue
			for x in 128:
				var wx := x * .4 - 25.6; var wz := z * .4 - 25.6
				if Vector2(wx - 32, wz - 28).length() < 20.5 or Vector2(wx + 33, wz + 27).length() < 19.5 or Vector2(wx - 35, wz + 33).length() < 14.5: continue      # hier liegen jetzt neue Inseln
				if a[i + x] > 170 and w.S[j + x] > 170: continue
				if a[i + x] != w.S[j + x] or (a[i + x] < 128 and b[i + x] != w.M[j + x]): w.S[j + x] = a[i + x]; w.M[j + x] = b[i + x]; w._melde(Vector3i(x + 64, y, z + 64), Vector3i(x + 64, y, z + 64)); w._offen[(x + 64) / 8 + (z + 64) / 8 * Welt.B + y / 8 * Welt.B * Welt.B] = true
	return true
func _lade() -> void:
	var c := ConfigFile.new(); var neu2 := FileAccess.file_exists("user://insel2.dat")
	if c.load("user://insel2.cfg" if neu2 else "user://insel.cfg") != OK or not (w.stand_laden("user://insel2.dat") if neu2 else _uebernimm()): return
	w.rechne(100000000); lager = c.get_value("s", "lager", {}); taschen.merge(c.get_value("s", "taschen", {}), true); mat = c.get_value("s", "mat", mat); form = c.get_value("s", "form", 0); formen_frei = c.get_value("s", "frei", 1); entdeckt = c.get_value("s", "entdeckt", {}); auftrag = c.get_value("s", "auftrag", 0); sp.position = c.get_value("s", "pos", sp.position) + Vector3(0, .2, 0); sp.dreh = c.get_value("s", "dreh", 0.0); licht_p.assign(c.get_value("s", "licht", [])); nacht_soll = c.get_value("s", "nacht", 0.0); nacht = nacht_soll; gebaut = c.get_value("s", "gebaut", 0); gegraben = c.get_value("s", "gegraben", 0.0); au.stand = c.get_value("s", "erfolge", {}); au.besucht = c.get_value("s", "besucht", {}); einst.merge(c.get_value("s", "einst", {}), true)
	if c.get_value("s", "ord", 0) == 0: auftrag = {9: 11, 10: 11, 12: 13}.get(auftrag, auftrag); if auftrag > 12: formen_frei = maxi(formen_frei, 6)      # Reihenfolge seit dem 25.12.2026 neu
	au.wege = c.get_value("s", "wege", {}); de.geplatzt = c.get_value("s", "blasen", 0)
	for v: Dictionary in c.get_value("s", "vorlagen", []): vorlagen.append(_aus(v))
	for e: Array in c.get_value("s", "eigene", []): flitzer_neu(_aus(e[0]), e[1], e[2])
	var re: Array = c.get_value("s", "rennen", [{}, 0]); rennen.best = re[0]; rennen.siege = re[1]; au.stoffe = c.get_value("s", "wagen", {})
	if au.vorbei(8): formen_frei = FORMEN.size()
	if au.vorbei(7): de.antenne.visible = false
	if auftrag == 8: au.boot_t = 0; de.boot.visible = true
	if au.vorbei(8): de.boot.visible = true; de.boot.position = Vector3(5, Welt.WASSER, 17.6); de.boot.rotation.y = PI + .3; au.nachbarn()
	if au.vorbei(14): de.lava_kalt = 1
	if au.vorbei(17): bogen_fest = true
	for e: Array in c.get_value("s", "leute", []): for x in leute: if x.name_ == e[0]: x.position = e[1]; x.hat_haus = e[2]; x.weg = []; x.heim = Vector2(e[1].x, e[1].z)
	for e: Array in c.get_value("s", "moebel", []): _stelle(e[0], e[1], e[2], e[3])
	for p: Vector3 in c.get_value("s", "baeume", []): for e: Dictionary in de.dinge: if e.art == "baum" and e.p.distance_to(p) < .5: e.weg = 200; e.k = 0; de.setze(e)
	for f: Array in [[de.mischer, "mischer"], [de.kahn, "kahn"]]: var q: Array = c.get_value("s", f[1], []); if q: f[0].position = q[0]; f[0].gier = q[1]; f[0].rotation.y = q[1]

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
	de.trommel.rotate_object_local(Vector3.UP, dt * (9.0 if misch_t >= 0 else .5)); de.trommel.scale = Vector3.ONE * (1 + (sin(t * 45) * .02 if misch_t >= 0 else 0.0)); ergebnis_t += dt
	if misch_t < 0: return
	misch_t += dt
	if misch_t < 1.5: return
	misch_t = -1; ergebnis_t = 0; var s := wahl.duplicate(); s.sort(); var e: int = REZEPT.get("+".join(s), -2); ergebnis = e
	for z in wahl:
		if z in ["sand", "lehm", "stein"]: lager[{"sand": Welt.SAND, "lehm": Welt.LEHM, "stein": Welt.STEIN}[z]] -= ROH
		else: taschen[z] -= 1
	wahl.clear(); misch_nr += 1; w.rueck.clear(); var p := de.mischer.position + Vector3(0, 2.6, 0)
	if e == -2:
		Sfx.play("matsch")
		lager[Welt.LEHM] = lager.get(Welt.LEHM, 0) + ROH
		for i in 25: funke(p, Vector3(randf_range(-3, 3), randf_range(2, 6), randf_range(-3, 3)), Welt.LEHM, 1.2)
	elif e == -1:
		Sfx.play("bumm"); entdeckt[-1] = true; stand = "spiel"; if not hand(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		sp.faehrt = null; var r := sp.position - de.mischer.position; r.y = 0; sp.v = r.normalized() * 9 + Vector3(0, 13, 0); hud.blitz = .8; hud.sage("KAWUMM! Das merken wir uns."); for i in 60: funke(p, Vector3(randf_range(-6, 6), randf_range(2, 10), randf_range(-6, 6)), Welt.GUMMI if i % 2 else Welt.LEUCHT, 1.5)
	else: Sfx.play("sieg" if not entdeckt.has(e) else "auftrag", -4); entdeckt[e] = true; lager[e] = lager.get(e, 0) + JE; mat = e; for i in 25: funke(p, Vector3(randf_range(-3, 3), randf_range(3, 7), randf_range(-3, 3)), e, 1.3)

# ---------- Pistole ----------
func funke(p: Vector3, v: Vector3, m: int, d := .5) -> void:
	if _teil.p.size() >= 170: return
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

## In die Luft gezielt: der Boden unter der Stelle, auf die man schaut
func _unten(a: Vector3, r: Vector3) -> Variant:
	for l: float in [7.0, 5.0, 3.5]: var b: Variant = w.strahl(a + r * l, Vector3.DOWN, 6.0); if b != null and b.y > Welt.WASSER - .6 and w.strahl(a, r, l) == null: return b
	return null
func _pistole(dt: float) -> void:
	var a := sp.auge(); var r := sp.blick(); ziel = w.strahl(a, r, 9.0); _biss -= dt; if ziel == null and FORMEN[form][0] in ["kuppel", "turm", "stempel"] and not saugen: ziel = _unten(a, r)
	if ziel == null and FORMEN[form][0] == "fahrzeug" and not saugen: ziel = _unten(a, r)
	var mu := sp.muendung.global_position
	Sfx.loop("saug", saugen, -13); Sfx.loop("spruehen", spruehen and lager.get(mat, 0) > 0 and FORMEN[form][0] in ["strang", "wand"], -13)
	(sp.kugel.material_override as ShaderMaterial).set_shader_parameter("farbe", Color(Welt.FARBE[mat])); sp.kugel.scale = sp.kugel.scale.lerp(Vector3.ONE * (.62 + .36 * minf(1, lager.get(mat, 0) / 400.0)), minf(1, dt * 6))
	var wasch := (1 if spruehen else 0) + (2 if saugen else 0)
	if wasch and wasch != _wisch: w.rueck_neu(lager)      # jede Aktion lässt sich zurücknehmen
	_wisch = wasch
	if saugen: _saug(dt, a, r, mu); return
	geist.visible = false; var f: String = FORMEN[form][0]
	if not spruehen:
		if _start != null and f in ["kuppel", "bruecke", "turm", "roehre"]: _baue_ab(f)
		if f == "moebel" and ziel != null and a.distance_to(ziel) < 6.5: _zeige_moebel(ziel)
		if f == "stempel" and vorlage_i == 0 and _start != null: _kopiere()
		if f == "fahrzeug" and _start != null: _raeder_dran()
		if f == "stempel" and vorlage_i > 0 and ziel != null: _zeige_vorlage(ziel)
		_start = null; _halt = 0; return
	if f == "fahrzeug" or (f == "stempel" and vorlage_i == 0):
		if _start == null and ziel != null: _start = ziel; _halt = 0
		if _start != null: _halt += dt; _zeige("kuppel", _start, _start, _vr() if f == "stempel" else _fr())
		return
	if lager.get(mat, 0) <= 0 and mat < 4 and roh() > 0: mat = _meist()
	if lager.get(mat, 0) <= 0: if _halt == 0: hud.sage(str(Welt.NAME[mat]) + " ist leer. " + ("Saug etwas auf" if mat < 4 else "Misch neues")); Sfx.play("nein", -8)
	if lager.get(mat, 0) <= 0: _halt += dt; _start = null; return
	sp.ruck = maxf(sp.ruck, .12 + sin(t * 40) * .05)
	match f:
		"strang":
			if _start == null: _weit = clampf(a.distance_to(ziel) - .1 if ziel != null else 3.5, 1.7, 6.5); _start = a + r * _weit; _letzt = _start; jobs.append(_job("strang", _letzt, _letzt, .5, 0)); return
			var z := a + r * _weit
			if ziel != null and a.distance_to(ziel) < _weit - .9 and a.distance_to(ziel) > 1.7: z = ziel
			for i in 2: funke(mu, (z - mu) * 3.2 + Vector3(randf() - .5, randf() - .5, randf() - .5), 100 + mat, .3)
			if z.distance_to(_letzt) > .3: var q := _letzt.move_toward(z, minf(1.6, 9 * maxf(dt, .03))); if q.distance_to(_letzt) > .1: jobs.append(_job("strang", _letzt, q, .5, 0)); _letzt = q
		"wand":
			if _start == null: if ziel != null: _start = ziel; _letzt = ziel
			if _start == null: return
			if absf(r.y) > .02:
				var l: float = (_start.y - a.y) / r.y; if l < 0 or l > 10: l = 8.0 / maxf(.3, Vector2(r.x, r.z).length())
				var z := a + r * l; z.y = _letzt.y; var d := z - _letzt; d.y = 0
				for i in 2: funke(mu, (z + Vector3(0, randf() * 2, 0) - mu) * 3, 100 + mat, .33)
				if d.length() > .5: var q := _letzt + d.limit_length(1.2); var b: Variant = w.strahl(q + Vector3(0, 1.1, 0), Vector3.DOWN, 4.0); if b != null: q.y = b.y
				if d.length() > .5: var q := _letzt + d.limit_length(1.2); var b: Variant = w.strahl(q + Vector3(0, 1.1, 0), Vector3.DOWN, 4.0); q.y = b.y if b != null else _letzt.y; jobs.append(_job("wand", _letzt, q, .38, 2.7)); _letzt = q
		"kuppel":
			if _start == null:
				if ziel == null: return
				_start = _mitte(ziel); _halt = 0
			_halt += dt; _zeige("kuppel", _start, _start, _kr()); if _halt > .4 and _kr() < 5.4 and _kr() < 1.7 + _halt * 1.9 - .3: hud.sage("Größer geht erst mit mehr " + str(Welt.NAME[mat]))
		"moebel":
			if _halt == 0 and ziel != null and a.distance_to(ziel) < 6.5: _moebel_ab(ziel)
			_halt += dt
		"stempel":
			if _halt == 0 and ziel != null: _stempel(ziel)
			_halt += dt
		"turm":
			if _start == null:
				if ziel == null: return
				_start = _mitte(ziel); _start.y = maxf(_start.y, Welt.WASSER + .25); _halt = 0
			_halt += dt; _zeige("turm", _start, _start, _th()); if _halt > .5 and _th() < 11 and _th() < 2.6 + _halt * 4.0 - .4: hud.sage("Höher geht erst mit mehr " + str(Welt.NAME[mat]))
		"roehre":
			_start = _fuss(r); _halt += dt; _zeige("roehre", _start, _ende(a, r), 1.0)
		"bruecke":
			_start = _fuss(r); _halt += dt; _zeige("bruecke", _start, _ende(a, r), 1.0)
## Kuppelradius: wächst beim Halten, höchstens so groß wie das Material reicht
func _kr() -> float: return minf(clampf(1.7 + _halt * 1.9, 1.7, 5.5), maxf(1.7, sqrt(lager.get(mat, 0) / 58.0)))
## Turmhöhe über dem Boden
func _th() -> float: return minf(clampf(2.6 + _halt * 4.0, 2.6, 11.5), maxf(2.6, lager.get(mat, 0) / 125.0))
## Kuppel über einem Bewohner automatisch auf ihn ausrichten
func _mitte(p: Vector3, weit := 2.6) -> Vector3:
	for x in leute: if Vector2(x.position.x - p.x, x.position.z - p.z).length() < weit: return x.position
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
	if f == "kuppel": jobs.append(_job("kuppel", _start, _start, .37, _kr())); brumm(30); Sfx.play("kuppel", -3)
	elif f == "turm": var j := _job("turm", _start, sp.position, .37, _th()); j.b.y = j.a.y; jobs.append(j); _letzter_turm = {"m": _start, "t": Vector3(sp.position.x - _start.x, 0, sp.position.z - _start.z).normalized()}; Sfx.play("kuppel", -3, .8)
	else:
		var e := _ende(sp.auge(), sp.blick()); var l := Vector2(e.x - _start.x, e.z - _start.z).length()
		if l < 1.5: hud.sage("Weiter weg zielen und dann loslassen"); return
		if f == "bruecke": jobs.append(_job("bruecke", _start, e + Vector3(0, .1, 0), .45, .95))
		else:
			for d: Dictionary in de.dinge:      # Pflanzen in der Röhre weichen
				if d.weg <= 0 and Geometry3D.get_closest_point_to_segment(d.p, _start, e).distance_to(d.p) < 1.7: d.weg = 200.0; d.k = 0.0; de.setze(d)
			for i in 9: de.maehe((_start as Vector3).lerp(e, i / 8.0), 1.6)
			jobs.append(_job("roehre", _start + Vector3(0, 1.25, 0), e + Vector3(0, 1.1, 0), .37, 0))
		Sfx.play("kuppel", -3)
# ---------- Vorlagen: Gebautes kopieren und noch mal hinstellen ----------
func _vr() -> float: return clampf(1.4 + _halt * 2.4, 1.4, 6.5)
func _kopiere() -> void:
	var wer: Variant = null
	for x in leute: if x.hat_haus and x.position.distance_to(_start) < _vr(): wer = Vector3(x.heim.x, x.position.y, x.heim.y); break
	var v: Variant = w.kopiere(_start, _vr(), wer)
	if v == null: hud.sage("Hier steht nichts Gebautes"); Sfx.play("nein", -6); return
	vorlagen.append(v); if vorlagen.size() > 8: vorlagen.pop_front()
	vorlage_i = vorlagen.size(); Sfx.play("auftrag", -4); hud.sage("Kopiert! Jetzt woanders hinstellen"); brumm(30)
	for i in 20: funke((_start as Vector3) + Vector3(randf_range(-2, 2), randf_range(0, 3), randf_range(-2, 2)), Vector3(0, 2, 0), Welt.LEUCHT, .8)
func _viertel() -> int: return posmod(roundi(sp.dreh / (PI / 2)), 4)
func _zeige_vorlage(p: Vector3) -> void:
	var v: Dictionary = vorlagen[vorlage_i - 1]; if not v.has("netz"): v.netz = Welt.vorschau(v)
	p = ((_mitte(p, 3.6) - Welt.O) / Welt.V).round() * Welt.V + Welt.O; geist.visible = true; geist.mesh = v.netz; geist_mat.albedo_color = Color(Color(Welt.FARBE[mat]).lightened(.3), .4 + sin(t * 7) * .06); geist.transform = Transform3D(Basis(Vector3.UP, _viertel() * PI / 2), p)
func _stempel(p: Vector3) -> void:
	var v: Dictionary = vorlagen[vorlage_i - 1]; var tausch := {}; var kosten := {}
	for m: int in v.n:
		var zu := mat if m == v.haupt else m; var k := ceili(v.n[m] * .6)
		if zu != mat and lager.get(zu, 0) - kosten.get(zu, 0) < k: zu = mat
		tausch[m] = zu; kosten[zu] = kosten.get(zu, 0) + k
	for m: int in kosten: if lager.get(m, 0) < kosten[m]: hud.sage("Dafür fehlen noch %d %s" % [kosten[m] - lager.get(m, 0), Welt.NAME[m]]); Sfx.play("nein", -6); return
	var q := _mitte(p, 3.6); var n := w.stemple(v, q, _viertel(), tausch)
	if n < 10: hud.sage("Hier ist kein Platz"); Sfx.play("nein", -6); return
	for m: int in kosten: lager[m] -= kosten[m]
	gebaut += n; de.maehe(q, v.g * Welt.V * .5); au.neuer_bau("stempel", mat, q, n); Sfx.play("kuppel", -2, 1.1); sp.ruck = .5; brumm(40)
	for i in 30: var a := randf() * TAU; funke(q + Vector3(cos(a), .2, sin(a)) * v.g * Welt.V * .5, Vector3(cos(a), 2.5, sin(a)), mat, .8)
# ---------- Fahrzeuge ----------
func wagen() -> Array[Fahrzeug]: var L: Array[Fahrzeug] = [de.mischer, de.kahn]; L.append_array(eigene); return L
func _fr() -> float: return clampf(1.3 + _halt * 1.5, 1.3, 3.4)
func _raeder_dran() -> void:
	for x in leute: if x.hat_haus and Vector2(x.heim.x - _start.x, x.heim.y - _start.z).length() < _fr() + 1.5: hud.sage("Das ist das Haus von %s!" % x.name_); Sfx.play("nein", -6); return
	var v: Variant = w.kopiere(_start, _fr(), null, 6)
	if v == null: hud.sage("Sprüh erst einen Klecks, dann kommen Räder dran"); Sfx.play("nein", -6); return
	w.rueck.clear(); w.entferne(v); w.rueck.clear(); var f := flitzer_neu(v, Welt.O + Vector3(v.ort) * Welt.V, wrapf(sp.dreh + PI, -PI, PI)); f.vy = 5; f.position.y += .4; f.luft = true; licht_p = licht_p.filter(func(q: Vector3) -> bool: return q.distance_to(_start) > _fr() + 1.2)
	Sfx.play("sieg", -5, 1.2); Sfx.play("hupe", -6, 1.4); brumm(60); hud.sage("%s! %s" % [f.fahrname(), Fahrzeug.EIGEN.get(v.haupt, Fahrzeug.EIGEN[Welt.BETON])[2]]); au.wagen_da(v.haupt)
	for i in 40: var a := randf() * TAU; funke(_start + Vector3(cos(a), .3, sin(a)) * 1.5, Vector3(cos(a) * 3, randf_range(2, 6), sin(a) * 3), [v.haupt, Welt.LEUCHT][i % 2], 1.0)
func flitzer_neu(v: Dictionary, p: Vector3, d: float) -> Fahrzeug:
	var f := Fahrzeug.flitzer(w, v, d, de.mat); f.position = p; add_child(f); eigene.append(f)
	if eigene.size() > 3: var alt: Fahrzeug = eigene[0] if eigene[0] != sp.faehrt else eigene[1]; zerlege(alt)
	return f
func zerlege(f: Fahrzeug) -> void:
	for m: int in f.bau.n: lager[m] = lager.get(m, 0) + int(f.bau.n[m] * .6)
	for i in 24: funke(f.position + Vector3(randf_range(-1, 1), randf_range(.3, 1.6), randf_range(-1, 1)), Vector3(randf_range(-3, 3), randf_range(1, 5), randf_range(-3, 3)), f.bau.haupt, .9)
	eigene.erase(f); f.queue_free()
## Kurzes Brummen am Handy
func brumm(ms: int) -> void: if hand() and einst.vibra: Input.vibrate_handheld(ms)
# ---------- Möbel ----------
func _zeige_moebel(p: Vector3) -> void:
	geist.visible = true; geist.mesh = Moebel.bau(Moebel.ARTEN[moebel_i][0]); geist_mat.albedo_color = Color(Color(Welt.FARBE[mat]).lightened(.3), .4 + sin(t * 7) * .06); geist.transform = Transform3D(Basis(Vector3.UP, _md()), Vector3(p.x, p.y, p.z))
func _md() -> float: return snappedf(sp.dreh, PI / 8)
func _moebel_ab(p: Vector3) -> void:
	if lager.get(mat, 0) < 20: return
	lager[mat] -= 20; _stelle(Moebel.ARTEN[moebel_i][0], mat, p, _md()); Sfx.play("plopp", -2, .8); for i in 14: funke(p + Vector3(0, .5, 0), Vector3(randf_range(-2, 2), randf_range(1, 4), randf_range(-2, 2)), mat, .7)
func _stelle(art: String, m: int, p: Vector3, d: float) -> void:
	if not _mmat.has(m): var q := de.mat.duplicate() as ShaderMaterial; q.set_shader_parameter("farbe", Color(Welt.FARBE[m])); _mmat[m] = q
	var n := MeshInstance3D.new(); n.mesh = Moebel.bau(art); n.material_override = _mmat[m]; n.position = p; n.rotation.y = d; n.visibility_range_end = 45; add_child(n); de.moebel.append({"n": n, "art": art, "m": m, "p": p, "d": d}); if art == "lampe": licht_p.append(p + Vector3(0, 1.3, 0))
var _mmat := {}
func moebel_wechsel(d := 1) -> void:
	if FORMEN[form][0] == "stempel": vorlage_i = wrapi(vorlage_i + d, 0, vorlagen.size() + 1); Sfx.play("klick"); return
	moebel_i = wrapi(moebel_i + d, 0, Moebel.ARTEN.size()); Sfx.play("klick")
func zurueck() -> void:
	if jobs.size() or saugen or spruehen: return
	var r := w.rueck_nimm()
	if r.is_empty(): hud.sage("Nichts zum Zurücknehmen"); return
	lager = r.lager.duplicate() if misch_nr == r.get("misch", misch_nr) else lager; Sfx.play("plopp", -4, .7); hud.sage("Zurückgenommen"); licht_p = licht_p.filter(func(q: Vector3) -> bool: return w.abstand(q - Vector3(0, .8, 0)) < .6 or de.moebel.any(func(m: Dictionary) -> bool: return m.art == "lampe" and m.p.distance_to(q) < 1.6))
var misch_nr := 0
var _letzter_turm := {}
func _zeige(f: String, a: Vector3, b: Vector3, r: float) -> void:
	geist.visible = true; geist_mat.albedo_color = Color(Color(Welt.FARBE[mat]).lightened(.2), .30 + sin(t * 7) * .06)
	if f == "kuppel": if not geist.mesh is SphereMesh: geist.mesh = SphereMesh.new()
	if f in ["turm", "roehre"]: if not geist.mesh is CylinderMesh: var c := CylinderMesh.new(); c.top_radius = 1; c.bottom_radius = 1; c.height = 1; c.radial_segments = 24; c.rings = 0; geist.mesh = c
	if f == "bruecke": if not geist.mesh is BoxMesh: geist.mesh = BoxMesh.new()
	if f == "turm": geist.transform = Transform3D(Basis.from_scale(Vector3(2.7, r + .9, 2.7)), a + Vector3(0, r * .5, 0)); return
	if f == "roehre": var q := b + Vector3(0, 1.1, 0) - a - Vector3(0, 1.25, 0); var n := q.normalized(); var x := n.cross(Vector3.UP).normalized() if absf(n.y) < .98 else Vector3.RIGHT; geist.transform = Transform3D(Basis(x * 1.9, q, x.cross(n) * 1.9), a + Vector3(0, 1.25, 0) + q * .5); return
	if f == "kuppel": geist.transform = Transform3D(Basis.from_scale(Vector3.ONE * r * 2.08), a)
	else: var d := b - a; var l := maxf(.1, d.length()); var z := d / l; var x := Vector3.UP.cross(z).normalized() if absf(z.y) < .98 else Vector3.RIGHT; geist.transform = Transform3D(Basis(x * 1.9, z.cross(x) * .4, z * l), (a + b) * .5 + Vector3(0, l * .06, 0))
func _baue() -> void:
	var t0 := Time.get_ticks_usec(); var us := 3000
	while jobs.size():
		var j: Dictionary = jobs[0]; var n := w.auftrag(j.f, j.a, j.b, j.r, j.h, j.m, j.y, j.y); gebaut += n; lager[j.m] = maxi(0, lager.get(j.m, 0) - ceili(n * .6))
		if j.f == "kuppel" and n > 0: for i in 3: var a := randf() * TAU; var q := sqrt(maxf(0, j.h * j.h - pow(j.y - j.a.y, 2))) * Welt.V; funke(Welt.O + j.a * Welt.V + Vector3(cos(a) * q, (j.y - j.a.y) * Welt.V, sin(a) * q), Vector3(cos(a), 1.5, sin(a)), j.m, .5)
		if n > 0 and j.m == Welt.LEUCHT and not licht_p.any(func(q: Vector3) -> bool: return q.distance_to(j.p) < 2.5): licht_p.append(j.p + Vector3(0, .8, 0))
		if j.y == int(j.a.y): de.maehe(j.p, j.h * Welt.V if j.f == "kuppel" else 2.8 if j.f == "turm" else 1.4 if j.f == "roehre" else 1.0)
		j.y += 1; if lager[j.m] <= 0 and n > 0: j.y = 999; hud.sage(str(Welt.NAME[j.m]) + " ist leer")
		j.n = j.get("n", 0) + n
		if j.y > j.y1: jobs.pop_front(); if j.n > 0: au.neuer_bau(j.f, j.m, j.p, j.n)
		if j.y <= j.y1 and j.f in ["kuppel", "turm"]: break      # eine Schicht je Bild: man sieht sie wachsen
		if Time.get_ticks_usec() - t0 > us: break

func _saug(dt: float, a: Vector3, r: Vector3, mu: Vector3) -> void:
	geist.visible = false; _start = null; sp.ruck = maxf(sp.ruck, .1 + sin(t * 50) * .06); var best := {}; var bd := 99.0
	for e: Dictionary in de.dinge:
		if e.weg > 0 or absf(e.a.x - a.x) > 8 or absf(e.a.z - a.z) > 8: continue
		var baum: bool = e.art == "baum"; var c: Vector3 = e.a + Vector3(0, .3 if not baum else 2.2 * e.s, 0); var l := (c - a).dot(r); if l < 0 or l > 6.5: continue
		var q := (a + r * l).distance_to(c); if q < (.6 if not baum else 1.0) and l < bd and (ziel == null or a.distance_to(ziel) > l - 1.2): bd = l; best = e
	for e: Dictionary in de.schafe:
		if e.wolle < .9: continue
		var c: Vector3 = e.n.position + Vector3(0, .6, 0); var l := (c - a).dot(r); if l > 0 and l < 6 and (a + r * l).distance_to(c) < .75 and l < bd + 2.0: bd = l; best = e      # Tiere vor Pflanzen
	for e: Dictionary in de.moebel:
		var c: Vector3 = e.p + Vector3(0, .5, 0); var l := (c - a).dot(r); if l > 0 and l < 5.5 and (a + r * l).distance_to(c) < .5 and l < bd: bd = l; best = e
	for f in eigene:
		var c: Vector3 = f.position + Vector3(0, f.hoch * .45, 0); var l := (c - a).dot(r); if l > 0 and l < 7 and (a + r * l).distance_to(c) < maxf(f.lang, f.breit) * .8 and l < bd: bd = l; best = f.get_meta("e", {"wagen": f, "n": f}); f.set_meta("e", best)
	if best:
		best.zug = best.get("zug", 0.0) + dt * (1.1 if best.get("art", "") == "baum" else .8 if best.has("wagen") else 1.8)
		if best.has("wagen"): best.n.rotation.z = sin(t * 40) * .08
		elif best.has("wolle"): best.n.get_child(1).scale = Vector3.ONE * (1 - best.zug * .8); best.n.rotation.z = sin(t * 40) * .1
		elif best.has("n"): best.n.rotation.z = sin(t * 38) * .12
		else: best.a = best.a + (mu - best.a).normalized() * dt * 3 * best.zug; best.wach = true; de.setze(best, sin(t * 38) * .12)
		if best.zug >= 1:
			brumm(20)
			best.zug = 0; Sfx.play("plopp")
			if best.has("wagen"): zerlege(best.wagen); hud.sage("Zerlegt. Das Material ist wieder da")
			elif best.has("wolle"): best.wolle = 0.0; best.n.rotation.z = 0; taschen.watte += 1; hud.plus("watte"); Sfx.play("maeh", -4); au.erfolg("schaf", au.stand.get("schaf", 0) + 1)
			elif best.has("n"): lager[best.m] = lager.get(best.m, 0) + 20; best.n.queue_free(); de.moebel.erase(best); licht_p = licht_p.filter(func(q: Vector3) -> bool: return best.art != "lampe" or q.distance_to(best.p) > 1.6)
			elif best.art == "baum":
				taschen.saft += 1; best.weg = 200.0; best.k = 0.0; de.setze(best); hud.sage("Blubberbeeren aus dem Baum!")
				for i in 14: funke(best.p + Vector3(randf() - .5, 2.4 + randf(), randf() - .5), Vector3(randf_range(-2, 2), 2, randf_range(-2, 2)), Welt.GUMMI, .8)
			else: taschen[best.art] += 1; best.weg = 45.0; best.k = 0.0; de.setze(best); hud.plus(best.art)
		return
	if ziel == null or a.distance_to(ziel) > 7.5: return
	# Niemandem den Boden unter den Füßen wegziehen
	for x in leute: if Vector2(ziel.x - x.position.x, ziel.z - x.position.z).length() < 1.7 and ziel.y < x.position.y + .35: return
	for i in 2: var q: Vector3 = ziel + Vector3(randf() - .5, randf() * .4, randf() - .5); funke(q, (mu - q) * 3.0, 100 + maxi(1, w.stoff(ziel - r * -.2)), .32)
	if _biss <= 0:
		brumm(8); _biss = .1; var o := w.saug(ziel - r * .3, .95); de.maehe(ziel, 1.3)
		for m: int in o: var k: int = Welt.ROHVON.get(m, m); gegraben += o[m] * 2; lager[k] = lager.get(k, 0) + o[m] * 2
		au.erfolg("grab", gegraben)
		if mat < 4 and (lager.get(mat, 0) < 40 or auftrag == 0): mat = _meist()
		licht_p = licht_p.filter(func(q: Vector3) -> bool: return q.distance_to(ziel) > 1.6 or w.abstand(q - Vector3(0, .8, 0)) < .3 or de.moebel.any(func(m: Dictionary) -> bool: return m.art == "lampe" and m.p.distance_to(q) < 1.6))

# ---------- Ablauf ----------
func _process(dt: float) -> void:
	dt = minf(dt, .05); t += dt; _lupe = lerpf(_lupe, dt, .05)
	if stand == "titel":
		var a := t * .07 + .5; tcam.position = Vector3(cos(a) * 38, 19 + sin(t * .2), sin(a) * 38); tcam.look_at(Vector3(0, 6.2, 0)); himmel.position = tcam.position
	else:
		if stand == "spiel":
			var k := Vector2(Input.get_axis("ui_left", "ui_right"), 0) * 0.0
			if not hand(): k = Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), int(Input.is_physical_key_pressed(KEY_W)) - int(Input.is_physical_key_pressed(KEY_S)))
			if k == Vector2.ZERO: k = stick
			sp.will = k; _pistole(dt)
		else: sp.will = Vector2.ZERO; Sfx.loop("saug", false); Sfx.loop("spruehen", false)
		sp.links = -1.0 if einst.links else 1.0; sp.benutzt = spruehen or saugen; sp.schritt(dt); himmel.position = sp.position; _umfeld(dt); _platz(dt); _pr += dt
		if _pr > .5: _pr = 0; au.pruefe()
		rennen.schritt(dt); wetter.schritt(dt); au.schritt(dt); sich += dt; if sich > 20 and w.fertig() and jobs.is_empty(): sich = 0; _sichere()
		if t > 5 and einst.grafik == 0 and not "--test" in OS.get_cmdline_user_args():
			_lahm = _lahm + dt if _lupe > 1 / 40.0 else maxf(0, _lahm - dt)
			if _lahm > 2.5 and stufe < 3: stufe += 1; _lahm = 0; _fit()
	var tb := Time.get_ticks_usec(); _baue(); w.rechne(maxi(1500, 4500 - (Time.get_ticks_usec() - tb)));      # zusammen höchstens etwa 4,5 ms je Bild
	_mische(dt); _funken(dt); konfetti -= dt
	if info.get("werte", false) and Engine.get_process_frames() % 20 == 0: JavaScriptBridge.eval("window.rohbauWerte=" + werte())
	var ich := sp.position if stand != "titel" else Vector3(0, 14, 0); de.schritt(dt, ich, nacht); for x in leute: x.schritt(dt, w, ich)
	_licht(dt)
	if w.tief.size() and w.fertig():
		for z: int in w.tief.keys().slice(0, 4): _tiefe(z); w.tief.erase(z)
		if w.tief.is_empty(): _tief_t.update(_tief)
## Beerenblasen: platt fahren oder dagegen hüpfen
func _platz(dt: float) -> void:
	var f := sp.faehrt != null and sp.faehrt != de.kahn
	for p in de.blasen_schritt(dt, t, au.nr == 10 or au.vorbei(10), sp.position + Vector3(0, -.6, 0) + (sp.faehrt.vorn() if f else Vector3(0, 1.4, 0)), 3.0 if f else 1.7):
		taschen.saft += 1; hud.sage(["Platsch! Eine Beere!", "Und noch eine!", "Blubb!", "Volltreffer!"][de.geplatzt % 4]); Sfx.play("plopp", 0, .7 + de.geplatzt % 5 * .12); Sfx.play("matsch", -8, 1.5); sp.ruck = .4; brumm(35); au.erfolg("blasen", de.geplatzt)
		for i in 34: funke(p, Vector3(randf_range(-5, 5), randf_range(1, 7), randf_range(-5, 5)), Welt.GUMMI, 1.1)
## Fahrzeuge in der Nähe, Lava, Stupser, höchster Bau
func _umfeld(dt: float) -> void:
	_nah = (sp.position.distance_to(de.mischer.position) < 4.6 if not sp.faehrt else sp.faehrt == de.mischer); _nah_f = null
	for f in wagen(): if f.art == "flitzer" or (f == de.kahn and au.vorbei(6)) or (f == de.mischer and au.vorbei(9)): if sp.position.distance_to(f.position) < (4.2 if f == de.mischer else 3.6 if f == de.kahn else 1.8 + maxf(f.lang, f.breit)) and (_nah_f == null or f.position.distance_to(sp.position) < _nah_f.position.distance_to(sp.position)): _nah_f = f
	if sp.faehrt == null and de.heiss(sp.position): sp.v.y = 12; sp.steht = false; sp.v.x *= -.6; sp.v.z *= -.6; sp.ruck = 1; hud.blitz = .25; hud.sage("Heiß! Heiß! Heiß!"); Sfx.play("zisch")
	var fz := sp.faehrt if sp.faehrt else de.mischer
	if absf(fz.tempo) > 1.5 and fz.art != "kahn": for x in leute: var d := x.position - fz.position; d.y = 0; if d.length() < .5 + fz.lang and x.platz.is_empty(): x.stups = d.normalized() * (3 + absf(fz.tempo) * .6); x.jubel = .5; x.satz = ["He!", "Hoppla!", "Bremse links!"][randi() % 3]; x.satz_t = 1.6
	if sp.faehrt and sp.faehrt.art == "flitzer" and sp.faehrt.bau.haupt == Welt.REGEN and absf(sp.faehrt.tempo) > 3: funke(sp.faehrt.position - sp.faehrt.vorn() * sp.faehrt.lang + Vector3(randf_range(-.6, .6), .5, randf_range(-.6, .6)), Vector3(0, 1.5, 0), [Welt.GUMMI, Welt.LEUCHT, Welt.KERAMIK, Welt.TURBO, Welt.MOOS][randi() % 5], 1.2)
	for f in wagen(): if f != sp.faehrt and (absf(f.tempo) > .05 or f.luft or (f.position.distance_to(sp.position) < 14 and (f == de.kahn or Engine.get_process_frames() % 8 == 0))): f.schritt(dt, 0, 0)      # stehende Wagen nur ab und zu prüfen
	Sfx.loop("motor", sp.faehrt != null, -20 + minf(8, absf(sp.faehrt.tempo) * .6) if sp.faehrt else -20)
	if au.vorbei(14): de.lava_kalt = move_toward(de.lava_kalt, 1, dt * .3)
	de.lava_mat.set_shader_parameter("kalt", de.lava_kalt)
	if sp.steht and w.stoff(sp.position - Vector3(0, .1, 0)) in [5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]: au.erfolg("turm", sp.position.y - Welt.WASSER)
func steig() -> void:
	if sp.faehrt:
		var f := sp.faehrt; var q := Vector3(cos(f.gier), 0, -sin(f.gier)); sp.faehrt = null; var best := f.position + Vector3(0, 2.6, 0)
		for d: Vector3 in [q * (f.breit + 1.3), -q * (f.breit + 1.3), f.vorn() * (f.lang + 1.3), -f.vorn() * (f.lang + 1.3)]: var b: Variant = w.strahl(f.position + d + Vector3(0, 2.2, 0), Vector3.DOWN, 5.0); if b != null and b.y > Welt.WASSER - .3 and w.abstand(b + Vector3(0, 1.0, 0)) > .3: best = b + Vector3(0, .1, 0); break
		sp.position = best; sp.v = Vector3.ZERO; Sfx.play("tuer")
	elif _nah_f: sp.faehrt = _nah_f; sp.dreh = wrapf(_nah_f.gier + PI, -PI, PI); sp.neig = -.12; Sfx.play("tuer"); Sfx.play("hupe", -6); hud.sage("Links lenken und Gas geben" if hand() else "WASD fahren, Leertaste %s, F aussteigen" % ("springen" if sp.faehrt.art == "flitzer" else "hupen"))
func hopp() -> void:
	if sp.faehrt and sp.faehrt.art == "flitzer":
		if sp.faehrt.huepf(): Sfx.play("boing" if sp.faehrt.P.sprung > 8 else "hopp", -5)
	elif sp.faehrt:
		Sfx.play("hupe" if sp.faehrt == de.mischer else "tut", -4)
		for x in leute: if x.position.distance_to(sp.position) < 10: x.jubel = .8
	else: sp.sprung = true
func stelle_ein(n: String) -> void:
	Sfx.play("klick")
	match n:
		"grafik": einst.grafik = (einst.grafik + 1) % 3; stufe = [0, 0, 2][einst.grafik]; _fit()
		"blick": einst.blick = (einst.blick + 1) % 3
		"links", "gross", "vibra": einst[n] = not einst[n]; brumm(30)
		"musik": einst.musik = not einst.musik; Sfx.song("insel" if einst.musik else "")
	sich = maxf(sich, 17)
func werte() -> String: return JSON.stringify({"bild": _lupe * 1000, "netz": w.ms, "stufe": stufe, "auftrag": auftrag, "stand": stand, "rufe": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "cpu": Performance.get_monitor(Performance.TIME_PROCESS) * 1000})
func _licht(dt: float) -> void:
	if morgen > 0:
		morgen -= dt
		if morgen <= 0: nacht_soll = 0; tageszeit = 0
	elif au.vorbei(5) and au.fest < 0 and stand != "titel":
		tageszeit += dt; if tageszeit > 330: tageszeit = 0
		nacht_soll = 1.0 if tageszeit > 245 else 0.0
	nacht = move_toward(nacht, nacht_soll, dt * .22); var so := lerpf(.17, .05, nacht) * (1 - wetter.regen * .55) * (1.0 if sonne.shadow_enabled else 6.0); var du := Color("fac8b8").lerp(Color("c9c4cf"), wetter.regen * .8).lerp(Color("55406e"), nacht); sonne.light_color = Color("fff0d6").lerp(Color("a8b8ff"), nacht)
	if absf(wetter.regen - _rz) > .002: _rz = wetter.regen; (himmel.material_override as ShaderMaterial).set_shader_parameter("regen", _rz); _nz = -1
	if absf(nacht - _nz) < .002 and so == _soz and _mmat.size() + eigene.size() == _mz: _lampen(); return      # nichts geändert: Karte in Ruhe lassen
	_nz = nacht; _soz = so; _mz = _mmat.size() + eigene.size()
	for m: ShaderMaterial in _mmat.values() + Welt._lose + [w.fest, w.glas, de.mat, de.pmat, de.halme[0].material_override, de.halme[1].material_override, de.halme[2].material_override, sp.kugel.material_override, himmel.material_override, meer.material_override]: m.set_shader_parameter("nacht", nacht); m.set_shader_parameter("sonne", so); m.set_shader_parameter("dunst", du)
	_lampen()
var _nz := -1.0
var _rz := -1.0
var _soz := -1.0
var _mz := -1
func _lampen() -> void:
	if nacht < .05:
		if lampen[0].visible: for o in lampen: o.visible = false
		return
	var p := sp.position; var L := licht_p.duplicate(); L.sort_custom(func(a: Vector3, c: Vector3) -> bool: return a.distance_squared_to(p) < c.distance_squared_to(p))
	for i in 4: var o := lampen[i]; o.visible = i < L.size() and nacht > .05; if o.visible: o.position = L[i]; o.light_energy = nacht * 1.6

# ---------- Eingabe ----------
func _notification(n: int) -> void: if n == NOTIFICATION_APPLICATION_FOCUS_OUT: spruehen = false; saugen = false; _finger.clear(); stick = Vector2.ZERO
func form_wahl(i: int) -> void:
	if i >= formen_frei: return
	if form == i and FORMEN[i][0] in ["moebel", "stempel"]: moebel_wechsel(); return
	form = i; _start = null; Sfx.play("klick"); hud.sage(FORMEN[i][1])
func buch_auf() -> void: stand = "buch"; spruehen = false; saugen = false; stick = Vector2.ZERO; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Sfx.play("tuer")
func buch_zu() -> void:
	stand = "spiel"; Sfx.play("klick")
	if not hand(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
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
		elif r != "" and stand == "spiel": sp.schaue(e.relative * [.7, 1.0, 1.4][einst.blick] * (.0058 if r == "blick" else .0044) * (430.0 / minf(hud.size.x, hud.size.y)))
	elif hand(): return
	elif e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or "--test" in OS.get_cmdline_user_args(): if stand == "spiel": sp.schaue(e.screen_relative * .0024 * [.7, 1.0, 1.4][einst.blick])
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
			KEY_SPACE: hopp()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9: if stand == "spiel": form_wahl(e.physical_keycode - KEY_1)
			KEY_E:
				if stand == "misch": mische_zu()
				elif _nah: mische_auf()
			KEY_ESCAPE, KEY_TAB:
				if stand == "misch": mische_zu()
				elif stand == "buch": buch_zu()
				elif stand == "spiel": buch_auf()
			KEY_F: if stand == "spiel": steig()
			KEY_Z, KEY_R, KEY_Y: if stand == "spiel": zurueck()
			KEY_M: Sfx.toggle()
func _touch(e: InputEventScreenTouch) -> void:
	if e.pressed:
		if stand != "spiel": hud.tippe(e.position); return
		var k: String = hud.knopf_bei(e.position)
		match k:
			"spr": spruehen = true; _finger[e.index] = "spr"
			"sau": saugen = true; _finger[e.index] = "sau"
			"hopp": hopp(); brumm(12); _finger[e.index] = "hopp"
			"": if (e.position.x < hud.size.x * .42 if not einst.links else e.position.x > hud.size.x * .58) and not _finger.values().has("stick"): _finger[e.index] = "stick"; stick_o = e.position; stick = Vector2.ZERO
			_: hud.tippe(e.position); return
		if k == "" and not _finger.has(e.index): _finger[e.index] = "blick"
	else:
		match _finger.get(e.index, ""):
			"spr": spruehen = false
			"sau": saugen = false
			"stick": stick = Vector2.ZERO
		_finger.erase(e.index)
