class_name Fx
extends Node3D
## Splitter, Funken, Konfetti und einsammelbare Fundstücke.
class Pickup extends Node3D:
	var id := 0
	var n := 1
	var body := {"pos": Vector3.ZERO, "vel": Vector3.ZERO, "on_floor": false, "hit_wall": false, "stepped": 0.0}
	var age := 0.0
	var pull := false
var game: Main
var _hm: ShaderMaterial
var _mats: Dictionary = {}

func _ready() -> void: _hm = Toon.held_mat()

func drop(at: Vector3, id: int, n: int) -> void:
	if id == 0 or n <= 0: return
	var p := Pickup.new(); p.id = id; p.n = n
	p.body.pos = at + Vector3(randf_range(-.15, .15), -.1, randf_range(-.15, .15)); p.body.vel = Vector3(randf_range(-1.4, 1.4), 3, randf_range(-1.4, 1.4))
	var m := MeshInstance3D.new()
	if DB.is_block(id): m.mesh = Toon.block_mesh(id); m.material_override = _hm; m.scale = Vector3.ONE * .24
	else:
		var q := QuadMesh.new(); q.size = Vector2(.42, .42); m.mesh = q
		if not _mats.has(id):
			var s := StandardMaterial3D.new(); s.albedo_texture = DB.icon3d(id); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; s.billboard_keep_scale = true; _mats[id] = s
		m.material_override = _mats[id]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(m); p.position = p.body.pos; add_child(p)

func _process(dt: float) -> void:
	if not game.active: return
	dt = minf(dt, .05)
	var pp := game.player.pos() + Vector3(0, .8, 0)
	for p: Node in get_children():
		if not p is Pickup: continue
		var k := p as Pickup
		k.age += dt
		var d: float = pp.distance_to(k.body.pos)
		if k.age > .45 and d < 2.6 and game.player.hp > 0: k.pull = true
		if k.pull:
			k.body.pos = (k.body.pos as Vector3).move_toward(pp, dt * (6 + k.age * 4))
			if d < .5:
				var rest := game.player.inv.add(k.id, k.n)
				if rest < k.n: Sfx.play("plopp", .5); game.hud.gained(k.id, k.n - rest)
				if rest > 0:
					k.n = rest; k.pull = false; k.age = -3
					Bus.toast.emit("Inventar voll", "kiste")
				else: k.queue_free()
		else:
			k.body.vel.y -= 16 * dt
			game.world.move_body(k.body, .11, .22, dt, false)
			if k.body.on_floor: k.body.vel = Vector3.ZERO
		if k.age > 240 or k.body.pos.y < -10: k.queue_free()
		k.position = k.body.pos + Vector3(0, .22 + sin(k.age * 3) * .05, 0)
		k.rotation.y = k.age * 1.6

func _burst(at: Vector3, col: Color, n: int, size: float, speed: float, life: float, grav: float, unshaded := false, grad: Gradient = null) -> void:
	var c := CPUParticles3D.new(); c.one_shot = true; c.amount = n; c.lifetime = life; c.explosiveness = 1.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; c.emission_box_extents = Vector3.ONE * .35 if speed < 5 else Vector3.ONE * .1
	c.direction = Vector3.UP; c.spread = 85 if speed < 7 else 50; c.initial_velocity_min = speed * .4; c.initial_velocity_max = speed; c.gravity = Vector3(0, -grav, 0)
	c.scale_amount_min = .5; c.scale_amount_max = 1.2; c.angular_velocity_max = 300
	var b := BoxMesh.new(); b.size = Vector3.ONE * size
	var m := StandardMaterial3D.new(); m.albedo_color = Color.WHITE; m.vertex_color_use_as_albedo = true; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_is_srgb = true
	b.material = m; c.mesh = b
	if grad: c.color_initial_ramp = grad
	else:
		var l := game.world.light_at(at); var br := 1.0 if unshaded else clampf(maxf(l.x * (.35 if game.sky.is_night else 1.0), l.y), .12, 1.0)
		var g := Gradient.new(); g.set_color(0, (col * (br * .75)).clamp()); g.set_color(1, (col * (br * 1.1)).clamp()); c.color_initial_ramp = g
		c.color_initial_ramp.set_color(0, Color(c.color_initial_ramp.get_color(0), 1)); c.color_initial_ramp.set_color(1, Color(c.color_initial_ramp.get_color(1), 1))
	add_child(c); c.position = at; c.emitting = true
	get_tree().create_timer(life + .3).timeout.connect(c.queue_free)

func chips(at: Vector3, id: int, n: int) -> void: _burst(at, DB.layer_color[DB.tex[id * 6]], n, .085, 3.2, .7, 13)
func sparks(at: Vector3) -> void: _burst(at, Color("ffd35a"), 12, .045, 6.0, .45, 12, true)
func confetti(at: Vector3) -> void:
	var g := Gradient.new(); g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0, .25, .5, .75]); g.colors = PackedColorArray([Color("e3402d"), Color("f7c21f"), Color("2f7fd0"), Color("f7f5ee")])
	for i in 4: _burst(at + Vector3(randf_range(-2, 2), 1, randf_range(-2, 2)), Color.WHITE, 60, .12, 13.0, 3.2, 7, true, g)
