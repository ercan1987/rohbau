class_name Fahrzeug
extends Node3D
## Betonmischer, Kahn (nur auf Wasser) und Flitzer: selbst Gebautes auf Rädern, der Hauptstoff bestimmt das Fahrgefühl. Vorne ist +z
var art := "mischer"
var w: Welt
var tempo := 0.0
var gier := 0.0
var vy := 0.0
var luft := false
var strecke := 0.0
var achsen: Array[Node3D] = []
var rumms := 0.0
var _neig := Vector2.ZERO
var nass := false
# Maße und Fahrgefühl. Voreinstellung ist der Mischer
var lang := 2.1                   # halbe Länge ohne Stoßstange
var breit := .9
var radv := 1.6
var radh := -1.4
var P := {"voll": 11.5, "zug": 5.5, "haft": 1.0, "sprung": 0.0, "fall": 20.0, "steig": 1.8, "nass": 6.0}
var bau := {}                     # Vorlage, aus der der Flitzer besteht
var ganz := 0.0                   # Drehung des Gebauten gegen die Fahrtrichtung
var hoch := 2.7                   # Sitzhöhe
var lenker: Node3D = null
var _kurs := 0.0                  # Bewegungsrichtung, weicht beim Rutschen ab
var regen := 0.0
const EIGEN := {
	Welt.BETON: ["Brocken", {"voll": 12.0, "steig": 2.4}, "Schwer und durch nichts zu bremsen"],
	Welt.GLAS: ["Flitzeglas", {"voll": 14.0, "zug": 7.0}, "Leicht und schnell"],
	Welt.GUMMI: ["Hüpfer", {"sprung": 12.5}, "Hopp drücken und staunen"],
	Welt.LEUCHT: ["Glühkäfer", {"voll": 12.5}, "Leuchtet dir den Weg"],
	Welt.KERAMIK: ["Schnellboot", {"nass": 16.0, "zug": 7.0}, "Auf dem Wasser am schnellsten"],
	Welt.SEIFE: ["Rutscher", {"voll": 14.0, "haft": .13}, "Bremsen ist Glückssache"],
	Welt.MOOS: ["Moosmobil", {"steig": 3.2}, "Kommt überall durch"],
	Welt.HONIG: ["Kleber", {"steig": 7.0, "voll": 10.0}, "Fährt Wände hoch"],
	Welt.TURBO: ["Rakete", {"voll": 20.0, "zug": 13.0}, "Festhalten!"],
	Welt.WOLKE: ["Wolkenreiter", {"fall": 4.2, "sprung": 9.0}, "Hopp drücken und gleiten"],
	Welt.REGEN: ["Regenblitz", {"voll": 15.0, "zug": 7.0}, "Zieht Farben hinter sich her"]}
const SCHWIMM := Welt.WASSER - .8
func sitz() -> Vector3: return global_transform * (Vector3(0, 2.15, 1.55) if art == "mischer" else Vector3(0, .55, -1.25) if art == "kahn" else Vector3(0, hoch - .82, -lang * .55 - .15))
func vorn() -> Vector3: return Vector3(sin(gier), 0, cos(gier))
func schritt(dt: float, gas: float, lenk: float) -> void:
	rumms = maxf(0, rumms - dt * 2)
	if art == "kahn": _kahn(dt, gas, lenk)
	else: _mischer(dt, gas, lenk)
func _kahn(dt: float, gas: float, lenk: float) -> void:
	tempo = move_toward(tempo, gas * (11.0 if gas > 0 else 5.0), dt * (6 if gas else 2.5)); gier -= lenk * dt * clampf(absf(tempo) * .35, .25, 1.3); var n := position + vorn() * tempo * dt; var s := signf(tempo); var frei := true
	for q: float in [-.7, 0.0, .7]: if w.abstand(Vector3(n.x, Welt.WASSER + .1, n.z) + vorn() * 1.7 * s + vorn().cross(Vector3.UP) * q) < .15: frei = false
	if frei: position.x = clampf(n.x, -49, 49); position.z = clampf(n.z, -49, 49); strecke += absf(tempo) * dt
	elif absf(tempo) > 1: rumms = 1; tempo *= -.35; Sfx.play("landen", -6)
	else: tempo = 0
	var t := Time.get_ticks_msec() * .001; position.y = Welt.WASSER - .12 + sin(t * 1.6 + position.x * .3) * .07; rotation = Vector3(-tempo * .012 + sin(t * 1.3) * .02, gier, sin(t * 1.1) * .03 + lenk * tempo * .012)
func huepf() -> bool:
	if luft and not nass: return false
	vy = P.sprung if P.sprung > 0 else 7.0; position.y += .06; luft = true; return true
