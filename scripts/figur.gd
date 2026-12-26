class_name Figur
extends RefCounted
## Die Kantköpfe: eigene Blockfiguren mit gefasten Kanten, breitem Kinn, Balkenbrauen, Keiloberkörper, großen Händen und Schuhen.
## Glieder im Shader (toon.gdshader): 1/2 Oberschenkel, 9/10 Unterschenkel, 3/4 Oberarme, 11/12 Unterarme, 8 Kopf, 13 Augen, 14 Mund, 15 Oberkörper, 16 Becken
const HUEFT := Vector3(.112, .60, 0)
const KNIE := Vector3(.112, .345, 0)
const SCHULTER := Vector3(.305, 1.06, 0)
const ELLE := Vector3(.305, .83, 0)
const HALS := Vector3(0, 1.17, 0)
const HAND_Y := .60
const LANG: Array[String] = ["sturmgewehr", "schrotflinte", "scharfschuetze", "raketenwerfer", "mp", "bohrhammer"]
const NULL := Vector3.ZERO

# ---------- Aussehen ----------
static func _k(p: Vector3, s: Vector3, c: String, r := .022, top := Vector2.ONE, rot := Vector3.ZERO, ob: Variant = false) -> Array: return ["k", p, s, c, rot, ob, [r, top.x, top.y]]
static func _f(p: Vector3, s: Vector3, c: String, rot := Vector3.ZERO, ob: Variant = false) -> Array: return ["b", p, s, c, rot, ob]
static func _d(c: String, n: float) -> String: return Color(c).darkened(n).to_html(false) if n > 0 else Color(c).lightened(-n).to_html(false)

## Fehlende Angaben auswürfeln, aber für dieselbe Figur immer gleich
static var _voll: Dictionary = {}
static func voll(l: Dictionary) -> Dictionary:
	if l.has("zier"): return l
	var h0 := l.hash()
	if not _voll.has(h0):
		if _voll.size() > 300: _voll.clear()
		var n := l.duplicate(); fuelle(n); _voll[h0] = n
	return _voll[h0]
static func fuelle(l: Dictionary) -> void:
	var h := absi(hash([l.shirt, l.pants, l.hair, l.skin, l.get("frisur", 0)])); if not l.has("muster"): l["muster"] = 5 if l.get("extra", "") == "boss" else [0, 1, 2, 3, 2, 4][h % 6]
	if not l.has("zier"): l["zier"] = ["f4f4f0", "ffc533", "17212c", "d8432f", "12c8ff"][(h / 7) % 5]
	if not l.has("schuh"): l["schuh"] = ["f1f1f1", "24272e", "d8432f", "6b4326"][(h / 31) % 4]

