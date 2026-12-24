class_name Mensch
extends Node3D
## Bewohner: stehen, laufen, rutschen bei Schieflage, jubeln, geraten in Panik
var arme: Array[MeshInstance3D] = []
var kopf := MeshInstance3D.new()
var leib := MeshInstance3D.new()
var laune := 0
var panik := 0.0
var jubel := 0.0
var trommel := false
var x := 0.0
var ziel := 0.0
var von := -1.0
var bis := 1.0
var boden := 0.0
var _t := randf() * 9
var _w := 1.0

func _init(look: Array, mat: Material) -> void:
	var kl := Bau.innen(look[0]); var ha := Bau.innen(look[2]); var hut: String = look[1]; var ink := Bau.innen("1e2340"); var gr := Bau.innen("d8d4ca")
	var k := Bau.new(); k.lathe(Vector3(0, .16, 0), [[0, 0], [.27, 0], [.31, .1], [.27, .5], [.17, .82], [0, .86]], kl, 12)
	for s in [-.13, .13]: k.box(Vector3(s, .08, .05), Vector3(.18, .17, .3), ink, .06)
	if hut in ["schaffner", "pilot"]: k.box(Vector3(0, .7, .19), Vector3(.09, .32, .04), Bau.innen("d8332a"), .02, 1, Basis(Vector3.RIGHT, -.2))
	if hut == "koch": k.box(Vector3(0, .42, .25), Vector3(.34, .5, .05), Bau.innen("8f3f30"), .03, 1, Basis(Vector3.RIGHT, -.1))
	if hut == "glatze": k.ball(Vector3(0, .72, .2), Vector3(.05, .06, .04), Bau.innen("e8482f"), 7)
	leib.mesh = k.mesh(); k = Bau.new()
	k.ball(Vector3(0, .22, 0), Vector3(.25, .27, .24), ha, 14); k.ball(Vector3(0, .19, .25), Vector3(.07, .08, .1), ha.darkened(.12), 9)
	for s in [-.095, .095]: k.ball(Vector3(s, .28, .2), Vector3(.035, .05, .03), ink, 7)
	match hut:
		"schaffner", "pilot": var c := Bau.innen("27305a" if hut == "schaffner" else "1e2a4a"); k.lathe(Vector3(0, .37, 0), [[.25, 0], [.25, .08], [.31, .16], [.28, .2], [0, .2]], c, 14); k.box(Vector3(0, .38, .26), Vector3(.34, .03, .18), ink, .01); k.box(Vector3(0, .45, .28), Vector3(.1, .08, .03), Bau.innen("e0a52e"), .02)
		"stirnband": k.ball(Vector3(0, .32, -.03), Vector3(.27, .24, .25), Bau.innen("6b3a20"), 12); k.ball(Vector3(0, .28, -.33), Vector3(.1, .2, .1), Bau.innen("6b3a20"), 8); k.lathe(Vector3(0, .32, 0), [[.262, 0], [.262, .07]], Bau.innen("f7f2e6"), 14); k.ball(Vector3(.12, .02, .24), Vector3.ONE * .045, Bau.innen("e0a52e"), 6)
		"glatze": k.box(Vector3(0, .13, .24), Vector3(.26, .06, .06), Bau.innen("4a3020"), .03)
		"zipfel": k.lathe(Vector3(0, .34, 0), [[.27, 0], [.2, .16], [.06, .4], [0, .46]], Bau.innen("d8432f"), 12, Basis(Vector3.BACK, .25)); k.ball(Vector3(-.12, .79, 0), Vector3.ONE * .07, Bau.innen("f7f2e6"), 7); k.box(Vector3(0, .02, .19), Vector3(.24, .2, .12), gr, .05)
		"koch": k.lathe(Vector3(0, .4, 0), [[.22, 0], [.22, .16], [.32, .26], [.28, .4], [0, .44]], Bau.innen("fbf8f0"), 14); k.box(Vector3(0, .11, .24), Vector3(.3, .07, .06), Bau.innen("4a3020"), .03)
		"handtuch": k.ball(Vector3(0, .36, -.02), Vector3(.26, .16, .24), Bau.innen("f4e7a0"), 10); k.box(Vector3(0, .03, .18), Vector3(.28, .22, .12), Bau.innen("e6c878"), .05)
		"dutt": k.ball(Vector3(0, .32, -.04), Vector3(.28, .24, .25), gr, 12); k.ball(Vector3(0, .58, -.05), Vector3.ONE * .13, gr, 9); for s in [-.095, .095]: k.lathe(Vector3(s, .28, .225), [[.075, 0], [.075, .02]], Bau.innen("e0a52e"), 10, Basis(Vector3.RIGHT, PI / 2))
		"mähne": k.ball(Vector3(0, .3, -.06), Vector3(.33, .3, .26), Bau.innen("e0762c"), 12); k.ball(Vector3(-.22, .1, -.06), Vector3(.12, .28, .16), Bau.innen("e0762c"), 9); k.ball(Vector3(.22, .1, -.06), Vector3(.12, .28, .16), Bau.innen("e0762c"), 9); k.box(Vector3(0, .29, .22), Vector3(.34, .09, .05), ink, .03)
		"hut", "stroh": var c := Bau.innen("8fc4b0" if hut == "hut" else "e6c35a"); k.lathe(Vector3(0, .37, 0), [[0, 0], [.42, 0], [.42, .03], [.24, .05], [.2, .22], [0, .24]], c, 14)
		"haube": k.ball(Vector3(0, .36, -.03), Vector3(.28, .2, .26), Bau.innen("f7f2e6"), 12); k.box(Vector3(0, .36, .1), Vector3(.5, .08, .32), Bau.innen("e8482f"), .03)
		"professor": for s in [-1, 1]: k.ball(Vector3(s * .25, .32, -.03), Vector3(.16, .17, .17), Bau.innen("f4f1ea"), 9); k.lathe(Vector3(s * .095, .28, .225), [[.08, 0], [.08, .02]], ink, 10, Basis(Vector3.RIGHT, PI / 2))
		"brille": k.ball(Vector3(0, .31, -.05), Vector3(.28, .26, .26), Bau.innen("3a2a28"), 12); k.box(Vector3(0, .28, .235), Vector3(.36, .1, .03), Bau.innen("d8332a"), .03); k.box(Vector3(0, .1, -.12), Vector3(.5, .3, .2), Bau.innen("3a2a28"), .08)
	kopf.mesh = k.mesh(); kopf.position.y = 1.0
	k = Bau.new(); k.lathe(Vector3(0, -.5, 0), [[0, 0], [.07, .02], [.08, .1], [.065, .5], [0, .54]], kl, 8); k.ball(Vector3(0, -.52, 0), Vector3.ONE * .09, ha, 8); var am := k.mesh()
	for s in [-1.0, 1.0]: var a := MeshInstance3D.new(); a.mesh = am; a.position = Vector3(s * .22, .9, 0); add_child(a); arme.append(a)
	add_child(leib); add_child(kopf)
	for c: MeshInstance3D in [leib, kopf, arme[0], arme[1]]: c.material_override = mat; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

