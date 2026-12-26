class_name Vehicle
extends Node3D
## Alles mit Motor: Autos, Motorrad, Hubschrauber. Ein Netz je Fahrzeug, Räder und Rotor dreht der Shader.
const KINDS := {
	"flitzer": {"name": "Flitzer", "marke": "Zack 500", "max": 20.0, "acc": 11.0, "hp": 90, "preis": 900, "grip": 7.0},
	"sportwagen": {"name": "Sportwagen", "marke": "Vento Furioso", "max": 31.0, "acc": 19.0, "hp": 100, "preis": 9000, "grip": 6.0},
	"limousine": {"name": "Limousine", "marke": "Kaiser Achter", "max": 25.0, "acc": 13.0, "hp": 130, "preis": 5200, "grip": 6.5},
	"gelaende": {"name": "Geländewagen", "marke": "Brocken", "max": 22.0, "acc": 12.0, "hp": 170, "preis": 4200, "grip": 7.5},
	"pickup": {"name": "Pickup", "marke": "Ochse", "max": 21.0, "acc": 11.0, "hp": 160, "preis": 2400, "grip": 6.0},
	"transporter": {"name": "Transporter", "marke": "Kistenkarl", "max": 18.0, "acc": 9.0, "hp": 160, "preis": 1800, "grip": 6.5},
	"motorrad": {"name": "Motorrad", "marke": "Hornisse", "max": 30.0, "acc": 21.0, "hp": 55, "preis": 3600, "grip": 8.0},
	"taxi": {"name": "Taxi", "marke": "Gelbe Zitrone", "max": 21.0, "acc": 11.0, "hp": 120, "preis": 1200, "grip": 6.5},
	"polizei": {"name": "Streifenwagen", "marke": "Streife", "max": 26.0, "acc": 15.0, "hp": 140, "preis": 0, "grip": 7.0},
	"swat": {"name": "Panzerwagen", "marke": "Dickhaut", "max": 19.0, "acc": 9.0, "hp": 380, "preis": 26000, "grip": 7.5},
	"bote": {"name": "Geldbote", "marke": "Geldbote", "max": 17.0, "acc": 9.0, "hp": 420, "preis": 0, "grip": 8.0},
	"boot": {"name": "Schnellboot", "marke": "Gischt", "max": 27.0, "acc": 11.0, "hp": 130, "preis": 7500, "grip": 1.5},
	"heli": {"name": "Hubschrauber", "marke": "Libelle", "max": 26.0, "acc": 12.0, "hp": 150, "preis": 42000, "grip": 2.0}}
const LACK: Array[String] = ["d8332a", "1f6fd0", "f4b41a", "2f9e5b", "f4f4f0", "1d2026", "8d99a6", "ff6a2b", "7c4dd6", "17b6b0", "ff4f9a"]
const NAMEN := {"d8332a": "rot", "1f6fd0": "blau", "f4b41a": "gelb", "2f9e5b": "grün", "f4f4f0": "weiß", "1d2026": "schwarz", "8d99a6": "silber", "ff6a2b": "orange", "7c4dd6": "lila", "17b6b0": "türkis", "ff4f9a": "pink"}
const HW := .82
const HGT := 1.35
var game: Main
var kind := "flitzer"
var color := "d8332a"
var rec: Dictionary = {}          # Eintrag in der Fahrzeugliste, leer bei Verkehr
var body := {"pos": Vector3.ZERO, "vel": Vector3.ZERO, "on_floor": false, "hit_wall": false, "stepped": 0.0}
var yaw := 0.0
var speed := 0.0
var hp := 100.0
var rider: Player = null
var ai := false
var cop := false
var race := false
var hold := false
var deployed := 0
var dir := 0
var corner := Vector2i.ZERO
var way: Array[Vector3] = []
var mat := Toon.mat()
var netz: MeshInstance3D
var _fein := true                # in der Ferne ein einfaches Netz
var fahrer: MeshInstance3D = null
var _fm: ShaderMaterial = null
var _steer := 0.0
var _smooth := 0.0
var _stuck := 0.0
var _horn := 0.0
var _hum := 0.0
var _lean := 0.0
var _nick := 0.0
var _hit := 0.0
var _roll := 0.0
var _luft := 0.0
var _luft_y := 0.0
var _brand := -1.0
var _qualm := 0.0
var _schuss := 2.0
var _drift := 0.0
var _taeter: Node = null
var _panik := 0.0

func heading() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func fahrt() -> Vector3: var v := body.vel as Vector3; v.y = 0; return v.normalized() if v.length() > .5 else heading()
func maxhp() -> float: return KINDS[kind].hp * (1.0 + Leben.t(self, "panzer") * .4)
var _neon: MeshInstance3D = null
func neonlicht() -> void:
	if _neon: _neon.queue_free(); _neon = null
	var c: String = Leben.NEON[Leben.t(self, "neon")]; if c == "": return
	_neon = Toon.node([["b", Vector3(-.98, .16, 0), Vector3(.05, .06, 3.0), c, Vector3.ZERO, true], ["b", Vector3(.98, .16, 0), Vector3(.05, .06, 3.0), c, Vector3.ZERO, true], ["b", Vector3(0, .03, 0), Vector3(2.5, .015, 4.2), c, Vector3.ZERO, true]], Toon.mat(), self)
var nitro := 1.0
func title() -> String: return KINDS[kind].name if kind in ["polizei", "swat", "heli", "taxi", "bote", "boot"] else "%s in %s" % [KINDS[kind].marke, NAMEN.get(color, "bunt")]
func sig() -> String: return color + "_" + kind
func fliegt() -> bool: return kind == "heli"
func schwimmt() -> bool: return kind == "boot"

static func neu(g: Main, k: String, c: String, p: Vector3, y: float) -> Vehicle:
	var v := Vehicle.new(); v.game = g; v.kind = k; v.color = c; v.body.pos = p; v.yaw = y; v.hp = KINDS[k].hp; return v
func _ready() -> void:
	netz = Toon.node(teile(kind), mat, self); _lackieren()
	if kind == "motorrad": _setz_fahrer()
	neonlicht(); _view(0)
func _lackieren() -> void: mat.set_shader_parameter("lack", Color({"polizei": "f4f4f0", "swat": "2b3038", "bote": "3d7a4a", "taxi": "f4b41a"}.get(kind, color)))
func repaint(c: String) -> void:
	color = c; _lackieren()
	if rec.size(): rec["color"] = c