static func teile(l: Dictionary, waffe := "") -> Array:
	l = voll(l); var sh: String = l.shirt; var pa: String = l.pants; var sk: String = l.skin; var ha: String = l.hair; var ex: String = l.get("extra", ""); var D := "1a1e25"; var W := "f7f5ee"; var zi: String = l.zier; var mu: int = l.muster; var dk := _d(sh, .2); var hu: String = l.get("hat", "")
	var b: Array = [["g", 8, HALS, _kopf(l, sk, ha, hu, ex, D)]]
	var au := [["g", 13, Vector3(0, 1.415, 0), _augen(l, ha, D)]]
	b.append_array(au); b.append(["g", 14, Vector3(0, 1.262, 0), [_f(Vector3(0, 1.262, -.232), Vector3(.13, .026, .012), "7a2f28")]])
	# Oberkörper: unten schmal, oben breit
	var o: Array = [_k(Vector3(0, .925, 0), Vector3(.385, .47, .27), sh, .03, Vector2(1.24, 1.08)), _k(Vector3(0, 1.165, 0), Vector3(.17, .06, .17), sk, .015)]
	match mu:
		1: for y: float in [.82, .93, 1.04]: var w: float = .395 + (y - .7) * .19; o.append(_f(Vector3(0, y, 0), Vector3(w, .045, .29 + (y - .7) * .03), zi))
		2: o.append(_f(Vector3(0, .93, -.139), Vector3(.12, .43, .012), zi)); o.append(_f(Vector3(-.07, .93, -.144), Vector3(.022, .44, .014), dk)); o.append(_f(Vector3(.07, .93, -.144), Vector3(.022, .44, .014), dk)); for x: float in [-.09, .09]: o.append(_k(Vector3(x, 1.135, -.115), Vector3(.12, .07, .06), dk, .012, Vector2.ONE, Vector3(0, 0, 20 * signf(x))))
		3: o.append(_k(Vector3(0, 1.125, .1), Vector3(.36, .13, .14), dk, .03)); o.append(_k(Vector3(0, .83, -.142), Vector3(.25, .12, .03), dk, .012)); for x: float in [-.045, .045]: o.append(_f(Vector3(x, 1.02, -.148), Vector3(.016, .12, .012), W))
		4: o.append(_k(Vector3(.09, 1.0, -.148), Vector3(.1, .08, .014), zi, .005)); o.append(_f(Vector3(0, .715, 0), Vector3(.4, .035, .285), dk))
		5: o.append(["t", Vector3(0, 1.0, -.146), Vector3(.05, .3, .012), W, NULL, false, [3.4, 1.0, 0.0]]); o.append(_f(Vector3(0, .98, -.156), Vector3(.05, .25, .012), l.get("krawatte", "d8a12a"))); for x: float in [-.1, .1]: o.append(_f(Vector3(x, 1.04, -.152), Vector3(.045, .22, .014), dk, Vector3(0, 0, -18 * signf(x))))
	if l.get("weste", "") != "": o.append(_k(Vector3(0, .95, 0), Vector3(.42, .38, .315), l.weste, .03, Vector2(1.16, 1.02))); o.append(_f(Vector3(0, 1.02, .164), Vector3(.3, .07, .012), W)); o.append(_k(Vector3(-.1, .87, -.162), Vector3(.11, .1, .03), _d(l.weste, .22), .01)); o.append(_k(Vector3(.1, .87, -.162), Vector3(.11, .1, .03), _d(l.weste, .22), .01))
	if l.get("kette", false): for x: float in [-1.0, 1.0]: o.append(_f(Vector3(x * .055, 1.075, -.15), Vector3(.022, .15, .018), "f2c230", Vector3(0, 0, 36 * x)))
	if l.get("kette", false): o.append(_k(Vector3(0, 1.005, -.16), Vector3(.07, .07, .025), "f2c230", .012, Vector2.ONE, Vector3(0, 0, 45)))
	b.append(["g", 15, NULL, o])
	b.append(["g", 16, NULL, [_k(Vector3(0, .635, 0), Vector3(.385, .17, .265), pa, .03), _f(Vector3(0, .712, 0), Vector3(.39, .035, .275), D), _f(Vector3(0, .712, -.14), Vector3(.06, .045, .012), "d8b13a")]])
	var so := _d(l.schuh, .55) if Color(l.schuh).get_luminance() > .5 else W
	for s: int in [0, 1]:
		var q := -1.0 if s == 0 else 1.0; var x := HUEFT.x * q; var hv := Vector3(x, HUEFT.y, 0); var kv := Vector3(x, KNIE.y, 0)
		b.append(["g", 1 + s, hv, [_k(Vector3(x, .475, 0), Vector3(.185, .31, .215), pa, .024), _k(kv, Vector3(.178, .15, .2), pa, .05)]])
		b.append(["g", 9 + s, kv, [_k(Vector3(x, .235, 0), Vector3(.17, .26, .195), pa, .022), _f(Vector3(x, .135, 0), Vector3(.18, .05, .205), _d(pa, .22)), _k(Vector3(x, .078, -.045), Vector3(.195, .125, .32), l.schuh, .028, Vector2(.94, .8)), _f(Vector3(x, .018, -.045), Vector3(.202, .036, .33), so)]])
		var ax := SCHULTER.x * q; var sv := Vector3(ax, SCHULTER.y, 0); var ev := Vector3(ax, ELLE.y, 0); var kurz: bool = mu in [0, 1] and ex != "boss" and l.get("weste", "") == ""; var un := sk if kurz else sh
		var arm: Array = [_k(Vector3(ax, .995, 0), Vector3(.155, .3, .185), sh, .026), _k(ev, Vector3(.143, .13, .165), un, .045)]
		if kurz: arm.append(_f(Vector3(ax, .868, 0), Vector3(.163, .03, .193), dk))
		elif mu == 2: arm.append(_f(Vector3(ax + q * .079, .98, 0), Vector3(.01, .28, .05), zi))
		b.append(["g", 3 + s, sv, arm])
		var u: Array = [_k(Vector3(ax, .745, 0), Vector3(.135, .2, .155), un, .02), _k(Vector3(ax, HAND_Y, 0), Vector3(.15, .15, .17), l.get("handschuh", sk), .032), _k(Vector3(ax - q * .07, .625, -.06), Vector3(.05, .085, .06), l.get("handschuh", sk), .015)]
		if not kurz: u.append(_f(Vector3(ax, .676, 0), Vector3(.15, .036, .17), dk))
		if s == 1 and waffe != "":
			for t: Array in Toon.tool_parts(waffe):
				# Lauf zeigt nach unten, wenn der Arm hängt
				var g := t.duplicate(); var r := Basis(Vector3.RIGHT, -PI / 2); g[1] = r * t[1] + Vector3(ax, HAND_Y, -.02); var e: Vector3 = (r * Basis.from_euler((t[4] if t.size() > 4 else NULL) * PI / 180.0)).get_euler() * 180.0 / PI
				if g.size() > 4: g[4] = e
				else: g.append(e)
				u.append(g)
		b.append(["g", 11 + s, ev, u])
	return b

