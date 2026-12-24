class_name Teil
extends RigidBody3D
## Ein Fundstück im Turm. Bewegt sich nur in der Bildebene, deshalb klappt Stapeln auch mit dem Daumen
signal knall(staerke: float, wo: Vector3)
var id := ""
var d := {}
var zustand := "frei"             # haken, frei, drin (Bewohner eingezogen)
var ruhe := 0.0
var im_haus := false
var auf_boden := false
var frei_oben := true
var punkte := 0
var gruende: Array = []           # [Wert, Satz]
var wer: Mensch
var mat: ShaderMaterial
var lampe := MeshInstance3D.new()
var an := 0.0
var heb := 0.0
var name_z := ""                  # „Cousin“, wenn das Teil zum zweiten Mal kommt
var trage := 0.0                  # Trägheitsmoment
var unruhe := 0.0
var _lw := 0.0
var _lv := 0.0
var _v := Vector3.ZERO
var _kt := 0.0

static func bild(i: String, m: Material) -> Node3D:
	var n := Node3D.new(); var z := Teile.netze(i); var a := MeshInstance3D.new(); a.mesh = z[0]; a.material_override = m; n.add_child(a)
	if z[1]: var b := MeshInstance3D.new(); b.mesh = z[1]; b.material_override = Teile.durchsichtig(); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(b)
	return n

func _init(i: String, m: ShaderMaterial) -> void:
	id = i; d = Teile.D(i); mat = m.duplicate(); mass = d.m; add_child(bild(i, mat))
	for h: PackedVector2Array in Teile.hüllen(i):
		var s := ConvexPolygonShape3D.new(); var q := PackedVector3Array(); for e in h: q.append(Vector3(e.x, e.y, -2)); q.append(Vector3(e.x, e.y, 2))
		s.points = q; s.margin = .02; var c := CollisionShape3D.new(); c.shape = s; add_child(c)
	var r := Teile.maß(i); trage = mass * (r.size.x * r.size.x + r.size.y * r.size.y) / 12.0
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0, r.get_center().y - r.size.y * .12, 0)
	var pm := PhysicsMaterial.new(); pm.friction = .95; pm.bounce = 0; physics_material_override = pm
	axis_lock_linear_z = true; axis_lock_angular_x = true; axis_lock_angular_y = true; linear_damp = .05; angular_damp = .25; continuous_cd = true; can_sleep = true
	if i != "pfeiler":
		lampe.mesh = Teile.lampennetz(); lampe.material_override = mat; lampe.position = Teile.netze(i)[2]; lampe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(lampe)

func einziehen() -> void:
	zustand = "drin"
	if d.look.is_empty() or wer: return
	wer = Mensch.new(d.look, mat); add_child(wer); var r := Teile.maß(id); wer.boden = r.position.y + .17; wer.position.z = 1.15; wer.von = r.position.x + .6; wer.bis = r.end.x - .6
	match id:
		"kirche": wer.von = -.8; wer.bis = .8
		"sauna": wer.von = -.85; wer.bis = .85
		"bad": wer.boden = .28; wer.position.z = .4; wer.von = -.9; wer.bis = 1.9
		"probe": wer.trommel = true; wer.x = .3; wer.von = -2.0; wer.bis = 2.0; wer.position.z = -.75
		"camper": wer.von = -1.6; wer.bis = 1.6
		"imbiss": wer.position.z = -.35; wer.von = -.8; wer.bis = .8
		"baecker": wer.von = -1.4; wer.bis = 1.4
	wer.jubel = 1.4

func auszug() -> void:
	if wer: wer.queue_free(); wer = null
	punkte = 0; gruende = []

func wort(n: String) -> String: return ("Cousin von " if n != "" else "") + str(d.wer)
func _poly(p: PackedVector2Array) -> PackedVector2Array:
	var t := Transform2D(global_rotation.z, Vector2(global_position.x, global_position.y)); return t * p
func umriss() -> PackedVector2Array: return _poly(d.p)
func hüllen() -> Array: return Teile.hüllen(id).map(func(h: PackedVector2Array) -> PackedVector2Array: return _poly(h))
func oben() -> float:
	var y := -INF
	for e in umriss(): y = maxf(y, e.y)
	return y
func unten() -> float:
	var y := INF
	for e in umriss(): y = minf(y, e.y)
	return y
func trifft(p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, umriss())
func neigung() -> float: return wrapf(global_rotation.z, -PI, PI)

func _physics_process(dt: float) -> void:
	var dv := (linear_velocity - _v).length(); _v = linear_velocity; _kt -= dt
	if dv > 1.6 and _kt < 0 and zustand != "haken": _kt = .25; knall.emit(minf(1, dv * mass / 30.0), global_position)
	unruhe = lerpf(unruhe, linear_velocity.length() + absf(angular_velocity.z) * 1.5, minf(1, dt * 6))
	if linear_velocity.length() < .12 and absf(angular_velocity.z) < .08: ruhe += dt
	else: ruhe = 0
	# Hängelampe: zeigt, wie schief es ist
	var k := -global_rotation.z - _lw; _lv += (k * 26 - _lv * 1.6 - (linear_velocity.x - _lv * 0) * .0) * dt; _lw += _lv * dt; lampe.rotation.z = _lw

func _process(dt: float) -> void:
	an = move_toward(an, 1.0 if wer else 0.0, dt * 2.5); mat.set_shader_parameter("an", an); mat.set_shader_parameter("heb", heb)
	if wer: wer.laune = punkte; wer.schritt(dt, neigung(), unruhe if zustand == "drin" else 0.0)