func _setz_fahrer() -> void:
	if fahrer: fahrer.queue_free()
	_fm = Toon.mat(); var l: Dictionary = game.player.style() if not ai else {"skin": Person.SKIN.pick_random(), "shirt": Person.SHIRT.pick_random(), "pants": Person.PANTS.pick_random(), "hair": "17171c", "hat": Person.SHIRT.pick_random(), "extra": "muetze", "schuh": "15171c"}
	fahrer = Toon.node(Person.teile(l), _fm, self, Vector3(0, .12, .3)); Figur.new().takt(9.0, {"sitzt": true}, _fm)

static func _rad(x: float, z: float, r: float, w: float, vorn: bool) -> Array:
	var p := Vector3(x, r, z)
	return ["g", 6 if vorn else 5, p, [["c", p, Vector3(r * 2, w, r * 2), "17191d", Vector3(0, 0, 90)], ["c", p, Vector3(r * 1.25, w + .02, r * 1.25), "c2cad2", Vector3(0, 0, 90), .7], ["b", p, Vector3(w + .03, r * 1.1, r * .22), "59626c"], ["b", p, Vector3(w + .03, r * .22, r * 1.1), "59626c"]]]

static func teile(k: String) -> Array:
	var L := "ff00ff"; var G := "18222e"; var D := "1b1e23"; var C := "b9c2ca"; var N := Vector3.ZERO; var p: Array = []
	var licht := func(z: float, h: float, zb: float, x := .66, b := .34) -> void:
		for s: float in [-x, x]: p.append(["r", Vector3(s, h, z), Vector3(b, .13, .08), "fff6d8", N, true, .03]); p.append(["r", Vector3(s, h + .04, zb), Vector3(b, .1, .06), "ff2a22", N, true, .02])
		p.append(["b", Vector3(0, h - .2, z - .02), Vector3(.5, .12, .03), "f4f4f0"]); p.append(["b", Vector3(0, h - .16, zb + .01), Vector3(.5, .12, .03), "f4f4f0"])
	match k:
		"flitzer":
			p = [["r", Vector3(0, .62, 0), Vector3(1.66, .5, 3.4), L, N, .7, .17], ["t", Vector3(0, 1.1, .22), Vector3(1.54, .5, 2.1), G, N, .85, [.84, .66, .08]], ["r", Vector3(0, 1.36, .3), Vector3(1.32, .08, 1.36), L, N, .7, .04], ["r", Vector3(0, .42, 0), Vector3(1.6, .2, 3.46), D, N, false, .06], ["b", Vector3(-.92, .98, -.52), Vector3(.18, .12, .1), L, N, .7], ["b", Vector3(.92, .98, -.52), Vector3(.18, .12, .1), L, N, .7], ["b", Vector3(0, .56, -1.71), Vector3(.8, .12, .03), D]]; licht.call(-1.69, .72, 1.69, .6, .3)
			for x: float in [-.74, .74]: p.append(_rad(x, -1.08, .32, .2, true)); p.append(_rad(x, 1.08, .32, .2, false))
		"sportwagen":
			p = [["r", Vector3(0, .54, .1), Vector3(1.92, .4, 4.2), L, N, .7, .15], ["t", Vector3(0, .66, -1.35), Vector3(1.8, .2, 1.5), L, N, .7, [.9, .6, .3]], ["t", Vector3(0, .94, .35), Vector3(1.56, .42, 2.3), G, N, .85, [.78, .46, .12]], ["r", Vector3(0, 1.15, .45), Vector3(1.18, .06, 1.0), L, N, .7, .03], ["r", Vector3(0, .33, 0), Vector3(1.84, .14, 4.3), D, N, false, .05], ["b", Vector3(0, .96, 2.0), Vector3(1.7, .05, .3), L, N, .7], ["b", Vector3(-.6, .84, 2.0), Vector3(.05, .22, .2), D], ["b", Vector3(.6, .84, 2.0), Vector3(.05, .22, .2), D], ["b", Vector3(-.98, .86, -.42), Vector3(.18, .1, .12), L, N, .7], ["b", Vector3(.98, .86, -.42), Vector3(.18, .1, .12), L, N, .7], ["b", Vector3(-.97, .58, .75), Vector3(.03, .2, .7), D], ["b", Vector3(.97, .58, .75), Vector3(.03, .2, .7), D], ["b", Vector3(0, .74, -.2), Vector3(.3, .01, 1.2), "f4f4f0"]]; licht.call(-2.02, .56, 2.2, .7, .42)
			for x: float in [-.86, .86]: p.append(_rad(x, -1.32, .35, .27, true)); p.append(_rad(x, 1.34, .36, .3, false))
		"limousine", "taxi", "polizei":
			p = [["r", Vector3(0, .62, 0), Vector3(1.84, .5, 4.5), L, N, .7, .16], ["t", Vector3(0, 1.1, .2), Vector3(1.68, .5, 2.6), G, N, .85, [.82, .62, .06]], ["r", Vector3(0, 1.36, .26), Vector3(1.38, .07, 1.56), L, N, .7, .035], ["r", Vector3(0, .4, 0), Vector3(1.78, .18, 4.56), D, N, false, .06], ["b", Vector3(-.98, .98, -.7), Vector3(.18, .11, .12), L, N, .7], ["b", Vector3(.98, .98, -.7), Vector3(.18, .11, .12), L, N, .7], ["b", Vector3(0, .6, -2.25), Vector3(.86, .2, .05), C, N, .7], ["b", Vector3(-.925, .7, 0), Vector3(.02, .04, 3.6), C, N, .7], ["b", Vector3(.925, .7, 0), Vector3(.02, .04, 3.6), C, N, .7]]; licht.call(-2.24, .7, 2.25)
			if k == "taxi": p.append_array([["r", Vector3(0, 1.5, .26), Vector3(.7, .2, .28), "fff6d8", N, true, .05], ["b", Vector3(-.93, .58, 0), Vector3(.02, .12, 3.4), D], ["b", Vector3(.93, .58, 0), Vector3(.02, .12, 3.4), D]])
			if k == "polizei": p.append_array([["r", Vector3(0, .62, .1), Vector3(1.87, .3, 1.9), "1b4fa8", N, .7, .08], ["b", Vector3(0, 1.45, .1), Vector3(1.2, .07, .26), D], ["g", 0, N, [["r", Vector3(-.36, 1.52, .1), Vector3(.42, .12, .22), "2f7dff", N, true, .03], ["r", Vector3(.36, 1.52, .1), Vector3(.42, .12, .22), "ff2a3c", N, true, .03]]]])
			for x: float in [-.82, .82]: p.append(_rad(x, -1.42, .34, .23, true)); p.append(_rad(x, 1.42, .34, .23, false))
		"gelaende":
			p = [["r", Vector3(0, .86, 0), Vector3(1.94, .66, 4.4), L, N, .7, .14], ["t", Vector3(0, 1.46, .45), Vector3(1.8, .58, 3.0), G, N, .85, [.9, .84, .04]], ["r", Vector3(0, 1.77, .5), Vector3(1.6, .08, 2.5), L, N, .7, .04], ["r", Vector3(0, .54, 0), Vector3(1.88, .24, 4.5), D, N, false, .06], ["b", Vector3(-.6, 1.86, .5), Vector3(.05, .08, 2.3), D], ["b", Vector3(.6, 1.86, .5), Vector3(.05, .08, 2.3), D], ["r", Vector3(0, 1.0, 2.3), Vector3(.72, .72, .22), D, N, false, .1], ["b", Vector3(0, .84, -2.21), Vector3(1.0, .3, .04), D], ["r", Vector3(0, .56, -2.3), Vector3(1.8, .22, .16), C, N, .7, .05]]; licht.call(-2.2, .98, 2.22, .74, .3)
			for x: float in [-.86, .86]: p.append(_rad(x, -1.38, .42, .28, true)); p.append(_rad(x, 1.38, .42, .28, false))
		"pickup":
			p = [["r", Vector3(0, .8, -1.2), Vector3(1.9, .62, 2.3), L, N, .7, .13], ["t", Vector3(0, 1.36, -.55), Vector3(1.76, .56, 1.7), G, N, .85, [.88, .74, .06]], ["r", Vector3(0, 1.66, -.48), Vector3(1.54, .08, 1.24), L, N, .7, .04], ["r", Vector3(0, .5, 0), Vector3(1.8, .24, 4.6), D, N, false, .06], ["b", Vector3(0, .72, 1.25), Vector3(1.7, .1, 2.3), "3a4049"], ["r", Vector3(-.88, .92, 1.25), Vector3(.14, .5, 2.3), L, N, .7, .04], ["r", Vector3(.88, .92, 1.25), Vector3(.14, .5, 2.3), L, N, .7, .04], ["r", Vector3(0, .92, 2.36), Vector3(1.86, .5, .12), L, N, .7, .04], ["b", Vector3(0, .8, -2.36), Vector3(1.1, .26, .04), C, N, .7]]; licht.call(-2.35, .94, 2.42, .74, .28)
			for x: float in [-.84, .84]: p.append(_rad(x, -1.44, .4, .26, true)); p.append(_rad(x, 1.44, .4, .26, false))
		"transporter":
			p = [["r", Vector3(0, 1.2, .3), Vector3(1.9, 1.5, 4.0), L, N, .7, .14], ["t", Vector3(0, .98, -1.9), Vector3(1.86, .8, .8), L, N, .7, [.96, .5, .18]], ["t", Vector3(0, 1.52, -1.66), Vector3(1.8, .6, .6), G, N, .85, [.92, .34, .14]], ["b", Vector3(-.955, 1.5, -1.05), Vector3(.02, .46, .8), G, N, .85], ["b", Vector3(.955, 1.5, -1.05), Vector3(.02, .46, .8), G, N, .85], ["r", Vector3(0, .46, 0), Vector3(1.84, .22, 4.7), D, N, false, .06], ["b", Vector3(-.956, 1.05, .8), Vector3(.02, .5, 1.8), "f4f4f0"], ["b", Vector3(.956, 1.05, .8), Vector3(.02, .5, 1.8), "f4f4f0"], ["b", Vector3(0, 1.3, 2.3), Vector3(.04, 1.2, .03), D]]; licht.call(-2.3, .8, 2.3, .76, .26)
			for x: float in [-.84, .84]: p.append(_rad(x, -1.5, .36, .24, true)); p.append(_rad(x, 1.4, .36, .24, false))
		"swat", "bote":
			p = [["r", Vector3(0, 1.3, .3), Vector3(2.1, 1.5, 4.4), L, N, .7, .1], ["t", Vector3(0, 1.0, -2.2), Vector3(2.0, .9, 1.0), L, N, .7, [.94, .5, .2]], ["b", Vector3(0, 1.66, -1.93), Vector3(1.7, .36, .04), G, N, .85], ["b", Vector3(-1.06, 1.6, -1.1), Vector3(.02, .3, .8), G, N, .85], ["b", Vector3(1.06, 1.6, -1.1), Vector3(.02, .3, .8), G, N, .85], ["r", Vector3(0, .52, 0), Vector3(2.0, .26, 5.2), D, N, false, .06], ["b", Vector3(-1.06, 1.1, .8), Vector3(.02, .26, 2.2), "f4f4f0"], ["b", Vector3(1.06, 1.1, .8), Vector3(.02, .26, 2.2), "f4f4f0"], ["r", Vector3(0, .62, -2.76), Vector3(1.9, .34, .2), C, N, .7, .05], ["r", Vector3(-.4, 2.12, -.9), Vector3(.42, .12, .22), "2f7dff", N, true, .03], ["r", Vector3(.4, 2.12, -.9), Vector3(.42, .12, .22), "ff2a3c", N, true, .03]]; licht.call(-2.72, .96, 2.52, .8, .26)
			for x: float in [-.92, .92]: p.append(_rad(x, -1.6, .46, .3, true)); p.append(_rad(x, 1.4, .46, .3, false))
		"motorrad":
			p = [["r", Vector3(0, .72, -.1), Vector3(.3, .3, .9), L, N, .7, .1], ["r", Vector3(0, .86, .42), Vector3(.28, .12, .7), D, N, false, .05], ["r", Vector3(0, .5, 0), Vector3(.34, .36, .5), "59626c", N, .7, .08], ["t", Vector3(0, .98, -.62), Vector3(.36, .36, .3), L, N, .7, [.6, .5, .1]], ["b", Vector3(0, 1.08, -.46), Vector3(.72, .05, .05), D], ["b", Vector3(0, .66, -.74), Vector3(.08, .7, .07), C, Vector3(-20, 0, 0), .7], ["r", Vector3(0, .88, -.8), Vector3(.2, .16, .08), "fff6d8", N, true, .04], ["r", Vector3(0, .88, .8), Vector3(.2, .08, .05), "ff2a22", N, true, .02], ["c", Vector3(.2, .42, .45), Vector3(.12, .7, .1), C, Vector3(90, 0, 0), .7]]; p.append(_rad(0, -.82, .36, .15, true)); p.append(_rad(0, .74, .36, .2, false))
		"boot":
			p = [["t", Vector3(0, .45, .5), Vector3(2.0, .9, 3.6), L, N, .7, [1.0, 1.0, 0.0]], ["t", Vector3(0, .52, -2.1), Vector3(1.9, .76, 1.9), L, Vector3(-9, 0, 0), .7, [.86, .5, .5]], ["b", Vector3(0, .93, .7), Vector3(1.6, .08, 2.9), "f4f4f0"], ["b", Vector3(0, .2, .3), Vector3(2.04, .14, 4.2), "f4f4f0"], ["t", Vector3(0, 1.24, -.55), Vector3(1.6, .5, .5), G, Vector3(-24, 0, 0), .85, [.9, .6, .2]], ["r", Vector3(-.42, 1.14, .55), Vector3(.56, .5, .56), "f7f5ee", N, false, .1], ["r", Vector3(.42, 1.14, .55), Vector3(.56, .5, .56), "f7f5ee", N, false, .1], ["r", Vector3(0, 1.0, 1.75), Vector3(1.5, .34, .5), "f7f5ee", N, false, .1], ["r", Vector3(0, .8, 2.5), Vector3(.6, 1.0, .5), D, N, .7, .1], ["b", Vector3(0, .1, 2.6), Vector3(.14, .9, .2), D], ["e", Vector3(-.5, .96, -2.4), Vector3(.18, .14, .18), "ff2a22", N, true], ["e", Vector3(.5, .96, -2.4), Vector3(.18, .14, .18), "39e07a", N, true]]
		"heli":
			p = [["e", Vector3(0, 1.25, -.3), Vector3(1.8, 1.6, 3.0), L, N, .7], ["e", Vector3(0, 1.36, -.86), Vector3(1.56, 1.24, 2.0), G, N, .85], ["t", Vector3(0, 1.5, 2.5), Vector3(.5, .5, 3.2), L, N, .7, [.7, 1.0, 0.0]], ["t", Vector3(0, 2.0, 4.0), Vector3(.1, 1.1, .7), L, N, .7, [1.0, .5, .25]], ["b", Vector3(0, 1.6, 3.8), Vector3(1.3, .06, .4), L, N, .7], ["r", Vector3(0, 2.1, .1), Vector3(.6, .34, 1.1), D, N, false, .1], ["c", Vector3(0, 2.4, 0), Vector3(.1, .4, .14), C]]
			for x: float in [-.8, .8]: p.append_array([["c", Vector3(x, .1, -.1), Vector3(.08, 3.0, .08), D, Vector3(90, 0, 0)], ["b", Vector3(x * .9, .4, -.8), Vector3(.06, .7, .06), D, Vector3(0, 0, -12 * signf(x))], ["b", Vector3(x * .9, .4, .7), Vector3(.06, .7, .06), D, Vector3(0, 0, -12 * signf(x))]])
			p.append(["g", 7, Vector3(0, 2.62, 0), [["b", Vector3(0, 2.62, 0), Vector3(8.2, .04, .26), "2b3038"], ["b", Vector3(0, 2.62, 0), Vector3(.26, .04, 8.2), "2b3038"], ["c", Vector3(0, 2.6, 0), Vector3(.3, .14, .3), D]]]); p.append(["g", 5, Vector3(.2, 2.1, 4.1), [["b", Vector3(.2, 2.1, 4.1), Vector3(.04, 1.3, .12), D], ["b", Vector3(.2, 2.1, 4.1), Vector3(.04, .12, 1.3), D]]]); p.append(["r", Vector3(0, .78, -1.6), Vector3(.3, .14, .2), "fff6d8", N, true, .04])
	return p