static func _kopf(l: Dictionary, sk: String, ha: String, hu: String, ex: String, D: String) -> Array:
	var s2 := _d(sk, .1); var h2 := _d(ha, -.12)
	var k: Array = [_k(Vector3(0, 1.43, 0), Vector3(.425, .34, .4), sk, .04), _k(Vector3(0, 1.272, -.012), Vector3(.45, .165, .42), sk, .04, Vector2(.97, .97)), _k(Vector3(0, 1.35, -.232), Vector3(.075, .1, .075), s2, .018, Vector2(.75, .7))]
	for x: float in [-.22, .22]: k.append(_k(Vector3(x, 1.38, .01), Vector3(.045, .1, .09), s2, .014))
	if hu != "":
		var hd := _d(hu, .22)
		if ex == "muetze": k.append_array([_k(Vector3(0, 1.62, .005), Vector3(.455, .17, .435), hu, .05, Vector2(.86, .86)), _k(Vector3(0, 1.545, .003), Vector3(.475, .07, .455), hd, .02)])
		else: k.append_array([_k(Vector3(0, 1.605, .012), Vector3(.45, .15, .43), hu, .04, Vector2(.88, .86)), _k(Vector3(0, 1.545, -.28), Vector3(.36, .035, .2), hd, .012, Vector2.ONE, Vector3(6, 0, 0)), _k(Vector3(0, 1.69, .012), Vector3(.06, .03, .06), hd, .01), _k(Vector3(0, 1.615, -.215), Vector3(.12, .08, .02), "f7f5ee", .008, Vector2.ONE, Vector3(-10, 0, 0))])
		k.append(_k(Vector3(0, 1.48, .186), Vector3(.45, .085, .05), ha, .012)); for x: float in [-.2, .2]: k.append(_k(Vector3(x * 1.06, 1.48, .09), Vector3(.03, .085, .2), ha, .01))
	else:
		match int(l.get("frisur", 0)):
			0: k.append_array([_k(Vector3(0, 1.635, .02), Vector3(.45, .11, .42), ha, .03), _k(Vector3(0, 1.47, .19), Vector3(.45, .27, .07), ha, .02), _k(Vector3(.06, 1.69, -.05), Vector3(.3, .08, .27), h2, .025), _k(Vector3(.1, 1.61, -.2), Vector3(.2, .07, .05), h2, .015)]); for x: float in [-.212, .212]: k.append(_k(Vector3(x, 1.52, .04), Vector3(.045, .16, .3), ha, .014))
			1: k.append_array([_k(Vector3(0, 1.635, .02), Vector3(.47, .12, .44), ha, .035), _k(Vector3(0, 1.36, .2), Vector3(.48, .5, .1), ha, .03, Vector2(.95, 1)), _k(Vector3(-.09, 1.6, -.2), Vector3(.26, .08, .05), h2, .015)]); for x: float in [-.225, .225]: k.append(_k(Vector3(x, 1.4, .05), Vector3(.06, .44, .28), ha, .02))
			2: for i in 4: k.append(_k(Vector3(0, 1.67 - absf(i - 1.4) * .02, -.15 + i * .1), Vector3(.11, .19 - i * .015, .092), ha if i % 2 else h2, .02, Vector2(.7, .9)))
			3: k.append_array([_k(Vector3(0, 1.64, .03), Vector3(.54, .24, .5), ha, .09), _k(Vector3(0, 1.45, .17), Vector3(.52, .3, .2), ha, .07), _k(Vector3(.1, 1.75, .02), Vector3(.24, .1, .24), h2, .04)])
	if ex in ["brille", "boss"]: k.append_array([_k(Vector3(-.102, 1.415, -.222), Vector3(.16, .1, .03), D, .012, Vector2.ONE, NULL, .85), _k(Vector3(.102, 1.415, -.222), Vector3(.16, .1, .03), D, .012, Vector2.ONE, NULL, .85), _f(Vector3(0, 1.44, -.22), Vector3(.44, .02, .024), D)]); for x: float in [-.222, .222]: if ex in ["brille", "boss"]: k.append(_f(Vector3(x, 1.44, -.1), Vector3(.016, .02, .24), D))
	if ex == "bart": k.append_array([_k(Vector3(0, 1.225, -.06), Vector3(.462, .12, .36), ha, .03), _k(Vector3(0, 1.3, -.225), Vector3(.2, .04, .035), h2, .012), _k(Vector3(0, 1.165, -.17), Vector3(.24, .09, .12), h2, .025, Vector2(1.2, 1))])
	if ex == "maske": k.append(_k(Vector3(0, 1.275, -.015), Vector3(.465, .19, .435), D, .04))
	if ex == "boss": k.append_array([_f(Vector3(.09, 1.25, -.29), Vector3(.03, .03, .13), "6b4326", Vector3(0, -14, 0)), _f(Vector3(.106, 1.25, -.355), Vector3(.032, .032, .02), "ff7a2a", Vector3(0, -14, 0), true)])
	return k
