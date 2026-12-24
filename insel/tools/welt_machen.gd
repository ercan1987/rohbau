extends SceneTree
## Formt die Startinsel und legt sie samt fertigen Netzen in assets/welt/insel.bin ab:
## godot --headless --path . -s tools/welt_machen.gd
var w: Welt
var r := FastNoiseLite.new()
func g(x: float, z: float, cx: float, cz: float, a: float, b: float) -> float: return a * exp(-((x - cx) * (x - cx) + (z - cz) * (z - cz)) / (b * b))
func hoch(x: float, z: float) -> float:
	var n := r.get_noise_2d(x, z); var l := Vector2(x + 2, z).length() + n * 4
	var h := 2.0 + 4.6 * smoothstep(20.0, 13.5, l) + n * .7 + g(x, z, -6, -7, 5.2, 6.0) + g(x, z, 5, -9, 1.6, 4.5) - g(x, z, 4, 3, .5, 6)
	h = maxf(h, 2.0 + 5.0 * smoothstep(6.0, 2.8, Vector2(x - 20, z + 16).length() + n * 2)); return h
func smin(a: float, b: float, k: float) -> float: var q := maxf(k - absf(a - b), 0) / k; return minf(a, b) - q * q * k * .25
func kap(p: Vector3, a: Vector3, b: Vector3, d: float) -> float: var e := b - a; return p.distance_to(a + e * clampf((p - a).dot(e) / e.length_squared(), 0, 1)) - d
func elli(p: Vector3, c: Vector3, q: Vector3) -> float: var k := (p - c) / q; return (k.length() - 1) * minf(q.x, minf(q.y, q.z))
func _init() -> void:
	r.seed = 5; r.frequency = .07; r.fractal_octaves = 3; w = Welt.new(); w.S.resize(Welt.NN * Welt.NY); w.M.resize(Welt.NN * Welt.NY)
	for z in Welt.N:
		for x in Welt.N:
			var q := Welt.O + Vector3(x, 0, z) * Welt.V; var h := hoch(q.x, q.z)
			for y in Welt.NY:
				var p := Vector3(q.x, y * Welt.V, q.z); var i := x + z * Welt.N + y * Welt.NN; var d := (p.y - h) * .78; var t := h - p.y
				var m := Welt.SAND if h < 6.0 or p.y < 4.6 else Welt.GRAS if t < .75 else Welt.LEHM if t < 2.8 else Welt.STEIN
				if h > 9.6 and t < 3: m = Welt.STEIN if h > 10.6 + r.get_noise_2d(p.x * 4, p.z * 4) else m
				# Pilzfelsen, Felsbogen, Höhle
				var f := smin(kap(p, Vector3(-15, 2, 11), Vector3(-15.4, 11, 11.4), 1.7), elli(p, Vector3(-15.5, 11.6, 11.4), Vector3(3.6, 1.3, 3.3)), 1.4)
				for j in 8: var a := PI * j / 8; var b := PI * (j + 1) / 8; f = minf(f, kap(p, Vector3(11.5 + cos(a) * 3.2, 4.6 + sin(a) * 4.4, 9.5 + cos(a)), Vector3(11.5 + cos(b) * 3.2, 4.6 + sin(b) * 4.4, 9.5 + cos(b)), .85))
				if f < d and f < 1: m = Welt.STEIN if p.y > 5.4 else m
				d = smin(d, f, 1.2)
				var l := minf(kap(p, Vector3(.5, 7.6, -2.5), Vector3(-5, 7.0, -6.5), 1.35), elli(p, Vector3(-7, 7.4, -8), Vector3(3.2, 2.0, 3.0))); d = -smin(-d, l, .8)
				# Reste der pleitegegangenen Baufirma: kaputte Kuppel, Rohrbogen, Platte
				var ru := absf(p.distance_to(Vector3(9, 6.6, -5)) - 3.4) - .3; ru = maxf(ru, 5.6 - p.y); ru = maxf(ru, -(p.distance_to(Vector3(7.2, 9.2, -2.8)) - 2.6)); ru = maxf(ru, -(p.distance_to(Vector3(11.6, 7, -7.4)) - 1.3))
				var pl := maxf(Vector2(p.x - 1.5, p.z - 9.5).length() - 4.0, absf(p.y - 6.0) - .55); ru = minf(ru, pl)
				if ru < d: m = Welt.BETON
				d = smin(d, ru, .25)
				if y < 4: d = minf(d, -.5); m = Welt.STEIN
				w.S[i] = clampi(int(128 + d / Welt.V * Welt.K), 1, 255); w.M[i] = m
	w.alles(); var t0 := Time.get_ticks_msec()
	w.rechne(1000000000); print("Netz: %d ms" % (Time.get_ticks_msec() - t0)); w.sichern("res://assets/welt/insel.bin", true)
	var ec := 0; var falsch := 0
	for b: Variant in w._block:
		if b == null: continue
		ec += b[0].size(); for i in range(0, b[4].size(), 3): var p: Vector3 = b[0][b[4][i]]; var k: Vector3 = (b[0][b[4][i + 1]] - p).cross(b[0][b[4][i + 2]] - p); if k.dot(b[1][b[4][i]]) > 0: falsch += 1
	print("Ecken %d, falsch herum %d" % [ec, falsch])
	for f: Array in [[Vector3(1.5, 6.5, 9.5), 1.0]]: var t1 := Time.get_ticks_usec(); w.saug(f[0], .8); var t2 := Time.get_ticks_usec(); var n := w._schmutz.size(); w.rechne(1000000); print("Saugen %.1f ms, %d Teilnetze %.1f ms" % [(t2 - t1) / 1000.0, n, (Time.get_ticks_usec() - t2) / 1000.0])
	var t1 := Time.get_ticks_usec(); var u := w.auftrag("kuppel", Vector3(74, 17, 74), Vector3.ZERO, .75, 7.5, 5, 12, 27); print("Kuppel %d Zellen %.1f ms" % [u, (Time.get_ticks_usec() - t1) / 1000.0]); quit()