# ---------- Takt ----------
var _acc := 0.0
var _slot := randi() % 3
func _process(dt: float) -> void:
	if not game.laeuft(): return
	_acc += dt; var d2 := (body.pos as Vector3).distance_squared_to(game.player.pos())
	var bild := Engine.get_process_frames() + _slot; var g2 := 30.0 if game.touch.on else 48.0
	if _fein != (d2 < (g2 * (1.08 if _fein else .95)) ** 2): _fein = not _fein; netz.mesh = Toon.mesh(teile(kind), _fein)
	# Geparkte Autos schlafen und schauen nur ab und zu nach, ob der Boden noch da ist
	if not ai and rider == null and absf(speed) < .01 and _brand < 0 and body.on_floor and hp > KINDS[kind].hp * .4 and not fliegt() and not schwimmt() and (body.vel as Vector3).length_squared() < .01:
		if bild % 15 != 0: return
		if not game.world.box_hits((body.pos as Vector3) - Vector3(0, .12, 0), HW, .05): body.on_floor = false
	elif bild % 3 != 0 and rider == null and not cop and d2 > (26.0 * 26.0 if game.touch.on else 40.0 * 40.0): return
	var n := clampi(ceili(_acc / .034), 1, 5); var d := minf(_acc / n, .04); _acc = 0
	for i in n: if not is_queued_for_deletion(): _tick(d)
	if not is_queued_for_deletion(): _view(d * n)