static func _augen(l: Dictionary, ha: String, D: String) -> Array:
	var o: Array = []; var br: int = l.get("brau", 0); var neig: float = [0.0, -17.0, 10.0][br]
	for x: float in [-.098, .098]: o.append(_f(Vector3(x, 1.415, -.2), Vector3(.105, .1, .012), "ffffff")); o.append(_f(Vector3(x * .9, 1.41, -.206), Vector3(.05, .078, .012), D)); o.append(_f(Vector3(x * .9 + .012, 1.432, -.211), Vector3(.016, .02, .008), "ffffff"))
	for x: float in [-.1, .1]: o.append(_k(Vector3(x, 1.495 if br != 1 else 1.48, -.212), Vector3(.135, .036, .04), _d(ha, .1), .01, Vector2.ONE, Vector3(0, 0, neig * signf(x))))
	return o

# ---------- Bewegung ----------
## Alle Winkel laufen weich ihrem Ziel nach, der Schritt zählt nach zurückgelegtem Weg. So zuckt nichts.
var ph := randf() * TAU
var t := randf() * 9.0
var v := PackedFloat32Array()         # Hüfte L R, Schulter L R, Knie L R, Elle L R, Arm seitlich L R, Kopf nicken drehen, Auf/Ab, Neigung, Drehung, Beine drehen
var z := PackedFloat32Array()
var lid := randf_range(1, 4)
var schlag := 0.0
func _init() -> void: v.resize(16); z.resize(16)