func _mischer(dt: float, gas: float, lenk: float) -> void:
	var stoff := w.stoff(position + Vector3(0, -.15, 0)); var turbo := stoff == Welt.TURBO and not luft; var mitte: Variant = w.strahl(position + Vector3(0, 1.0, 0), Vector3.DOWN, 6.0); nass = position.y < Welt.WASSER - .5 and (mitte == null or mitte.y < SCHWIMM + .05)
	var voll: float = (maxf(22.0, P.voll + 6) if turbo else P.nass if nass else P.voll) if gas > 0 else 5.0; var grip: float = P.haft * (.12 if stoff == Welt.SEIFE and not luft else 1.0) * lerpf(1.0, .7, regen)
	if not luft or P.fall < 10: tempo = move_toward(tempo, gas * voll, dt * (26.0 if turbo else P.zug + 3.5 if gas * tempo < 0 or absf(tempo) > voll else P.zug if gas else 4.0 * minf(1, grip + .1)))
	gier -= lenk * dt * clampf(tempo * .28, -1.5, 1.5) * (1.25 if grip < .5 else 1.0); _kurs = gier if grip > .95 or absf(tempo) < .5 else lerp_angle(_kurs, gier, minf(1, dt * 9 * grip))
	var f := vorn(); var r := Vector3(f.z, 0, -f.x); var zu := Vector3(sin(_kurs), 0, cos(_kurs)); var n := position + zu * tempo * dt; var s := signf(tempo) if tempo != 0 else 1.0; var frei := absf(n.x) < 49 and absf(n.z) < 49
	# Vor der Stoßstange: alles bis zu einer Rampe von etwa 35 Grad nimmt er mit
	for q: float in [-breit * .9, 0.0, breit * .9]:
		var b: Variant = w.strahl(n + zu * (lang + .4) * s + r * q + Vector3(0, P.steig + .6, 0), Vector3.DOWN, 4.2 + P.steig)
		if b != null and b.y - maxf(position.y, SCHWIMM) > P.steig: frei = false
	if frei: position.x = n.x; position.z = n.z; strecke += absf(tempo) * dt
	elif absf(tempo) > 1.5: rumms = 1; Sfx.play("boing" if P.sprung > 10 else "rumms", -8); tempo *= -.75 if P.sprung > 10 else -.3
	else: tempo = 0
	# Räder suchen den Boden, im Wasser schwimmt er
	var H := []
	for e: Vector2 in [Vector2(-breit, radv), Vector2(breit, radv), Vector2(-breit, radh), Vector2(breit, radh)]: var p := position + r * e.x + f * e.y; var b: Variant = w.strahl(Vector3(p.x, position.y + maxf(1.9, P.steig), p.z), Vector3.DOWN, 5.0 + maxf(1.9, P.steig)); H.append(maxf(b.y if b != null else SCHWIMM, SCHWIMM))
	var m: float = maxf((H[0] + H[1] + H[2] + H[3]) / 4, minf((H[0] + H[3]) / 2, (H[1] + H[2]) / 2)); vy -= P.fall * dt; var y := position.y + vy * dt
	if y <= m + .02:
		if luft and vy < -5: rumms = 1; Sfx.play("rumms", -6)
		var gummi: bool = (stoff == Welt.GUMMI and vy < -4) or (P.sprung > 10 and vy < -6); var steig := (m - position.y) / maxf(dt, .001); position.y = lerpf(position.y, m, minf(1, dt * 16)); vy = -vy * (.8 if stoff == Welt.GUMMI else .45) if gummi else clampf(steig, 0, 7) * .85 if tempo > 6 else 0.0; luft = gummi
	else: position.y = y; luft = position.y > m + .25
	if not luft: _neig = _neig.lerp(Vector2(atan2((H[2] + H[3] - H[0] - H[1]) / 2, radv - radh), atan2((H[1] + H[3] - H[0] - H[2]) / 2, breit * 2)), minf(1, dt * 9))
	rotation = Vector3(clampf(_neig.x, -.7, .7), gier, clampf(_neig.y, -.5, .5) + lenk * tempo * .008)
	for a in achsen: a.rotate_object_local(Vector3.RIGHT, tempo * dt / .5)
	if lenker: lenker.rotation.y = lerpf(lenker.rotation.y, -lenk * .5, minf(1, dt * 9))

