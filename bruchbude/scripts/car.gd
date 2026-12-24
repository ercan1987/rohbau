class_name Car
extends Node3D
## Knubbelauto. Fährt entlang X
var g: Game
var speed := 0.0
var want := 0.0
var dir := 1.0
var wheels: Array[Node3D] = []
var hull: Node3D
var lamp: Node3D
var _t := randf() * 5
static func make(color: String, kind := "") -> Car:
	var c := Car.new(); var k := Kit.new(); var pc := Kit.col(color, .8); var gl := Kit.col("35607a", .95); var ink := Kit.col(City.INK, .4)
	k.box(Vector3(0, .62, 0), Vector3(3.3, .74, 1.62), pc, .32, 4); k.box(Vector3(-.15, 1.18, 0), Vector3(2.0, .8, 1.42), pc, .3, 4, Basis.IDENTITY, Vector2(.78, .86))
	k.box(Vector3(-.15, 1.2, 0), Vector3(1.55, .46, 1.5), gl, .14, 2, Basis.IDENTITY, Vector2(.82, .9)); k.box(Vector3(-.15, 1.2, 0), Vector3(2.08, .44, 1.14), gl, .14, 2, Basis.IDENTITY, Vector2(.82, .9))
	k.box(Vector3(0, .42, 0), Vector3(3.4, .2, 1.7), Kit.col(City.CREAM, .6), .09, 2)
	for s: float in [-1, 1]:
		k.ball(Vector3(1.6, .72, s * .48), Vector3(.1, .15, .15), Kit.col("fff0c2", .9), 10); k.ball(Vector3(-1.62, .72, s * .52), Vector3(.07, .11, .13), Kit.col(City.RED, .9), 10)
	if kind == "polizei": k.box(Vector3(0, .66, 0), Vector3(3.32, .34, 1.66), Kit.col("3f77c4", .8), .16, 3)
	elif kind == "flucht":
		k.box(Vector3(-.15, 1.62, 0), Vector3(1.5, .07, 1.2), Kit.col(City.CREAM), .03); for i in 2: k.box(Vector3(-.15, 1.76, -.3 + i * .55), Vector3(1.2, .22, .4), Kit.col("b7743f"), .09, 2)
		k.box(Vector3(.2, .7, .82), Vector3(1.4, .36, .02), Kit.col(City.CREAM, .5), .01)
	c.hull = k.node(); c.add_child(c.hull)
	if kind == "polizei":
		var l := Kit.new(); l.box(Vector3(-.15, 1.66, 0), Vector3(.3, .2, .9), Kit.col("4aa3ff", .9), .08, 2); c.lamp = l.node(); c.hull.add_child(c.lamp); (c.lamp as MeshInstance3D).material_override = Kit.material().duplicate()
	for x: float in [-1.02, 1.02]:
		for z: float in [-.74, .74]:
			var w := Kit.new(); w.cyl(Vector3(0, 0, -.12), .36, .24, ink, 16, Basis(Vector3.RIGHT, PI / 2), .08); w.cyl(Vector3(0, 0, .1 if z > 0 else -.14), .17, .05, Kit.col(City.CREAM, .7), 6, Basis(Vector3.RIGHT, PI / 2)); var n := w.node(); n.position = Vector3(x, .36, z); c.add_child(n); c.wheels.append(n)
	return c
func _process(dt: float) -> void:
	speed = move_toward(speed, want, dt * (9 if want < speed else 6)); position.x += speed * dir * dt; rotation.y = 0.0 if dir > 0 else PI; _t += dt
	for w in wheels: w.rotation.z -= speed * dt / .36
	hull.position.y = sin(_t * 22) * .012 * (1 if want > 0 else 0); hull.rotation.z = lerpf(hull.rotation.z, (want - speed) * .012, .1)
	if lamp: (lamp as MeshInstance3D).set("material_override", lamp.get("material_override")); ((lamp as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("glow", .9 if fmod(_t, .4) < .2 else 0.0)