## e: tempo, boden, vy, zielt, waffe, winkel (Laufrichtung gegen Blick), nick, dreh, plus eine Haltung: ruf, tanz, haende, winkt, faellt, sitzt, nass, redet
func takt(dt: float, e: Dictionary, m: ShaderMaterial) -> void:
	t += dt; var sp: float = e.get("tempo", 0.0); var boden: bool = e.get("boden", true); var w: String = e.get("waffe", ""); var zielt: bool = e.get("zielt", false); var wi := wrapf(e.get("winkel", 0.0), -PI, PI); var rw := 1.0
	# Rückwärts und seitwärts gehen: Hüfte dreht mit, statt über den Boden zu rutschen
	if absf(wi) > 1.75: rw = -1.0; wi = wrapf(wi + PI, -PI, PI)
	var lauf := clampf(sp / 1.7, 0, 1); var renn := clampf((sp - 3.6) / 2.6, 0, 1); ph = fmod(ph + dt * rw * minf(sp, 9) * lerpf(4.4, 2.75, renn), TAU); var s := sin(ph); var c := cos(ph); z.fill(0)
	if e.get("sitzt", false): z[0] = 1.25; z[1] = 1.25; z[4] = 1.5; z[5] = 1.5; z[2] = 1.0; z[3] = 1.0; z[6] = .25; z[7] = .25; z[13] = .2
	elif not boden:
		var auf: float = clampf(e.get("vy", 0.0) * .12, -1, 1); z[0] = .75 + auf * .25; z[1] = .1; z[4] = 1.0; z[5] = .55; z[2] = -.5 - auf * .5; z[3] = -.35 - auf * .4; z[8] = -.55; z[9] = .55; z[6] = .7; z[7] = .7; z[13] = .1
	else:
		var a := lerpf(.52, .92, renn) * lauf; z[0] = s * a + renn * .12; z[1] = -s * a + renn * .12
		# Knie beugt, wenn das Bein nach vorn schwingt
		z[4] = (maxf(0, c * rw) * lerpf(.75, 1.45, renn) + .07 + renn * .2) * lauf; z[5] = (maxf(0, -c * rw) * lerpf(.75, 1.45, renn) + .07 + renn * .2) * lauf
		z[2] = -s * a * .8; z[3] = s * a * .8; z[6] = lauf * lerpf(.22, 1.35, renn) + .1; z[7] = z[6]; z[8] = -.05; z[9] = .05; z[12] = -absf(s) * lerpf(.018, .04, renn) * lauf + sin(t * 1.9) * .005 * (1 - lauf); z[13] = renn * .2 + lauf * .03; z[14] = s * .1 * lauf; z[15] = clampf(wi, -.95, .95) * lauf; z[2] += sin(t * 1.9) * .025 * (1 - lauf)
	z[10] = e.get("nick", 0.0); z[11] = clampf(e.get("dreh", 0.0), -.9, .9)
	if zielt and w != "" and w != "schlaeger":
		z[14] = 0; z[13] *= .4; var n: float = clampf(e.get("nick", 0.0), -.9, .9) * .9
		if w in LANG: z[3] = .88 + n; z[7] = .69; z[9] = -.42; z[2] = 1.12 + n; z[6] = .45; z[8] = .62
		else: z[3] = 1.42 + n; z[7] = .15; z[9] = -.16; z[2] = 1.36 + n; z[6] = .2; z[8] = .62
	elif zielt: z[3] = 1.5 + sin(t * 13) * .8; z[7] = .6; z[2] = .8; z[6] = 1.2
	elif w in LANG and boden: z[3] = .35 + z[3] * .25; z[7] = .95; z[9] = -.5; z[2] = .75 + z[2] * .2; z[6] = .85; z[8] = .6
	if e.get("ruf", false): z[3] = 1.1; z[7] = 2.05; z[9] = -.1; z[11] = .1
	if e.get("tanz", false): z[0] = maxf(0, sin(t * 7)) * .55; z[1] = maxf(0, -sin(t * 7)) * .55; z[4] = z[0] * 1.8; z[5] = z[1] * 1.8; z[2] = 2.2 + sin(t * 7) * .55; z[3] = 2.2 - sin(t * 7) * .55; z[6] = .7; z[7] = .7; z[8] = -.25; z[9] = .25; z[11] = sin(t * 3.5) * .4; z[12] = absf(sin(t * 7)) * .04 - .04; z[14] = sin(t * 3.5) * .35
	if e.get("haende", false): z[2] = 2.75; z[3] = 2.75; z[8] = -.25; z[9] = .25; z[6] = .25; z[7] = .25
	if e.get("winkt", false): z[3] = 2.5; z[9] = .35; z[7] = .5 + sin(t * 11) * .4
	if e.get("redet", false) and not zielt and not e.get("tanz", false): z[6] += .5 + sin(t * 4.3) * .3; z[2] += .3; z[10] += sin(t * 5) * .06
	if e.get("nass", false): z[13] = .75; z[0] = s * .4 + sin(t * 7) * .35; z[1] = -z[0]; z[4] = .3; z[5] = .3; z[2] = 1.6 + sin(t * 4) * .9; z[3] = 1.6 - sin(t * 4) * .9; z[10] = .4
	if e.get("faellt", false): z[0] = .25; z[1] = -.1; z[4] = .3; z[5] = .15; z[2] = 1.6; z[3] = 2.1; z[8] = -.7; z[9] = .7
	if schlag > 0:
		# Ausholen, dann mit dem ganzen Oberkörper durchziehen
		var p := 1.0 - schlag; var h := smoothstep(0, .35, p) * (1.0 - smoothstep(.35, .62, p)); z[3] = lerpf(1.05, 2.5, h); z[7] = lerpf(.25, 1.1, h); z[14] = lerpf(.35, -.4, h); z[13] = lerpf(.22, -.05, h)
	z[10] += z[13] * .55
	for i in 16: v[i] = lerpf(v[i], z[i], 1.0 - exp(-(24.0 if schlag > 0 or i < 2 or i == 4 or i == 5 else 15.0) * dt))
	lid -= dt; if lid < -.13: lid = randf_range(1.6, 5.0)
	m.set_shader_parameter("glied", Vector4(v[0], v[1], v[2], v[3])); m.set_shader_parameter("glied3", Vector4(v[4], v[5], v[6], v[7])); m.set_shader_parameter("glied2", Vector4(v[8], v[9], v[10], v[11])); m.set_shader_parameter("koerper", Vector4(v[12], v[13], v[14], v[15]))
	m.set_shader_parameter("gesicht", Vector2(.12 if lid < 0 else 1.0, 1.0 + absf(sin(t * 12)) * 2.4 if e.get("redet", false) else 1.0))

## Lage der rechten Hand im Raum der Figur, gleiche Rechnung wie im Shader
func hand() -> Transform3D:
	var rx := func(a: float) -> Basis: return Basis(Vector3.RIGHT, a)
	var u: Basis = rx.call(v[7]) * Basis(Vector3.BACK, -v[9]); var o: Basis = rx.call(v[3]) * Basis(Vector3.BACK, v[9]); var p := u * (Vector3(SCHULTER.x, HAND_Y, 0) - ELLE) + ELLE; p = o * (p - SCHULTER) + SCHULTER
	var k: Basis = Basis(Vector3.UP, v[14]) * rx.call(-v[13]) as Basis; var w := Vector3(0, .66, 0); return Transform3D(k * o * u, k * (p - w) + w + Vector3(0, v[12], 0))