## Aus einer Vorlage ein Fahrzeug machen. richtung: Blickrichtung, dorthin zeigt danach die Schnauze
static func flitzer(welt: Welt, v: Dictionary, richtung: float, mat: Material) -> Fahrzeug:
	var o := Fahrzeug.new(); o.art = "flitzer"; o.w = welt; o.bau = v; o.gier = richtung; o._kurs = richtung; o.ganz = roundf(richtung / (PI / 2)) * PI / 2; o.P = o.P.duplicate(); o.P.sprung = 7.0; o.P.merge(EIGEN.get(v.haupt, EIGEN[Welt.BETON])[1], true)
	# Umriss in Fahrtrichtung messen
	var g: int = v.g; var h: int = v.h; var ha := g / 2; var dr := Basis(Vector3.UP, -o.ganz); var lo := Vector3(99, 99, 99); var hi := -lo; var mitte_h := 0.0; var P_: Array[Vector3] = []
	for y in h: for z in g: for x in g: if v.s[x + z * g + y * g * g] < 128: var p := dr * (Vector3(x - ha, y - 1, z - ha) * Welt.V); lo = lo.min(p); hi = hi.max(p); P_.append(p)
	var ver := Vector3(-(lo.x + hi.x) / 2, 0, -(lo.z + hi.z) / 2); o.lang = clampf((hi.z - lo.z) / 2 + .2, .6, 4.0); o.breit = clampf((hi.x - lo.x) / 2, .45, 2.4); o.radv = o.lang * .68; o.radh = -o.lang * .68; var rr := clampf(o.lang * .3, .3, .55); 
	for p in P_: var q := p + ver; if absf(q.x) < .55 and q.z < .3: mitte_h = maxf(mitte_h, q.y)      # höchste Stelle unter dem Sitz
	if mitte_h == 0: mitte_h = hi.y
	o.hoch = mitte_h + rr + .3; var k := MeshInstance3D.new(); k.mesh = welt.netz_lose(v); k.basis = dr; k.position = ver + Vector3(0, rr * .9 + .1, 0); o.add_child(k)
	# Augen vorn drauf: höchste Stelle der Stirn suchen
	var av := -99.0; var ay := 0.0
	for y in range(h - 1, 0, -1):
		for z in g: for x in g: if v.s[x + z * g + y * g * g] < 128: var p := dr * (Vector3(x - ha, y - 1, z - ha) * Welt.V) + ver; if absf(p.x) < .45 and p.z > av + .25: av = p.z; ay = p.y
		if av > o.lang * .35: break
	var T := Color("2b2640"); var W := Color("fdf6ea"); var b := Bau.new(); var ag := clampf(o.breit * .32, .17, .34)
	for s in [-1.0, 1.0]: b.ball(Vector3(s * ag * .95, ay + rr + .1 + ag * .4, av + .12), Vector3.ONE * ag, W, 12); b.ball(Vector3(s * ag * .85, ay + rr + .1 + ag * .4, av + .12 + ag * .72), Vector3.ONE * ag * .5, T, 9); b.ball(Vector3(s * ag * .85 + .04, ay + rr + .1 + ag * .4 + ag * .22, av + .12 + ag * 1.12), Vector3.ONE * ag * .14, W, 6)
	b.box(Vector3(0, rr, 0), Vector3(o.breit * 1.2, .16, o.lang * 1.7), T, .07, 1); var e := MeshInstance3D.new(); e.mesh = b.mesh(); e.material_override = mat; o.add_child(e)
	b = Bau.new(); b.cyl(Vector3(0, -.45, 0), .045, .5, T, 8); b.cyl(Vector3(-.36, .05, 0), .04, .72, T, 8, Basis(Vector3.BACK, -PI / 2)); for s in [-1.0, 1.0]: b.ball(Vector3(s * .38, .05, 0), Vector3(.12, .07, .07), Color("ff7a5c"), 10)
	b.ball(Vector3(0, .1, .02), Vector3(.1, .06, .1), Color("ffc53d"), 10); o.lenker = MeshInstance3D.new(); (o.lenker as MeshInstance3D).mesh = b.mesh(); (o.lenker as MeshInstance3D).material_override = mat; o.lenker.position = Vector3(0, o.hoch + .12, -o.lang * .55 + .62); o.lenker.rotation.x = -.25; o.add_child(o.lenker)
	b = Bau.new(); for s in [-1.0, 1.0]: b.lathe(Vector3(s * (o.breit * .9 + .08) - .14, 0, 0), [[0, 0], [rr * .8, 0], [rr, .07], [rr, .21], [rr * .8, .28], [0, .28]], T, 14, Basis(Vector3.BACK, -PI / 2)); b.lathe(Vector3(s * (o.breit * .9 + .08) - .17, 0, 0), [[0, 0], [rr * .42, 0], [rr * .42, .34], [0, .34]], Color("ffc53d"), 6, Basis(Vector3.BACK, -PI / 2))
	var rm := b.mesh()
	for z: float in [o.radv, o.radh]: var a := MeshInstance3D.new(); a.mesh = rm; a.material_override = mat; a.position = Vector3(0, rr, z); o.add_child(a); o.achsen.append(a)
	return o
func fahrname() -> String: return EIGEN[bau.haupt][0] if bau and EIGEN.has(bau.haupt) else "Flitzer"
