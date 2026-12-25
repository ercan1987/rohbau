extends SceneTree
## Formt alle Startinseln und legt sie samt fertigen Netzen in assets/welt/insel.bin ab:
## godot --headless --path . -s tools/welt_machen.gd
var w: Welt
var r := FastNoiseLite.new()
const VULKAN := Vector2(-33, -27)
const MOOR := Vector2(32, 28)
const HIMMEL := Vector2(35, -33)
func g(x: float, z: float, cx: float, cz: float, a: float, b: float) -> float: return a * exp(-((x - cx) * (x - cx) + (z - cz) * (z - cz)) / (b * b))
func smin(a: float, b: float, k: float) -> float: var q := maxf(k - absf(a - b), 0) / k; return minf(a, b) - q * q * k * .25
func kap(p: Vector3, a: Vector3, b: Vector3, d: float) -> float: var e := b - a; return p.distance_to(a + e * clampf((p - a).dot(e) / e.length_squared(), 0, 1)) - d
func elli(p: Vector3, c: Vector3, q: Vector3) -> float: var k := (p - c) / q; return (k.length() - 1) * minf(q.x, minf(q.y, q.z))
func _init() -> void:
	r.seed = 5; r.frequency = .07; r.fractal_octaves = 3; w = Welt.new(); w.S.resize(Welt.NN * Welt.NY); w.S.fill(255); w.M.resize(Welt.NN * Welt.NY)
	for z in Welt.N:
		for x in Welt.N:
			var q := Welt.O + Vector3(x, 0, z) * Welt.V; var n := r.get_noise_2d(q.x, q.z); var P := Vector2(q.x, q.z); var ort := 0; var h := 2.0
			var l := Vector2(q.x + 2, q.z).length() + n * 4; h = 2.0 + 4.6 * smoothstep(20.0, 13.5, l) + n * .7 + g(q.x, q.z, -6, -7, 5.2, 6.0) + g(q.x, q.z, 5, -9, 1.6, 4.5) - g(q.x, q.z, 4, 3, .5, 6); h = maxf(h, 2.0 + 5.0 * smoothstep(6.0, 2.8, Vector2(q.x - 20, q.z + 16).length() + n * 2))
			var lv := P.distance_to(VULKAN) + n * 2.5; var lm := P.distance_to(MOOR) + n * 6; var lh := P.distance_to(HIMMEL)
			if lv < 19: ort = 1; h = 2.0 + 4.6 * smoothstep(16.5, 11.5, lv) + 9.5 * pow(smoothstep(11.5, 2.4, lv), 1.35) - 6.0 * smoothstep(3.3, 1.7, lv) + n * .8 * smoothstep(3, 6, lv)
			elif lm < 20: ort = 2; h = 2.0 + 4.4 * smoothstep(17.5, 12.5, lm) + n * 1.6 - g(q.x, q.z, 28, 32, 2.6, 3.2) - g(q.x, q.z, 37, 24, 2.2, 2.6)
			elif lh < 14: ort = 3; h = 2.0 + 4.6 * smoothstep(7.5, 4.0, lh + n * 2)
			if h < 2.3 and ort != 3: continue      # Tiefsee: kein Meeresboden, den ohnehin niemand sieht
			if ort == 3 and lh > 9.5: continue
			for y in Welt.NY:
				var p := Vector3(q.x, y * Welt.V, q.z); var i := x + z * Welt.N + y * Welt.NN; var d := (p.y - h) * .78; var t := h - p.y; var m := Welt.SAND
				if ort == 0 or ort == 3: m = Welt.SAND if h < 6.0 or p.y < 4.6 else Welt.GRAS if t < .75 else Welt.LEHM if t < 2.8 else Welt.STEIN
				elif ort == 1: m = Welt.ASCHE if t < 1.0 else Welt.BASALT
				else: m = Welt.SAND if h < 5.7 or p.y < 4.6 else Welt.MOOR if t < .75 else Welt.LEHM if t < 2.8 else Welt.STEIN
				if ort == 0 and absf(q.x) < 24 and absf(q.z) < 24:
					if h > 9.6 and t < 3: m = Welt.STEIN if h > 10.6 + r.get_noise_2d(p.x * 4, p.z * 4) else m
					# Pilzfelsen, Felsbogen, Höhle
					var f := smin(kap(p, Vector3(-15, 2, 11), Vector3(-15.4, 11, 11.4), 1.7), elli(p, Vector3(-15.5, 11.6, 11.4), Vector3(3.6, 1.3, 3.3)), 1.4)
					for j in 8: var a := PI * j / 8; var b := PI * (j + 1) / 8; f = minf(f, kap(p, Vector3(11.5 + cos(a) * 3.2, 4.6 + sin(a) * 4.4, 9.5 + cos(a)), Vector3(11.5 + cos(b) * 3.2, 4.6 + sin(b) * 4.4, 9.5 + cos(b)), .85))
					if f < d and f < 1: m = Welt.STEIN if p.y > 5.4 else m
					d = smin(d, f, 1.2)
					var hoe := minf(kap(p, Vector3(.5, 7.6, -2.5), Vector3(-5, 7.0, -6.5), 1.35), elli(p, Vector3(-7, 7.4, -8), Vector3(3.2, 2.0, 3.0))); d = -smin(-d, hoe, .8)
					# Reste der pleitegegangenen Baufirma: kaputte Kuppel, Platte
					var ru := absf(p.distance_to(Vector3(9, 6.6, -5)) - 3.4) - .3; ru = maxf(ru, 5.6 - p.y); ru = maxf(ru, -(p.distance_to(Vector3(7.2, 9.2, -2.8)) - 2.6)); ru = maxf(ru, -(p.distance_to(Vector3(11.6, 7, -7.4)) - 1.3))
					ru = minf(ru, maxf(Vector2(p.x - 1.5, p.z - 9.5).length() - 4.0, absf(p.y - 6.0) - .55))
					if ru < d: m = Welt.BETON
					d = smin(d, ru, .25)
				elif ort == 1:
					# Leck in der Flanke, Felsnadeln
					var R := Vector3(.74, 0, .67); var L := Vector3(VULKAN.x, 9.6, VULKAN.y) + R * 6.2; d = -smin(-d, kap(p, L + R * 1.5, L - R * 3.5, .85), .5)
					for e: Array in [[-42.0, -17.0, 9.5, 1.1], [-22.0, -36.5, 8.6, .9], [-44.5, -32.0, 11.0, 1.3]]: var f := kap(p, Vector3(e[0], 2, e[1]), Vector3(e[0] + .8, e[2], e[1] + .5), e[3] * (1.35 - p.y / 18.0)); if f < d: m = Welt.BASALT
					for e: Array in [[-42.0, -17.0, 9.5, 1.1], [-22.0, -36.5, 8.6, .9], [-44.5, -32.0, 11.0, 1.3]]: d = smin(d, kap(p, Vector3(e[0], 2, e[1]), Vector3(e[0] + .8, e[2], e[1] + .5), e[3] * (1.35 - p.y / 18.0)), .8)
				elif ort == 2:
					# Riesenpilze zum Draufklettern
					for e: Array in [[24.0, 25.5, 10.0, 3.6], [34.5, 34.0, 12.5, 4.4], [40.5, 30.5, 8.6, 2.9], [30.0, 19.0, 8.2, 2.6]]:
						var st := kap(p, Vector3(e[0], 3, e[1]), Vector3(e[0] + .6, e[2] - .6, e[1]), .55 + e[3] * .1); var c := Vector3(e[0] + .6, e[2] - .7, e[1]); var hu := maxf(elli(p, c, Vector3(e[3], e[3] * .52, e[3])), c.y - p.y + sin(atan2(p.x - c.x, p.z - c.z) * 9.0) * .07)
						if st < d: m = Welt.PILZHELL
						d = smin(d, st, .6)
						if hu < d: m = Welt.PILZROT if fposmod(p.x * .55 + sin(p.z * 1.3), 1.0) > .16 or p.y < c.y + .3 else Welt.PILZHELL
						d = minf(d, hu)
				elif ort == 3:
					# Wolkeninsel hoch über einem kleinen Felsen
					var s := smin(elli(p, Vector3(HIMMEL.x, 18.4, HIMMEL.y), Vector3(8.2, 1.8, 8.2)), elli(p, Vector3(HIMMEL.x + .5, 16.6, HIMMEL.y), Vector3(4.6, 3.6, 4.4)), 2.0); s = maxf(s, (p.y - 19.2 - n * .8) * .9)
					if s < d: m = Welt.ZUCKER if p.y > 18.3 else Welt.STEIN if p.y < 16.4 else Welt.LEHM
					d = minf(d, s)
				if y < 4: d = minf(d, -.5); m = Welt.STEIN
				w.S[i] = clampi(int(128 + d / Welt.V * Welt.K), 1, 255); w.M[i] = m
	w.alles(); w.backen = true; var t0 := Time.get_ticks_msec()
	w.rechne(1000000000); print("Netz: %d ms" % (Time.get_ticks_msec() - t0)); w.sichern("/tmp/insel_roh.bin"); print("Jetzt: python3 tools/packen.py")
	var ec := 0
	for b: Variant in w._block: if b != null: ec += b[0].size()
	print("Ecken %d, Fernmodelle %d, Beispiel %s" % [ec, w.fern.size(), w.fern.values()[40].keys().map(func(k: float) -> Array: return [snappedf(k, .01), w.fern.values()[40][k].size() / 3])]); quit()