## kipp: Schieflage des Raums (Bogenmaß), unruhe: wie sehr es gerade wackelt
func schritt(dt: float, kipp: float, unruhe: float) -> void:
	_t += dt; panik = maxf(0, panik - dt); jubel = maxf(0, jubel - dt)
	if unruhe > .55: panik = maxf(panik, .9)
	var geht := false
	if absf(kipp) > .2: x += -signf(kipp) * dt * (absf(kipp) - .14) * 7
	elif panik > 0: x += sin(_t * 9) * dt * 1.4
	else:
		if absf(ziel - x) < .06:
			_w -= dt
			if _w < 0: _w = randf_range(1.2, 4.5); ziel = randf_range(von, bis)
		elif not trommel: x = move_toward(x, ziel, dt * .7); geht = true
	x = clampf(x, von, bis); var h := 0.0
	if jubel > 0: h = absf(sin(_t * 9)) * .3
	position = Vector3(x, boden + h + (absf(sin(_t * 8)) * .05 if geht else 0.0), position.z)
	rotation.z = lerpf(rotation.z, clampf(-kipp * .8, -.5, .5) + (sin(_t * 8) * .06 if geht else 0.0), minf(1, dt * 8)); rotation.y = lerp_angle(rotation.y, (signf(ziel - x) * 1.0 if geht else 0.0), minf(1, dt * 8))
	var hoch := 0.0; var wink := 0.0
	if panik > 0: hoch = 2.7; wink = sin(_t * 22) * .35
	elif jubel > 0: hoch = 2.5; wink = sin(_t * 12) * .25
	elif trommel: hoch = 1.2; wink = sin(_t * 20) * .5
	elif laune < 0: hoch = .55
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var a := arme[i]; var b := hoch + wink * (s if trommel else 1.0)
		a.rotation = Vector3(-b if trommel or (laune < 0 and panik <= 0 and jubel <= 0) else 0.0, 0, s * (b if hoch > 2 else .22)); 
	kopf.rotation.z = sin(_t * (3 if laune >= 0 else 14)) * (.08 if laune >= 0 else .04); leib.scale.y = 1 + sin(_t * 2.4) * .015