func _tick(dt: float) -> void:
	var p: Vector3 = body.pos
	_horn -= dt; _hum -= dt; _hit -= dt; _panik -= dt
	if not game.world.is_loaded(floori(p.x), floori(p.z)) and not (schwimmt() and draussen(p)): return
	if _brand >= 0:
		_brand -= dt
		if _brand < 0: _peng(); return
	if hp < KINDS[kind].hp * .4:
		_qualm -= dt
		if _qualm < 0: _qualm = .16; game.fx.rauch(p + Vector3(0, .9, 0) - heading() * -1.4, .5 if _brand < 0 else .8, Color(.16, .16, .17) if _brand < 0 else Color(1, .5, .12))
	if ai:
		if hold: speed = 0
		elif fliegt(): _heli_ai(dt); return
		elif schwimmt(): _boot_ai(dt)
		elif cop and game.police.stars > 0: _chase(dt)
		else: _drive_ai(dt)
	elif not rider:
		if fliegt(): body.vel = (body.vel as Vector3) * exp(-2 * dt) + Vector3(0, -7 * dt, 0); game.world.move_body(body, 1.0, 1.8, dt, false); _roll += speed * dt; speed = move_toward(speed, 0, dt * 5); return
		if schwimmt(): speed = move_toward(speed, 0, dt * 5); _wellen(dt); return
		speed = move_toward(speed, 0, dt * 7)
		if (body.vel as Vector3).length() > .08 or not body.on_floor or absf(speed) > .05: _step(dt)
	if absf(speed) > 1 and _hum < 0 and not fliegt(): _hum = .42; Sfx.at("motor", p, .5 if rider else .2, .55 + absf(speed) * .035)

