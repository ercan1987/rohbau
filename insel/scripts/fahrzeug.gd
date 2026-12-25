class_name Fahrzeug
extends Node3D
## Betonmischer (fährt, federt, springt) und Kahn (nur auf Wasser). Vorne ist +z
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
const SCHWIMM := Welt.WASSER - .8
func sitz() -> Vector3: return global_transform * (Vector3(0, 2.15, 1.55) if art == "mischer" else Vector3(0, .55, -1.25))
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
func _mischer(dt: float, gas: float, lenk: float) -> void:
	var turbo := w.stoff(position + Vector3(0, -.15, 0)) == Welt.TURBO and not luft; var mitte: Variant = w.strahl(position + Vector3(0, 1.0, 0), Vector3.DOWN, 6.0); nass = position.y < Welt.WASSER - .5 and (mitte == null or mitte.y < SCHWIMM + .05)
	var voll := (22.0 if turbo else 6.0 if nass else 11.5) if gas > 0 else 5.0
	if not luft: tempo = move_toward(tempo, gas * voll, dt * (26.0 if turbo else 9.0 if gas * tempo < 0 or absf(tempo) > voll else 5.5 if gas else 4.0))
	gier -= lenk * dt * clampf(tempo * .28, -1.5, 1.5); var f := vorn(); var r := Vector3(f.z, 0, -f.x); var n := position + f * tempo * dt; var s := signf(tempo) if tempo != 0 else 1.0; var frei := absf(n.x) < 49 and absf(n.z) < 49
	# Vor der Stoßstange: alles bis zu einer Rampe von etwa 35 Grad nimmt er mit
	for q: float in [-.8, 0.0, .8]:
		var b: Variant = w.strahl(n + f * 2.5 * s + r * q + Vector3(0, 2.4, 0), Vector3.DOWN, 6.0)
		if b != null and b.y - maxf(position.y, SCHWIMM) > 1.8: frei = false
	if frei: position.x = n.x; position.z = n.z; strecke += absf(tempo) * dt
	elif absf(tempo) > 1.5: rumms = 1; Sfx.play("rumms", -8); tempo *= -.3
	else: tempo = 0
	# Räder suchen den Boden, im Wasser schwimmt er
	var H := []
	for e: Vector2 in [Vector2(-.9, 1.6), Vector2(.9, 1.6), Vector2(-.9, -1.4), Vector2(.9, -1.4)]: var p := position + r * e.x + f * e.y; var b: Variant = w.strahl(Vector3(p.x, position.y + 1.9, p.z), Vector3.DOWN, 7.0); H.append(maxf(b.y if b != null else SCHWIMM, SCHWIMM))
	var m: float = maxf((H[0] + H[1] + H[2] + H[3]) / 4, minf((H[0] + H[3]) / 2, (H[1] + H[2]) / 2)); vy -= 20 * dt; var y := position.y + vy * dt
	if y <= m + .02:
		if luft and vy < -5: rumms = 1; Sfx.play("rumms", -6)
		var gummi := w.stoff(position + Vector3(0, -.2, 0)) == Welt.GUMMI and vy < -4; var steig := (m - position.y) / maxf(dt, .001); position.y = lerpf(position.y, m, minf(1, dt * 16)); vy = -vy * .8 if gummi else clampf(steig, 0, 7) * .85 if tempo > 6 else 0.0; luft = gummi
	else: position.y = y; luft = position.y > m + .25
	if not luft: _neig = _neig.lerp(Vector2(atan2((H[2] + H[3] - H[0] - H[1]) / 2, 3.0), atan2((H[1] + H[0] * 0 + H[3] - H[0] - H[2] - H[0] * 0) / 2, 1.8)), minf(1, dt * 9))
	rotation = Vector3(clampf(_neig.x, -.7, .7), gier, clampf(_neig.y, -.5, .5) + lenk * tempo * .008)
	for a in achsen: a.rotate_object_local(Vector3.RIGHT, tempo * dt / .5)
