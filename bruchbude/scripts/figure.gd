class_name Figure
extends Node3D
## Spielfigur aus wenigen runden Teilen: Bohnenkörper, große Nase, Fäustlinge. Schaut in Richtung +Z
var body := Node3D.new()
var hands: Array[Node3D] = []
var feet: Array[Node3D] = []
var pack := Node3D.new()          # Beute auf dem Rücken
var speed := 0.0
var t := randf() * 9
var dizzy := false
var hurry := false
var work := 0.0                   # Hände beschäftigt
var face := 0.0
var bagged: Node3D

static func make(l: Dictionary) -> Figure:
	var f := Figure.new(); var skin := Kit.col(l.get("skin", "f0b48f"), .25); var coat := Kit.col(l.coat, .3); var dark := Kit.col("2a2a35", .5); var hatc := Kit.col(l.get("hatc", City.TEAL), .35)
	var k := Kit.new(); var fat: float = l.get("fat", 1.0)
	k.lathe(Vector3.ZERO, [[0, .14], [.26 * fat, .16], [.37 * fat, .3], [.39 * fat, .5], [.33 * fat, .78], [.23, .96], [.15, 1.02]], coat, 18)
	if l.has("belt"): k.lathe(Vector3.ZERO, [[.385 * fat, .36], [.41 * fat, .39], [.41 * fat, .47], [.385 * fat, .5]], Kit.col(l.belt, .5), 18); k.box(Vector3(0, .43, .4 * fat), Vector3(.16, .14, .05), Kit.col(City.MUST, .8), .03)
	if l.has("scarf"): k.lathe(Vector3.ZERO, [[.2, .86], [.27, .9], [.28, .98], [.2, 1.04]], Kit.col(l.scarf, .2), 16)
	if l.has("tie"): k.box(Vector3(0, .74, .34), Vector3(.1, .34, .05), Kit.col(l.tie, .4), .02, 1, Basis(Vector3.RIGHT, -.3))
	var h := Vector3(0, 1.26, 0)
	k.ball(h, Vector3(.33, .35, .32), skin, 18); k.ball(h + Vector3(0, -.03, .36), Vector3(.13, .12, .17) * float(l.get("nose", 1.0)), Kit.col(l.get("nosec", "ee8f78"), .55), 12)
	for s: float in [-1, 1]:
		k.ball(h + Vector3(s * .13, .08, .275), Vector3(.075, .09, .05), Kit.col("ffffff", .7), 10); k.ball(h + Vector3(s * .125, .08, .318), Vector3(.036, .048, .025), dark, 8); k.ball(h + Vector3(s * .33, -.02, 0), Vector3(.06, .09, .07), skin, 8)
		k.box(h + Vector3(s * .13, .2, .29), Vector3(.13, .035, .05), Kit.col(l.get("hair", "3a2c28")), .015, 1, Basis(Vector3.BACK, s * float(l.get("brow", -.2))))
	if l.has("mask"):
		k.lathe(h, [[.325, .0], [.345, .03], [.345, .14], [.32, .17]], Kit.col(l.mask, .4), 18)
		for s: float in [-1, 1]: k.ball(h + Vector3(s * .125, .085, .33), Vector3(.08, .062, .04), Kit.col("ffffff", .7), 10); k.ball(h + Vector3(s * .115, .085, .368), Vector3(.032, .042, .02), dark, 8)
	if l.has("bart"): for s: float in [-1, 1]: k.ball(h + Vector3(s * .1, -.13, .32), Vector3(.13, .06, .06), Kit.col(l.bart, .2), 10, Basis(Vector3.BACK, -s * .25))
	match l.get("hat", ""):
		"muetze": k.lathe(h, [[.345, .14], [.37, .17], [.37, .26], [.34, .28], [.3, .42], [.18, .52], [0, .56]], hatc, 18); k.ball(h + Vector3(0, .58, 0), Vector3.ONE * .09, Kit.col(City.CREAM, .1), 8)
		"kappe": k.lathe(h, [[.34, .16], [.35, .26], [.44, .36], [.42, .42], [.0, .46]], hatc, 18); k.ball(h + Vector3(0, .17, .3), Vector3(.24, .035, .16), dark, 12); k.cyl(h + Vector3(0, .3, .38), .07, .04, Kit.col(City.MUST, .8), 10, Basis(Vector3.RIGHT, PI / 2 - .3))
		"helm": k.lathe(h, [[.36, .1], [.39, .13], [.38, .25], [.3, .43], [.14, .52], [0, .54]], hatc, 18); k.box(h + Vector3(0, .5, -.02), Vector3(.12, .1, .5), Kit.col(City.MUST, .7), .05)
		"hut": k.lathe(h, [[.52, .2], [.53, .23], [.34, .26], [.31, .28], [.29, .46], [.2, .5], [0, .5]], hatc, 20)
		"haar": k.ball(h + Vector3(0, .12, -.06), Vector3(.37, .32, .36), Kit.col(l.get("hair", "3a2c28"), .2), 14)
		"dutt": k.ball(h + Vector3(0, .12, -.06), Vector3(.37, .32, .36), Kit.col(l.get("hair", "3a2c28"), .2), 14); k.ball(h + Vector3(0, .5, -.12), Vector3.ONE * .16, Kit.col(l.get("hair", "3a2c28"), .2), 10)
	f.body.add_child(k.node()); f.add_child(f.body); f.pack.position = Vector3(0, .55, -.42); f.body.add_child(f.pack)
	for s: float in [-1, 1]:
		var a := Kit.new(); a.ball(Vector3.ZERO, Vector3(.115, .125, .125), Kit.col(l.get("glove", l.get("skin", "f0b48f")), .35), 10); var an := a.node(); an.position = Vector3(s * .47 * fat, .55, .08); f.add_child(an); f.hands.append(an)
		var b := Kit.new(); b.ball(Vector3(0, .09, .05), Vector3(.13, .1, .2), Kit.col(l.get("shoe", "4a3a35"), .45), 10); var bn := b.node(); bn.position = Vector3(s * .17, 0, 0); f.add_child(bn); f.feet.append(bn)
	return f

func _process(dt: float) -> void:
	t += dt * (2.2 + speed * 3.2); rotation.y = lerp_angle(rotation.y, face, 1 - exp(-14 * dt))
	var m := clampf(speed / 3.0, 0, 1.3); var s := sin(t)
	body.position.y = absf(s) * .11 * m + sin(t * .9) * .012; body.rotation = Vector3(m * .13, 0, s * .1 * m); body.scale = Vector3(1, 1 + sin(t * 2) * .03 * m, 1)
	for i in 2:
		var g := s if i == 0 else -s; var x := -1.0 if i == 0 else 1.0
		feet[i].position = Vector3(x * .17, maxf(0, g) * .2 * m, cos(t + (0.0 if i == 0 else PI)) * .24 * m)
		var up := .75 if hurry and speed > .5 else .0
		hands[i].position = hands[i].position.lerp(Vector3(x * (.47 - up * .06), .55 + up * .55 + absf(s) * .07 * m, .1 - g * .24 * m) if work <= 0 else Vector3(x * .16, .72 + sin(t * 9 + i * 2) * .06, .5), 1 - exp(-16 * dt))
	if dizzy: body.rotation.z += sin(t * 2.4) * .22; body.rotation.x += cos(t * 1.9) * .12
	for i in pack.get_child_count(): var c := pack.get_child(i) as Node3D; c.rotation.z = sin(t - i * .35) * .035 * (i + 1) * (.4 + m)
