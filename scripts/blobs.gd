class_name Blobs
extends MultiMeshInstance3D
## Schattenflecken in einem einzigen Zeichenaufruf
const MAX := 48
var game: Main
func _ready() -> void:
	var q := PlaneMesh.new(); q.size = Vector2.ONE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/blob.gdshader"); m.render_priority = 1
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.mesh = q; multimesh.instance_count = MAX; multimesh.visible_instance_count = 0
	material_override = m; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-1e5, -100, -1e5), Vector3(2e5, 300, 2e5)); process_priority = 5
func _process(_dt: float) -> void:
	visible = game.active and not game.sky.shadows
	if not visible: return
	var n := 0; var pp := game.player.pos(); var w := game.world
	var a: Array = []
	if game.player.riding == null:
		# Unter der springenden Figur den Boden suchen
		var g := pp; var k := 0
		while k < 5 and not w.solid(floori(g.x), floori(g.y - .1), floori(g.z)): g.y = floorf(g.y - .1); k += 1
		if k < 5: a.append([Vector3(pp.x, g.y, pp.z), 0.0, Vector2(1.0, 1.0) * (1.0 - k * .12)])
	for p: Person in game.people.all(): if p.body.pos.distance_squared_to(pp) < 1100: a.append([p.position, 0.0, Vector2(1, 1)])
	for c: Vehicle in game.traffic.cars(): if c.body.pos.distance_squared_to(pp) < 2300: a.append([c.position, c.yaw, Vector2(2.6, 5.0)])
	for m: Machine in game.machines.all(): if m.kind != "drohne" and m.body.pos.distance_squared_to(pp) < 1600: a.append([m.body.pos, m.yaw, Vector2(2.8, 3.4)])
	for e: Array in a:
		if n >= MAX: break
		multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, e[1]).scaled_local(Vector3(e[2].x, 1, e[2].y)), e[0] + Vector3(0, .035, 0))); n += 1
	multimesh.visible_instance_count = n