## Physik: Tempo in Blickrichtung, seitlich rutscht der Wagen je nach Haftung
func _step(dt: float, haft := 1.0) -> void:
	var w := game.world; var h := heading(); var v: Vector3 = body.vel; var p: Vector3 = body.pos; var fl := Vector3(v.x, 0, v.z); var s := h.cross(Vector3.UP); var quer := fl.dot(s)
	quer *= exp(-float(KINDS[kind].grip) * haft * (game.leben.haftung() + Leben.t(self, "reifen") * .13) * dt) if body.on_floor else 1.0
	_drift = absf(quer); fl = h * speed + s * quer; v.x = fl.x; v.z = fl.z; v.y = maxf(v.y - 24 * dt, -40)
	var id := w.gb(floori(p.x), floori(p.y + .5), floori(p.z))
	if id == 50: v.y = lerpf(v.y, -1.0, .1); speed *= exp(-2.4 * dt); if rider and p.y < 21.6: schaden(18 * dt, null)
	# Nase und Heck voraus prüfen: Fenster, Zäune und Laternen brechen, Mauern halten
	if absf(speed) > .5:
		var nase := p + h * signf(speed) * (1.5 if kind != "motorrad" else .7) + fl * dt + Vector3(0, .15, 0)
		if w.box_hits(nase, .62, 1.0) and w.box_hits(nase + Vector3(0, 1.0, 0), .62, .9): _aufprall(nase, h)
		v.x = h.x * speed + s.x * quer; v.z = h.z * speed + s.z * quer
	var boden := w.gb(floori(p.x), floori(p.y - .3), floori(p.z)); var war: bool = body.on_floor
	if war and w.gb(floori(p.x + h.x * .8), floori(p.y + .2), floori(p.z + h.z * .8)) == 86 or boden == 86:
		if speed > 9: v.y = maxf(v.y, minf(speed * .42, 11.5)); body.on_floor = false
	body.vel = v; w.move_body(body, HW if kind != "motorrad" else .4, HGT, dt, true); _smooth += body.stepped
	if body.hit_wall and absf(speed) > 1: _aufprall(p + h * signf(speed) * 1.1 + Vector3(0, .15, 0), h)
	if not body.on_floor: _luft += dt; _luft_y = maxf(_luft_y, body.pos.y)
	elif not war or _luft > 0:
		if rider and _luft > .75 and absf(speed) > 7: game.reich.sprung(_luft, _luft_y - body.pos.y)
		if v.y < -14: schaden((-v.y - 12) * 3, null)
		if _luft > .3: Sfx.at("rums", body.pos, .6)
		_luft = 0; _luft_y = body.pos.y
	_anstossen(dt)

func _aufprall(nase: Vector3, h: Vector3) -> void:
	var w := game.world; var frei := true; var sp := absf(speed); var hart := false
	for x in range(floori(nase.x - .75), floori(nase.x + .75) + 1): for z in range(floori(nase.z - .75), floori(nase.z + .75) + 1): for y in range(floori(nase.y), floori(nase.y + 1.6) + 1):
		var id := w.gb(x, y, z)
		if DB.solid[id] == 0: continue
		if y == floori(nase.y) and DB.solid[w.gb(x, y + 1, z)] == 0 and DB.weak[id] == 0: continue
		if sp > 5 and (DB.weak[id] == 1 or (sp > 21 or kind == "swat" and sp > 9) and DB.hard[id] < 1.7) and (rider or cop):
			w.set_block(Vector3i(x, y, z), 0, false); game.fx.chips(Vector3(x, y, z) + Vector3.ONE * .5, id, 8); Sfx.at("weg_" + str(DB.blocks[id].snd), nase, .8); speed *= .93
			# Mast umgefahren: Laterne fällt mit
			if id == 47: for i in range(1, 6): if w.gb(x, y + i, z) in [46, 47]: game.fx.truemmer([[Vector3i(x, y + i, z), w.gb(x, y + i, z)]], nase); w.set_block(Vector3i(x, y + i, z), 0, false)
		else: frei = false; hart = true
	if frei: return
	if hart and sp > 1:
		if sp > 6 and _hit < 0:
			_hit = .5; Sfx.at("crash", body.pos, clampf(sp / 16, .3, 1.1)); game.fx.funken(nase, Color("ffd35a"), 8)
			if rider: rider._shake = clampf(sp * .05, .3, 1.2); schaden(maxf(0, sp - 9) * 1.6, null); if game.touch.on: Input.vibrate_handheld(30)
			if rider and kind == "motorrad" and sp > 17: var r := rider; r.dismount(); r.body.vel = h * sp * .6 + Vector3(0, 7, 0); r.hurt(18, Vector3.ZERO)
		speed *= -.25 if sp > 5 else -.1; var v: Vector3 = body.vel; body.vel = Vector3(v.x * .3, v.y, v.z * .3)

## Autos und Menschen anfahren
func _anstossen(_dt: float) -> void:
	var p: Vector3 = body.pos; var h := heading(); var s := h.cross(Vector3.UP); var tempo := (body.vel as Vector3).length()
	if tempo < .8: return
	for c: Vehicle in game.traffic.cars():
		if c == self or absf(c.body.pos.y - p.y) > 1.6: continue
		var o := c.body.pos - p as Vector3; o.y = 0
		if o.length_squared() > 17: continue
		var x := o.dot(s); var z := o.dot(h)
		if absf(x) > 1.75 or absf(z) > 3.7: continue
		var n := (s * signf(x) if absf(x) > 1.25 else h * signf(z)); var rel := (body.vel - c.body.vel as Vector3).dot(n)
		if rel <= 0: continue
		var cv: Vector3 = c.body.vel; var stoss := rel * .62; c.body.vel = cv + n * stoss; c.speed = clampf((c.body.vel as Vector3).dot(c.heading()), -20, 30); speed *= .72 if absf(z) > absf(x) else .94
		body.pos = p - n * .05
		if rel > 4 and _hit < 0:
			_hit = .45; Sfx.at("crash", p, clampf(rel / 14, .3, 1)); game.fx.funken(p + n * 1.5 + Vector3(0, .6, 0), Color("ffd35a"), 6); c.schaden(rel * 1.8, rider); schaden(rel * .8, null); c._panik = 6
			if rider: rider._shake = .5
			if c.ai and not c.cop: c.honk(); c._stuck = 0
	if tempo > 4.5:
		for m: Person in game.people.all():
			if m.tot >= 0: continue
			var o := m.body.pos - p as Vector3
			if absf(o.y) < 1.4 and absf(o.dot(s)) < 1.15 and absf(o.dot(h)) < 2.2 and (rider or m.job != "cop"): m.treffer(tempo * 5.5, p, self if rider else null, tempo * .8); Sfx.at("rums", p, .8); speed *= .93

func schaden(n: float, who: Node) -> void:
	if _brand >= 0 or is_queued_for_deletion(): return
	hp -= n; if who: _taeter = who
	if has_meta("bote") and game.coups.saecke == 0: hp = maxf(hp, KINDS[kind].hp * .45)
	if ai and not cop: _panik = 8
	if who is Player and cop and game.police.stars == 0: game.police.crime("Angriff auf Beamte", 2)
	if hp <= 0: hp = 0; _brand = 2.4 if rider else 1.1; Sfx.at("zisch", body.pos, .9); if rider: Bus.toast.emit("Die Karre brennt! Raus da!", "granate")
func _peng() -> void:
	var p: Vector3 = body.pos; var t := _taeter
	if rider: rider.dismount(); game.player.hurt(45, p)
	if cop and t is Player: game.reich.ruhm(25, ""); Bus.quest_event.emit("streife_weg", 1)
	game.traffic.remove_rec(self); queue_free(); game.kampf.explosion(p + Vector3(0, .7, 0), 2.6, 90, t if t else self)
	for i in 2: game.fx.drop(p + Vector3(0, 1, 0), DB.id("schrott"), randi_range(2, 4))

# ---------- Spieler fährt ----------
func drive(i: Vector2, brake: bool, dt: float) -> void:
	if fliegt(): _fliegen(i, dt); return
	if schwimmt(): _ruder(i, brake, dt); return
	var k: Dictionary = KINDS[kind]; var mx := float(k.max) * (1.12 if _boost > 0 else 1.0) * (1.08 if game.crew.hat("fahrer") else 1.0) * (1.0 + Leben.t(self, "motor") * .07); _boost -= dt
	if Leben.t(self, "nitro") > 0:
		if (Input.is_action_pressed("run") or game.touch.run) and nitro > .02 and game.playing():
			nitro -= dt / 2.6; mx *= 1.38; speed = move_toward(speed, mx, dt * 26) if speed > 3 else speed; game.fx.funken(body.pos - heading() * 2.3 + Vector3(0, .4, 0), Color("7fd8ff"), 2)
			if _hum2 < 0: _hum2 = .2; Sfx.at("rakete", body.pos, .25)
		else: nitro = minf(1, nitro + dt / 9.0)
	if _brand >= 0: mx *= .4
	var want := -i.y * mx; if want < 0: want *= .4
	var ahead := body.pos + heading() * signf(speed) * 14 as Vector3
	if not game.world.is_loaded(floori(ahead.x), floori(ahead.z)): want = 0; speed = move_toward(speed, 0, dt * 30)
	if body.on_floor:
		var a: float = k.acc * (1.0 + Leben.t(self, "motor") * .14); var drehzahl := 1.0 - .65 * clampf(absf(speed) / mx, 0, 1)
		if brake: speed = move_toward(speed, 0, dt * (15 if absf(speed) > 5 else 24))
		elif absf(want) > absf(speed) and (signf(want) == signf(speed) or absf(speed) < .5): speed = move_toward(speed, want, dt * a * drehzahl)
		else: speed = move_toward(speed, want, dt * (26.0 if i.y != 0 else 4.5))
	_steer = lerpf(_steer, i.x, 1 - exp(-8 * dt)); var sp := absf(speed)
	var turn := _steer * clampf(speed / 5.0, -1, 1) * (2.5 - clampf(sp, 0, 30) * .042) * (1.35 if brake and sp > 6 else 1.0) * dt * (1.0 if body.on_floor else .35)
	yaw -= turn; if rider: rider.yaw -= turn
	if body.on_floor and sp > 9 and (_drift > 2.6 or brake):
		if _hum2 < 0: _hum2 = .22; Sfx.at("reifen", body.pos, clampf(_drift * .09, .15, .6)); game.fx.rauch(body.pos - heading() * 1.6 + Vector3(0, .15, 0), .45, Color(.82, .82, .85, .5))
		game.reich.drift(_drift, dt)
	_hum2 -= dt
	_step(dt, .28 if brake and sp > 7 else 1.0)
var _hum2 := 0.0
var _boost := 0.0

## Boot: gleitet auf dem Wasser, driftet weit, setzt an Land auf
func _ruder(i: Vector2, brake: bool, dt: float) -> void:
	var k: Dictionary = KINDS.boot; var mx: float = k.max * (1.12 if _boost > 0 else 1.0); _boost -= dt; var want := -i.y * mx; if want < 0: want *= .35
	var ahead := body.pos + heading() * signf(speed) * 14 as Vector3
	if not game.world.is_loaded(floori(ahead.x), floori(ahead.z)) and not draussen(ahead) or maxf(absf(ahead.x), absf(ahead.z)) > 400: want = 0; speed = move_toward(speed, 0, dt * 30)
	speed = move_toward(speed, 0.0 if brake else want, dt * (13.0 if brake else float(k.acc) if absf(want) > absf(speed) else 6.0)); _steer = lerpf(_steer, i.x, 1 - exp(-6 * dt)); var turn := _steer * clampf(speed / 6.0, -1, 1) * 1.55 * dt; yaw -= turn; if rider: rider.yaw -= turn
	_wellen(dt)
## Offene See jenseits der gebauten Welt: überall Wasser
static func draussen(p: Vector3) -> bool: return maxf(absf(p.x), absf(p.z)) > 223.0
func _wellen(dt: float) -> void:
	var w := game.world; var p: Vector3 = body.pos; var v: Vector3 = body.vel; var h := heading(); var s := h.cross(Vector3.UP); var nass := w.gb(floori(p.x), floori(p.y + .1), floori(p.z)) == 50 or w.gb(floori(p.x), floori(p.y - .4), floori(p.z)) == 50 or draussen(p)
	var quer := Vector3(v.x, 0, v.z).dot(s) * exp(-(1.5 if nass else 9.0) * dt); if not nass: speed = move_toward(speed, 0, dt * 26)
	v = h * speed + s * quer + Vector3(0, ((22.62 + sin(Time.get_ticks_msec() * .0017 + p.x * .4) * .07 - p.y) * 5.0) if nass else maxf(v.y - 24 * dt, -20), 0); var vor := absf(speed)
	var nase := p + h * signf(speed) * 1.9 + Vector3(0, .3, 0)
	if vor > .5 and w.box_hits(nase, .7, .8): body.hit_wall = true; v = Vector3(-h.x * signf(speed) * 2, v.y, -h.z * signf(speed) * 2)
	else: body.hit_wall = false
	var wand: bool = body.hit_wall; body.vel = v; w.move_body(body, .95, 1.2, dt, false)
	if wand or body.hit_wall:
		if vor > 6 and _hit < 0: _hit = .6; Sfx.at("crash", p, clampf(vor / 16, .3, 1)); schaden((vor - 5) * 1.4, null); if rider: rider._shake = .5
		speed *= -.2
	_drift = absf(quer)
	if vor > 5 and nass and _hum2 < 0: _hum2 = .07; game.fx.rauch(p - h * 2.4 + Vector3(randf_range(-.6, .6), .35, 0), .55 + vor * .02, Color(.95, .98, 1, .65))
	_hum2 -= dt
func _boot_ai(dt: float) -> void:
	var p: Vector3 = body.pos; var pl := game.player; var to := pl.pos() - p; to.y = 0; var d := to.length()
	if d > 130 or pl.hp <= 0: queue_free(); return
	yaw = rotate_toward(yaw, atan2(-to.x, -to.z), dt * 1.5); speed = move_toward(speed, 23.0 if d > 14 else 11.0, dt * 9); if game.world.gb(floori(p.x + heading().x * 7), 22, floori(p.z + heading().z * 7)) != 50 and not draussen(p + heading() * 7): speed = minf(speed, 5); yaw += dt * 2
	_wellen(dt); _schuss -= dt
	if d < 34 and _schuss < 0: _schuss = .14 if randf() < .8 else 2.2; var m := p + Vector3(0, 1.5, 0) + to.normalized() * 1.8; game.kampf.schuss(m, (pl.pos() + Vector3(0, .9, 0) - m).normalized(), DB.items[DB.id("mp")].gun, self, .07, .4)

func _fliegen(i: Vector2, dt: float) -> void:
	var hoch := (1.0 if Input.is_action_pressed("jump") else 0.0) - (1.0 if Input.is_action_pressed("crouch") else 0.0)
	if not game.laeuft(): hoch = 0
	_roll += dt * 26; speed = 20
	var ziel := heading() * -i.y * float(KINDS.heli.max); var v: Vector3 = body.vel
	if body.on_floor and hoch <= 0: ziel = Vector3.ZERO
	var t := body.pos + v * .8 as Vector3
	if not game.world.is_loaded(floori(t.x), floori(t.z)): ziel = Vector3.ZERO; v.x *= exp(-6 * dt); v.z *= exp(-6 * dt)
	v.x = lerpf(v.x, ziel.x, 1 - exp(-1.3 * dt)); v.z = lerpf(v.z, ziel.z, 1 - exp(-1.3 * dt)); v.y = lerpf(v.y, hoch * 11.0 if body.pos.y < 128 or hoch < 0 else 0.0, 1 - exp(-2.4 * dt))
	_steer = lerpf(_steer, i.x, 1 - exp(-5 * dt)); if not body.on_floor: yaw -= _steer * 1.9 * dt; if rider: rider.yaw -= _steer * 1.9 * dt
	_flug(v, dt)
	if _hum < 0: _hum = .34; Sfx.at("rotor", body.pos, .5)

func _flug(v: Vector3, dt: float) -> void:
	var vor := v.length(); body.vel = v; game.world.move_body(body, 1.0, 2.3, dt, false)
	if body.hit_wall and vor > 6 and _hit < 0: _hit = .6; Sfx.at("crash", body.pos, 1); schaden(vor * 2.2, null); if rider: rider._shake = 1
	_nick = lerpf(_nick, -(body.vel as Vector3).dot(heading()) * .016, 1 - exp(-4 * dt)); _lean = lerpf(_lean, _steer * .22, 1 - exp(-4 * dt))

## Polizeihubschrauber: kreist über dir, leuchtet dich an und schießt ab vier Sternen
func _heli_ai(dt: float) -> void:
	var pol := game.police; var p: Vector3 = body.pos; _roll += dt * 26; speed = 20
	if pol.stars < 3:
		body.vel = (body.vel as Vector3).lerp(Vector3(6, 9, 0), dt); body.pos = p + body.vel * dt
		if p.y > 120: queue_free()
		return
	var g := pol.goal(); var a := Time.get_ticks_msec() * .00028; var z := g + Vector3(cos(a) * 15, 17, sin(a) * 15); var dd := z - p; var v: Vector3 = body.vel
	v = v.lerp(dd.limit_length(20), 1 - exp(-1.2 * dt)); yaw = lerp_angle(yaw, atan2(-(g.x - p.x), -(g.z - p.z)), 1 - exp(-2 * dt)); _flug(v, dt)
	if body.hit_wall: body.pos.y += 9 * dt
	_schuss -= dt
	if pol.seen and pol.stars >= 4 and _schuss < 0 and dd.length() < 20:
		_schuss = .16 if randf() < .84 else 2.6; var m := p + Vector3(0, .5, 0) + heading() * 1.6; var q := game.player.pos() + Vector3(0, .9, 0); game.kampf.schuss(m, (q - m).normalized(), DB.items[DB.id("mp")].gun, self, .055, .45)
	if _hum < 0: _hum = .34; Sfx.at("rotor", p, .5)

# ---------- Verfolgung ----------
const TOR := Rect2(11.5, 42.5, 11.5, 19)
func _chase(dt: float) -> void:
	var p: Vector3 = body.pos; var pol := game.police; var g := pol.goal(); var to := g - p; to.y = 0; var d := to.length(); var pl := game.player; var foot := pl.riding == null
	if d < (15.0 if pol.stars < 3 else 21.0) and foot and deployed < 2:
		speed = move_toward(speed, 0, dt * 20); _step(dt)
		if absf(speed) < 1.5: pol.aussteigen(self)
		return
	if deployed >= 2 and foot and d < 26: speed = move_toward(speed, 0, dt * 12); _step(dt); return
	if not foot: deployed = 0
	var mx: float = KINDS[kind].max; var direct := d < 34 and game.world.sees(p + Vector3(0, 1.2, 0), g + Vector3(0, 1.2, 0)); var aim := g; var want := mx * .66
	if direct:
		way.clear()
		if not foot and pl.riding is Vehicle: want = mx * (.86 if pol.stars < 3 else .97) if d > 8 else maxf(5, absf(pl.riding.speed) + 3.5)
	else:
		if way.is_empty():
			var k := Vector2i(roundi((p.x - 5) / 32), roundi((p.z - 5) / 32)); var at := Vector3(k.x * 32 + 5, Karte.Y, k.y * 32 + 5)
			if at.distance_to(p) > 7: way.append(at)
			else:
				var best := INF; var bd := 0
				for e in 4:
					if not Karte.fahrbar(k + DV[e]): continue
					var c := Vector3((k.x + DV[e].x) * 32 + 5, Karte.Y, (k.y + DV[e].y) * 32 + 5).distance_to(g) + (14.0 if e == (dir ^ 1) else 0.0)
					if c < best: best = c; bd = e
				dir = bd; corner = k + DV[bd]; way.append(lane(corner, dir, dir))
		aim = way[0]; to = aim - p; to.y = 0
		if to.length() < 5: way.pop_front()
	var diff := angle_difference(yaw, atan2(-to.x, -to.z)); yaw += clampf(diff, -2.9 * dt, 2.9 * dt); _steer = lerpf(_steer, clampf(-diff * 2, -1, 1), 1 - exp(-6 * dt)); want *= clampf(cos(diff) + .15, .28, 1)
	for c: Vehicle in game.traffic.cars():
		if c != self and c != pl.riding:
			var o := c.body.pos - p as Vector3; var f := o.dot(heading())
			if f > 0 and f < 3 + speed * .5 and absf(o.dot(heading().cross(Vector3.UP))) < 1.7: want = minf(want, 5)
	if foot and d < 5: want = 0
	# Allererste Fahrt: Die Streife macht Druck, rammt aber nicht
	if game.story.idx <= 1 and not foot and d < 13: want = minf(want, maxf(0, absf(pl.riding.speed) * .8 - (13 - d)))
	# Mannis Tor bleibt frei: davor anhalten statt hineinfahren
	var vor := p + heading() * (3.2 + maxf(speed, 0) * .3)
	if TOR.has_point(Vector2(p.x, p.z)): speed = move_toward(speed, -5, dt * 20); _step(dt); return
	if TOR.has_point(Vector2(vor.x, vor.z)): speed = move_toward(speed, 0, dt * 24); _step(dt); return
	if body.hit_wall or absf(speed) < .6 and want > 3: _stuck += dt
	else: _stuck = maxf(0, _stuck - dt)
	if _stuck > .8:
		speed = -7; yaw += dt * 1.7; _stuck += dt
		if _stuck > 2.4: _stuck = 0; way.clear()
	else: speed = move_toward(speed, want, dt * (24.0 if want < speed else float(KINDS[kind].acc) * .8))
	_step(dt)
	if body.pos.y < 21: queue_free()

func honk() -> void:
	if _horn > 0: return
	_horn = 3.0; Sfx.at("hupe", body.pos, .7)

# ---------- Verkehr ----------
const DV: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
static func lane(k: Vector2i, din: int, dout: int) -> Vector3:
	var x := k.x * 32 + 5.0; var z := k.y * 32 + 5.0
	for d: int in [din, dout]:
		match d:
			0: z = k.y * 32 + 6.9
			1: z = k.y * 32 + 3.1
			2: x = k.x * 32 + 3.1
			3: x = k.x * 32 + 6.9
	return Vector3(x, Karte.Y, z)

var _block := false
var _umsicht := false
func _drive_ai(dt: float) -> void:
	var p: Vector3 = body.pos
	if race and way.is_empty(): race = false
	if way.is_empty():
		var opt: Array[int] = []
		for d in 4: if d != (dir ^ 1) and Karte.fahrbar(corner + DV[d]): opt.append(d)
		var nd: int = opt.pick_random() if opt.size() else dir ^ 1
		if opt.size() > 1 and dir in opt and randf() < .5: nd = dir
		if nd == dir ^ 1: way.append(lane(corner, dir, dir)); way.append(lane(corner, nd, nd))
		else: way.append(lane(corner, dir, nd))
		dir = nd; corner += DV[nd]
	var to := way[0] - p; to.y = 0
	if to.length() < (1.6 if not race else 4.0): way.pop_front(); return
	var ty := atan2(-to.x, -to.z); var diff := angle_difference(yaw, ty); yaw = rotate_toward(yaw, ty, dt * (2.8 if not race else 3.2))
	var want: float = (KINDS[kind].max * .62 if to.length() > 15 else 9.0) if race else (15.0 if _panik > 0 else 9.0) if to.length() > 10 else 4.6
	want *= clampf(cos(diff) + .1, .25, 1); var h := heading(); var block := _block; var vorn := 3.6 if race else 4.4 + speed * .35
	# Umschauen reicht jedes zweite Mal
	_umsicht = not _umsicht
	if _umsicht:
		block = game.world.box_hits(p + h * 2.8 + Vector3(0, .05, 0), .6, 1.2) or not game.world.solid(floori(p.x + h.x * 3.2), 24, floori(p.z + h.z * 3.2)); var qu := h.cross(Vector3.UP)
		if not block:
			for e: Array in game.traffic.obstacles():
				var o := (e[1] as Vector3) - p; o.y = 0
				if o.length_squared() > 81 or e[0] == self: continue
				var f := o.dot(h)
				if f > .5 and f < vorn + (.8 if e[0] is Vehicle else 0.0) and absf(o.dot(qu)) < 1.45: block = true; break
		_block = block
	if race:
		if block: want = minf(want, 7); _stuck = minf(_stuck + dt, 3) if absf(speed) < 1 else 0.0; if _stuck > 1.2: speed = -5; yaw += dt * 1.5; if _stuck >= 3: _stuck = 0
	elif block and _panik <= 0: want = 0; _stuck += dt
	elif block: _stuck += dt; want *= .5
	else: _stuck = maxf(0, _stuck - dt * 2)
	if block and _stuck > 2.5 and p.distance_to(game.player.pos()) < 11: honk()
	if _stuck > 9 and (_stuck > 25 or not game.people._seen(p) or p.distance_to(game.player.pos()) > 30): queue_free(); return
	speed = move_toward(speed, want, dt * (13.0 if want < speed else 5.5)); _steer = lerpf(_steer, clampf(-diff * 2, -1, 1), 1 - exp(-5 * dt)); _step(dt)

func _view(dt: float) -> void:
	_smooth *= exp(-9 * dt)
	if schwimmt(): _lean = lerpf(_lean, _steer * absf(speed) * .012, 1 - exp(-4 * dt)); _nick = lerpf(_nick, clampf(absf(speed) * .009, 0, .2), 1 - exp(-3 * dt))
	elif not fliegt():
		_lean = lerpf(_lean, _steer * absf(speed) * (.0045 if kind != "motorrad" else -.022), 1 - exp(-6 * dt)); _nick = lerpf(_nick, clampf((body.vel as Vector3).y * .035, -.4, .4) if not body.on_floor else 0.0, 1 - exp(-7 * dt)); _roll -= speed * dt / .36
	position = body.pos - Vector3(0, _smooth, 0); rotation = Vector3(_nick, yaw, _lean)
	mat.set_shader_parameter("rad", _roll); mat.set_shader_parameter("lenk", -_steer * .42)
	var l := game.world.light_at(position + Vector3(0, 1.2, 0)); mat.set_shader_parameter("lsky", l.x); mat.set_shader_parameter("lblk", l.y)
	var blau := cop and ai and game.police.stars > 0 or rider != null and kind == "polizei"
	mat.set_shader_parameter("glow", (1.0 if fmod(Time.get_ticks_msec() * .005, 2) < 1 else .35) if blau else 1.0 if rider or game.sky.is_night and ai else .3)
	if fahrer: fahrer.visible = ai or rider != null; _fm.set_shader_parameter("lsky", l.x); _fm.set_shader_parameter("lblk", l.y)
