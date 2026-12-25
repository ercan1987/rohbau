class_name Welt
extends Node3D
## Formbarer Boden: ein Abstandsfeld (S) mit Material (M). Oberfläche als weiches Netz, ohne Würfel.
## S: 128 = Oberfläche, kleiner = fest, größer = Luft, 40 Schritte je Zelle
const N := 256
const B := N / 8                  # Teilnetze je Seite
const NY := 64
const NN := N * N
const V := .4
const O := Vector3(-51.2, 0, -51.2)
const K := 40.0
const WASSER := 5.0
const GRENZE := 50.4
enum {LUFT, SAND, LEHM, STEIN, GRAS, BETON, GLAS, GUMMI, LEUCHT, KERAMIK, SEIFE, MOOS, HONIG, TURBO, WOLKE, REGEN, ASCHE, BASALT, MOOR, ZUCKER, PILZROT, PILZHELL}
const NAME := ["", "Sand", "Lehm", "Stein", "Gras", "Beton", "Glas", "Gummi", "Leuchtbeton", "Keramik", "Seife", "Moos", "Kletterhonig", "Turbolack", "Wolkenwatte", "Regenbogen", "Asche", "Basalt", "Moor", "Zuckergras", "Pilz", "Pilz"]
const FARBE := ["000000", "f3d69c", "c9794f", "9d93a8", "7dbb63", "dcd8cf", "a8e6ea", "f0688f", "ffe27a", "2fa9a0", "c9b8f5", "4f9c57", "f7a823", "e8452f", "f6f3ff", "ff9ad0", "8f7f92", "5d4a68", "4fae98", "f7b6cf", "ef6a5a", "f6e6cf"]
## Was beim Aufsaugen im Tank landet
const ROHVON := {GRAS: LEHM, ASCHE: SAND, BASALT: STEIN, MOOR: LEHM, ZUCKER: SAND, PILZROT: LEHM, PILZHELL: SAND}
## Oberfläche für den Shader: 0 Erde, 1 Gras, 2 glatt, 3 gebaut, 4 Regenbogen, 5 Turbolack
const ART := [0.0, 0.0, 0.0, 0.0, 1.0, 3.0, 2.0, 3.0, 3.0, 2.0, 2.0, 3.0, 2.0, 5.0, 3.0, 4.0, 0.0, 0.0, 1.0, 1.0, 2.0, 3.0]
const GLUEHT := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.25, 0.0, 0.45, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var S := PackedByteArray()
var M := PackedByteArray()
var _block: Array = []            # Teilnetze 8x8x8, damit Änderungen billig bleiben
var _netz: Array[MeshInstance3D] = []
var fern := {}                     # Brocken -> {Kantenlänge: Indizes}, gröbere Netze für die Ferne (nur unveränderte Brocken)
var _schmutz := {}
var _brocken := {}
var _seit := 0.0
var fest := ShaderMaterial.new()
var glas := ShaderMaterial.new()
var backen := false
var ms := 0.0                     # Messwert: Zeit je Teilnetz
static var PAL := PackedVector3Array()

func _init() -> void:
	if PAL.is_empty():
		for h: String in FARBE: var c := Color(h); PAL.append(Vector3(c.r, c.g, c.b))
	fest.shader = load("res://shaders/boden.gdshader"); glas.shader = load("res://shaders/glas.gdshader")
	_block.resize(B * B * 8); _netz.resize(B * B / 4)      # Brocken sind Säulen aus 2 x 2 x 8 Teilnetzen

## Datei: Länge des ersten Teils, dann S und M, dann die vorberechneten Netze (beides zstd, gepackt von tools/packen.py)
static func _teil(pfad: String, netze: bool) -> PackedByteArray:
	var f := FileAccess.open(pfad, FileAccess.READ); if not f: return PackedByteArray()
	var n := f.get_32(); var gross := f.get_32(); if not netze: return f.get_buffer(n).decompress(NN * NY * 2, FileAccess.COMPRESSION_ZSTD)
	f.seek(8 + n); return f.get_buffer(f.get_length() - 8 - n).decompress(gross, FileAccess.COMPRESSION_ZSTD) if gross else PackedByteArray()
func laden(pfad: String) -> bool:
	var b := _teil(pfad, false); if b.size() != NN * NY * 2: return false
	S = b.slice(0, NN * NY); M = b.slice(NN * NY); var r := _teil(pfad, true); if pfad.ends_with("insel.bin"): _ur = [S.duplicate(), M.duplicate()]
	if r.is_empty(): alles(); return true
	var d: Array = bytes_to_var(r); fern = d[1]; _block = d[0]; var tf := Transform3D(Basis.from_scale(Vector3.ONE * V), O)
	for t: Variant in _block: if t != null: t[0] = tf * (t[0] as PackedVector3Array)      # gespeichert in Zellen, das packt sich besser
	for i in _netz.size(): if not _netz[i]: _setze(i)
	return true
## Die unveränderte Startinsel, zum Vergleichen
static func start() -> Array:
	if _ur.is_empty(): var b := _teil("res://assets/welt/insel.bin", false); _ur = [b.slice(0, NN * NY), b.slice(NN * NY)]
	return _ur
## Abstände im Kasten wieder stimmig machen: benachbarte Zellen unterscheiden sich höchstens um eine Zellenbreite
func glaette(a: Vector3i, b: Vector3i) -> void:
	var x0 := maxi(1, a.x); var x1 := mini(N - 2, b.x); var y0 := maxi(1, a.y); var y1 := mini(NY - 2, b.y); var z0 := maxi(1, a.z); var z1 := mini(N - 2, b.z); var K1 := int(K)
	for r in 2:
		var g := 1 if r == 0 else -1
		for y: int in range(y0, y1 + 1) if r == 0 else range(y1, y0 - 1, -1):
			for z: int in range(z0, z1 + 1) if r == 0 else range(z1, z0 - 1, -1):
				var i := (x0 if r == 0 else x1) + z * N + y * NN
				for x in x1 - x0 + 1:
					var s := S[i]; var p := S[i - g]; var q := S[i - g * N]; var t := S[i - g * NN]
					if s > 127: S[i] = maxi(128, mini(s, mini(p, mini(q, t)) + K1))
					else: S[i] = mini(127, maxi(s, maxi(p, maxi(q, t)) - K1))
					i += g
## Gebautes aus einer Kugel kopieren (nur gemischte Materialien). null, wenn dort nichts steht
func kopiere(mitte: Vector3, radius: float, anker: Variant = null, mind := 30) -> Variant:
	var c := (mitte - O) / V; var r := radius / V; var a := Vector3i(maxi(1, int(c.x - r)), maxi(1, int(c.y - r)), maxi(1, int(c.z - r))); var b := Vector3i(mini(N - 2, ceili(c.x + r)), mini(NY - 2, ceili(c.y + r)), mini(N - 2, ceili(c.z + r)))
	var uS: PackedByteArray = start()[0]; var uM: PackedByteArray = _ur[1]      # der alte Beton der Insel zählt nicht als gebaut
	var P := []; var lo := Vector3i(999, 999, 999); var hi := Vector3i.ZERO; var fest := 0; var zahl := {}
	for y in range(a.y, b.y + 1):
		for z in range(a.z, b.z + 1):
			for x in range(a.x, b.x + 1):
				var i := x + z * N + y * NN; var s: int = S[i]; if s > 250 or (s < 128 and (M[i] < BETON or M[i] > REGEN)): continue
				var d := Vector3(x, y, z).distance_to(c) - r
				if d > 1.0: continue
				var m: int = M[i]; var ist := s < 128 and m >= BETON and m <= REGEN and not (uS[i] < 128 and uM[i] == m); if s > 127: ist = _gebaut(i - 1) or _gebaut(i + 1) or _gebaut(i - N) or _gebaut(i + N) or _gebaut(i - NN) or _gebaut(i + NN)
				if not ist: continue
				s = maxi(s, clampi(int(128 + d * K), 0, 255)); P.append([x, y, z, s, m]); if s < 128: fest += 1; zahl[m] = zahl.get(m, 0) + 1; lo = Vector3i(mini(lo.x, x), mini(lo.y, y), mini(lo.z, z)); hi = Vector3i(maxi(hi.x, x), maxi(hi.y, y), maxi(hi.z, z))
	if fest < mind: return null
	var mx := (lo.x + hi.x) / 2; var mz := (lo.z + hi.z) / 2; if anker != null: mx = roundi((anker.x - O.x) / V); mz = roundi((anker.z - O.z) / V)      # Bewohner im Haus: um ihn herum
	var ha: int = maxi(maxi(hi.x - mx, mx - lo.x), maxi(hi.z - mz, mz - lo.z)) + 2; var g := ha * 2 + 1; var h := hi.y - lo.y + 3; var s2 := PackedByteArray(); s2.resize(g * g * h); s2.fill(255); var m2 := PackedByteArray(); m2.resize(s2.size())
	for e: Array in P: var x: int = e[0] - mx + ha; var y: int = e[1] - lo.y + 1; var z: int = e[2] - mz + ha; if x >= 0 and z >= 0 and x < g and z < g and y >= 0 and y < h: s2[x + z * g + y * g * g] = e[3]; m2[x + z * g + y * g * g] = e[4]
	var haupt: int = zahl.keys().reduce(func(o: int, k: int) -> int: return k if zahl[k] > zahl[o] else o, zahl.keys()[0]); return {"g": g, "h": h, "s": s2, "m": m2, "n": zahl, "haupt": haupt, "ort": Vector3i(mx, lo.y, mz)}
## Kopiertes aus der Welt herausnehmen (es fährt jetzt), der Boden darunter bleibt
func entferne(v: Dictionary) -> void:
	var g: int = v.g; var h: int = v.h; var ha := g / 2; var c: Vector3i = v.ort; var a := Vector3i(maxi(2, c.x - ha - 1), maxi(2, c.y - 2), maxi(2, c.z - ha - 1)); var b := Vector3i(mini(N - 3, c.x + ha + 1), mini(NY - 4, c.y + h + 1), mini(N - 3, c.z + ha + 1))
	for y in h:
		for z in g:
			for x in g:
				if v.s[x + z * g + y * g * g] > 127: continue
				var q := Vector3i(x - ha + c.x, y - 1 + c.y, z - ha + c.z); if q.x > 1 and q.z > 1 and q.y > 1 and q.x < N - 2 and q.z < N - 2 and q.y < NY - 2: S[q.x + q.z * N + q.y * NN] = 255
	for y in range(a.y, b.y + 1):
		for z in range(a.z, b.z + 1):
			for x in range(a.x, b.x + 1):
				var i := x + z * N + y * NN; if S[i] < 128: continue
				if S[i - 1] > 127 and S[i + 1] > 127 and S[i - N] > 127 and S[i + N] > 127 and S[i - NN] > 127 and S[i + NN] > 127: S[i] = 255
	_merke(a.x - 1, a.y - 1, a.z - 1, b.x + 1, b.y + 1, b.z + 1); glaette(a - Vector3i.ONE, b + Vector3i.ONE); _melde(a - Vector3i.ONE, b + Vector3i.ONE)
static var _lose: Array = []
static var _probe: Welt = null
static var _ur: Array = []
## Farbiges Netz für ein Fahrzeug, Ursprung in der Mitte unten
func netz_lose(v: Dictionary) -> ArrayMesh:
	if _lose.is_empty(): for m: ShaderMaterial in [fest, glas]: var q := m.duplicate() as ShaderMaterial; q.set_shader_parameter("lose", true); _lose.append(q)
	return vorschau(v, _lose)
## Netz einer Vorlage für die Vorschau, Ursprung in der Mitte unten
static func vorschau(v: Dictionary, farbig: Array = []) -> ArrayMesh:
	if not _probe: _probe = Welt.new(); _probe.S.resize(NN * NY); _probe.S.fill(255); _probe.M.resize(NN * NY)
	var u := _probe; var g: int = v.g; var h: int = v.h; var co := PackedColorArray(); var uv := PackedVector2Array(); var gx := PackedInt32Array()
	for y in mini(h, NY - 12):
		for z in g:
			for x in g:
				var j := x + z * g + y * g * g; var i := x + 8 + (z + 8) * N + (y + 8) * NN; u.S[i] = v.s[j]; u.M[i] = v.m[j]
	var o := Vector3(8 + g / 2, 9, 8 + g / 2) * V + O; var ve := PackedVector3Array(); var no := PackedVector3Array(); var ix := PackedInt32Array()
	for by in (mini(h, NY - 12) + 8) / 8 + 1:
		for bz in (g + 8) / 8 + 1:
			for bx in (g + 8) / 8 + 1:
				var t: Variant = u._teilnetz(bx, by, bz); if t == null: continue
				var k := ve.size()
				for p: Vector3 in t[0]: ve.append(p - o)
				no.append_array(t[1]); co.append_array(t[2]); uv.append_array(t[3])
				for q: int in t[4]: ix.append(q + k)
				for q: int in t[5]: gx.append(q + k)
	for y in mini(h, NY - 12):
		for z in g:
			for x in g: u.S[x + 8 + (z + 8) * N + (y + 8) * NN] = 255
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = ve; a[Mesh.ARRAY_NORMAL] = no; var m := ArrayMesh.new()
	if farbig.is_empty(): ix.append_array(gx); gx.clear()
	else: a[Mesh.ARRAY_COLOR] = co; a[Mesh.ARRAY_TEX_UV] = uv
	for e: Array in [[ix, 0], [gx, 1]]:
		if e[0].size(): a[Mesh.ARRAY_INDEX] = e[0]; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); if farbig: m.surface_set_material(m.get_surface_count() - 1, farbig[e[1]])
	return m
func _gebaut(i: int) -> bool: return S[i] < 128 and M[i] >= BETON and M[i] <= REGEN
## Vorlage aufstellen, um Viertel gedreht. tausch: Material -> Material
func stemple(v: Dictionary, p: Vector3, viertel: int, tausch: Dictionary, probe := false) -> int:
	var g: int = v.g; var h: int = v.h; var ha := g / 2; var c := Vector3i(((p - O) / V).round()); var y0 := c.y - 1; var s2: PackedByteArray = v.s; var m2: PackedByteArray = v.m; var neu := 0; var a := Vector3i(maxi(1, c.x - ha), maxi(1, y0), maxi(1, c.z - ha)); var b := Vector3i(mini(N - 2, c.x + ha), mini(NY - 3, y0 + h - 1), mini(N - 2, c.z + ha))
	if b.x < a.x or b.y < a.y or b.z < a.z: return 0
	if not probe: _merke(maxi(1, a.x - 3), maxi(1, a.y - 12), maxi(1, a.z - 3), mini(N - 2, b.x + 3), mini(NY - 3, b.y + 3), mini(N - 2, b.z + 3))
	for y in range(a.y, b.y + 1):
		for z in range(a.z, b.z + 1):
			for x in range(a.x, b.x + 1):
				var u := x - c.x; var w := z - c.z
				match viertel & 3:
					1: var t := u; u = -w; w = t
					2: u = -u; w = -w
					3: var t := u; u = w; w = -t
				var j := u + ha + (w + ha) * g + (y - y0) * g * g; var s := s2[j]; if s > 254: continue
				var i := x + z * N + y * NN; if s >= S[i]: continue
				if s < 128:
					if S[i] > 127: neu += 1
					if not probe: M[i] = tausch.get(m2[j], m2[j])
				if not probe: S[i] = s
	# Fundament: Wände am Hang nach unten verlängern, bis Boden kommt
	if not probe:
		for z in range(a.z, b.z + 1):
			for x in range(a.x, b.x + 1):
				var u := x - c.x; var w := z - c.z
				match viertel & 3:
					1: var t := u; u = -w; w = t
					2: u = -u; w = -w
					3: var t := u; u = w; w = -t
				var j := u + ha + (w + ha) * g; var tief_y := 1; while tief_y < 6 and tief_y < h and s2[j + tief_y * g * g] > 254: tief_y += 1
				if tief_y >= mini(6, h): continue
				var s := 255; var mm := 0
				for q in range(tief_y, mini(tief_y + 3, h)): if s2[j + q * g * g] < s: s = s2[j + q * g * g]; mm = m2[j + q * g * g]
				for y in range(y0 + tief_y, maxi(2, a.y - 9), -1):
					var i := x + z * N + y * NN; if S[i] < 128 and M[i] < BETON or S[i] < 60: break
					if s < S[i]:
						if s < 128 and S[i] > 127: neu += 1; M[i] = tausch.get(mm, mm)
						S[i] = s
	if not probe: a.y = maxi(1, a.y - 9); glaette(a - Vector3i.ONE * 3, b + Vector3i.ONE * 3); _melde(Vector3i(maxi(1, a.x - 3), maxi(1, a.y - 3), maxi(1, a.z - 3)), Vector3i(mini(N - 2, b.x + 3), mini(NY - 3, b.y + 3), mini(N - 2, b.z + 3)))
	return neu
## Für tools/packen.py: roh, Ecken auf 1/256 Zelle, Farben und Richtungen gerundet
func sichern(pfad: String) -> void:
	var L := []; L.resize(_block.size()); var q := Vector3.ONE / 256; var um := Transform3D(Basis.from_scale(Vector3.ONE * V), O).affine_inverse()
	for i in L.size():
		if _block[i] == null: continue
		var t: Array = _block[i].duplicate(); var v: PackedVector3Array = um * (t[0] as PackedVector3Array); var n: PackedVector3Array = t[1].duplicate(); var c: PackedColorArray = t[2].duplicate(); var u: PackedVector2Array = t[3].duplicate()
		for k in v.size(): v[k] = v[k].snapped(q); n[k] = n[k].snapped(Vector3.ONE / 32); c[k] = Color(snappedf(c[k].r, 1 / 128.0), snappedf(c[k].g, 1 / 128.0), snappedf(c[k].b, 1 / 128.0), snappedf(c[k].a, 1 / 64.0)); u[k] = u[k].snapped(Vector2.ONE / 32)
		L[i] = [v, n, c, u, t[4], t[5]]
	var f := FileAccess.open(pfad, FileAccess.WRITE); f.store_buffer(S); f.store_buffer(M); f.store_buffer(var_to_bytes([L, fern]))
## Nur die veränderten Teile speichern, und davon nur neu lesen, was sich seit dem letzten Mal geändert hat
var _geaendert := {}               # Teilnetz -> Bytes (S und M)
var _offen := {}
func _lies(b: int) -> PackedByteArray:
	var x := b % B * 8; var z := (b / B) % B * 8; var y := b / (B * B) * 8; var o := PackedByteArray()
	for j in 8: for k in 8: var i := x + (z + k) * N + (y + j) * NN; o.append_array(S.slice(i, i + 8))
	for j in 8: for k in 8: var i := x + (z + k) * N + (y + j) * NN; o.append_array(M.slice(i, i + 8))
	return o
func _schreib(b: int, o: PackedByteArray) -> void:
	var x := b % B * 8; var z := (b / B) % B * 8; var y := b / (B * B) * 8; var q := 0
	for j in 8:
		for k in 8:
			var i := x + (z + k) * N + (y + j) * NN
			for l in 8: S[i + l] = o[q]; M[i + l] = o[q + 512]; q += 1
	_melde(Vector3i(x, y, z), Vector3i(x + 7, y + 7, z + 7))
func stand_sichern(pfad: String) -> void:
	for b: int in _offen: _geaendert[b] = _lies(b)
	_offen.clear(); var f := FileAccess.open_compressed(pfad, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); if not f: return
	f.store_32(_geaendert.size())
	for b: int in _geaendert: f.store_16(b); f.store_buffer(_geaendert[b])
func stand_laden(pfad: String) -> bool:
	var f := FileAccess.open_compressed(pfad, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); if not f: return false
	for i in f.get_32(): var b := f.get_16(); var o := f.get_buffer(1024); if o.size() == 1024: _geaendert[b] = o; _schreib(b, o)
	return true

## Rückgängig: vor jeder Aktion ein neues Blatt, darauf die alten Teile
var rueck: Array = []
func rueck_neu(lager: Dictionary) -> void:
	if rueck.size() and rueck[-1].t.is_empty(): rueck.pop_back()
	rueck.append({"t": {}, "lager": lager.duplicate()}); if rueck.size() > 12: rueck.pop_front()
func rueck_nimm() -> Dictionary:
	while rueck.size() and rueck[-1].t.is_empty(): rueck.pop_back()
	if rueck.is_empty(): return {}
	var r: Dictionary = rueck.pop_back()
	for b: int in r.t: _schreib(b, r.t[b]); _offen[b] = true
	return r
func _merke(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	for y in range(y0 >> 3, (y1 >> 3) + 1):
		for z in range(z0 >> 3, (z1 >> 3) + 1):
			for x in range(x0 >> 3, (x1 >> 3) + 1):
				var b := x + z * B + y * B * B; _offen[b] = true
				if rueck.size() and not rueck[-1].t.has(b): rueck[-1].t[b] = _lies(b)
func alles() -> void: for i in _block.size(): _schmutz[i] = true

# ---------- Abfragen (Meter) ----------
func abstand(p: Vector3) -> float:
	var q := (p - O) / V; if q.y >= NY - 1.01: return 1.2
	q = q.clamp(Vector3.ZERO, Vector3(N - 1.01, NY - 1.01, N - 1.01)); var x := int(q.x); var y := int(q.y); var z := int(q.z); var u := q.x - x; var v := q.y - y; var w := q.z - z; var i := x + z * N + y * NN
	var a := lerpf(lerpf(S[i], S[i + 1], u), lerpf(S[i + N], S[i + N + 1], u), w); i += NN
	var b := lerpf(lerpf(S[i], S[i + 1], u), lerpf(S[i + N], S[i + N + 1], u), w)
	return (lerpf(a, b, v) - 128) / K * V
func normale(p: Vector3) -> Vector3:
	var e := .3; var g := Vector3(abstand(p + Vector3(e, 0, 0)) - abstand(p - Vector3(e, 0, 0)), abstand(p + Vector3(0, e, 0)) - abstand(p - Vector3(0, e, 0)), abstand(p + Vector3(0, 0, e)) - abstand(p - Vector3(0, 0, e)))
	return g.normalized() if g.length_squared() > 1e-8 else Vector3.UP
func stoff(p: Vector3) -> int:
	var q := ((p - O) / V).round().clamp(Vector3.ZERO, Vector3(N - 1, NY - 1, N - 1)); var i := int(q.x) + int(q.z) * N + int(q.y) * NN
	if S[i] < 128: return M[i]
	var b := 0; var bs := 999
	for o: int in [-1, 1, -N, N, -NN, NN]:
		var j := i + o
		if j >= 0 and j < S.size() and S[j] < 128 and S[j] < bs: bs = S[j]; b = M[j]
	return b
## Strahl: gibt Treffer oder null
func strahl(a: Vector3, r: Vector3, weit := 12.0) -> Variant:
	var t := 0.0
	while t < weit:
		var p := a + r * t; var d := abstand(p)
		if d < .02: return p
		t += maxf(.07, d * .75)
	return null
func boden(x: float, z: float, von := 25.0) -> float:
	var h: Variant = strahl(Vector3(x, von, z), Vector3.DOWN, von); return h.y if h != null else 0.0

# ---------- Formen ----------
## Abstand einer Form in Zellen. f: Art, a, b (Zellen), r, h
static func form(f: String, p: Vector3, a: Vector3, b: Vector3, r: float, h: float) -> float:
	match f:
		"strang": var e := b - a; var t := clampf((p - a).dot(e) / maxf(.001, e.length_squared()), 0, 1); return p.distance_to(a + e * t) - r
		"kuppel":
			var q := p - a; var d := absf(q.length() - h) - r; return maxf(d, -q.y - 2.6)
		"wand":
			var e := Vector2(b.x - a.x, b.z - a.z); var q := Vector2(p.x - a.x, p.z - a.z); var t := clampf(q.dot(e) / maxf(.001, e.length_squared()), 0, 1); var y := p.y - lerpf(a.y, b.y, t)
			var u := q.distance_to(e * t) - r * .5; var w := maxf(-y - 2.0, y - h + r * .5); return Vector2(maxf(u, 0), maxf(w, 0)).length() + minf(maxf(u, w), 0) - r * .5
		"bruecke":
			var e := Vector2(b.x - a.x, b.z - a.z); var q := Vector2(p.x - a.x, p.z - a.z); var l := maxf(.01, e.length()); var t := clampf(q.dot(e) / (l * l), 0, 1); var y := p.y - (lerpf(a.y, b.y, t) + l * .13 * 4 * t * (1 - t) - r * .6)
			var u := q.distance_to(e * t) - h; var w := absf(y) - r * .4; return Vector2(maxf(u, 0), maxf(w, 0)).length() + minf(maxf(u, w), 0) - r * .6
		"turm":
			# Hohler Turm mit Wendelrampe, Türöffnung und Aussichtsplatte. b zeigt zur Tür
			var q := Vector2(p.x - a.x, p.z - a.z); var y := p.y - a.y; var l := q.length(); var wand := maxf(absf(l - 5.8) - r, maxf(-y - 2.6, y - h - 2.4)); var tuer := Vector2(b.x - a.x, b.z - a.z).normalized() * 5.8
			wand = maxf(wand, 2.9 - Vector3(q.x - tuer.x, y - 2.3, q.y - tuer.y).length()); var d := maxf(l - .75, maxf(-y - 2.6, y - h))
			if l < 6.2:
				var g := fposmod(atan2(q.y, q.x) - atan2(tuer.y, tuer.x) - .75, TAU) / TAU * STEIG; var e := fposmod(y - g + STEIG * .5, STEIG) - STEIG * .5
				if y - e < h + .2 and y - e > -1.0: d = minf(d, maxf(absf(e) - .85, l - 5.8))
				if fposmod(g - fposmod(h, STEIG), STEIG) < STEIG * .42: d = minf(d, maxf(absf(y - h) - .85, l - 5.8))
				d = minf(d, maxf(absf(y + .6) - 1.0, l - 5.8))
			return minf(wand, d)
		"roehre":
			var e := b - a; var l := maxf(.01, e.length()); var t := (p - a).dot(e) / l; return maxf(absf(p.distance_to(a + e / l * t) - 3.95) - r, maxf(-t, t - l))
	return 99.0
const STEIG := 8.6                 # Zellen je Umdrehung der Wendelrampe
static func rahmen(f: String, a: Vector3, b: Vector3, r: float, h: float) -> AABB:
	var g := r + 3.2
	match f:
		"kuppel": return AABB(a - Vector3(h + g, 6, h + g), Vector3((h + g) * 2, h + g + 6, (h + g) * 2))
		"wand": var k := AABB(a, Vector3.ZERO).expand(b); return AABB(k.position - Vector3(g, 5, g), k.size + Vector3(g * 2, h + g + 5, g * 2))
		"bruecke": var k := AABB(a, Vector3.ZERO).expand(b); var l := Vector2(b.x - a.x, b.z - a.z).length() * .13; return AABB(k.position - Vector3(h + g, g + 1, h + g), k.size + Vector3((h + g) * 2, l + g * 2 + 1, (h + g) * 2))
		"turm": return AABB(a - Vector3(6 + g, 6, 6 + g), Vector3((6 + g) * 2, h + 12, (6 + g) * 2))
		"roehre": return AABB(a, Vector3.ZERO).expand(b).grow(4 + g)
	return AABB(a, Vector3.ZERO).expand(b).grow(g)

## Trägt eine Schicht der Form auf (y in Zellen). Rückgabe: neu gefüllte Zellen
func auftrag(f: String, a: Vector3, b: Vector3, r: float, h: float, m: int, y0: int, y1: int) -> int:
	var k := rahmen(f, a, b, r, h); var x0 := maxi(1, floori(k.position.x)); var x1 := mini(N - 2, ceili(k.end.x)); var z0 := maxi(1, floori(k.position.z)); var z1 := mini(N - 2, ceili(k.end.z)); y0 = maxi(1, y0); y1 = mini(NY - 3, y1); var neu := 0; var hohl := f == "roehre"; var e := b - a; var el := maxf(.01, e.length()); e /= el
	if y1 < y0 or x1 < x0 or z1 < z0: return 0
	_merke(x0, y0, z0, x1, y1, z1); var lx := 999; var ly := 999; var lz := 999; var hx := -1; var hy := -1; var hz := -1
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			var i := x0 + z * N + y * NN
			for x in range(x0, x1 + 1):
				var d := form(f, Vector3(x, y, z), a, b, r, h)
				if d < 3.0:
					var n := maxi(1, int(128 + d * K)); var v := S[i]; var w := mini(n, v)
					if M[i] != m or v > 127: var q := maxi(0, 44 - absi(n - v)); if M[i] != m: w = maxi(1, w - q * q / 176)
					if w < v:
						if v > 127 and w < 128: neu += 1; M[i] = m
						elif n < v and n < 150: M[i] = m
						S[i] = w
						if w < 170: lx = mini(lx, x); hx = maxi(hx, x); ly = mini(ly, y); hy = maxi(hy, y); lz = mini(lz, z); hz = maxi(hz, z)
				if hohl:      # Röhren bohren sich durch Berge
					var t := (Vector3(x, y, z) - a).dot(e); var c := 3.95 - r - Vector3(x, y, z).distance_to(a + e * t); c = minf(c, minf(t + 1.0, el + 1.0 - t))
					if c > -3.0: S[i] = maxi(S[i], clampi(int(128 + c * K), 0, 255))
				i += 1
	if hohl: _melde(Vector3i(x0, y0, z0), Vector3i(x1, y1, z1))
	elif hx >= 0: _melde(Vector3i(lx, ly, lz), Vector3i(hx, hy, hz))
	return neu

## Saugt eine Kugel heraus. Rückgabe: Menge je Material
func saug(p: Vector3, r: float) -> Dictionary:
	var c := (p - O) / V; r /= V; var o := {}; var g := int(r) + 3; var x0 := maxi(1, int(c.x) - g); var x1 := mini(N - 2, int(c.x) + g); var y0 := maxi(5, int(c.y) - g); var y1 := mini(NY - 3, int(c.y) + g); var z0 := maxi(1, int(c.z) - g); var z1 := mini(N - 2, int(c.z) + g)
	if y1 < y0 or x1 < x0 or z1 < z0: return o
	_merke(x0, y0, z0, x1, y1, z1); var lx := 999; var ly := 999; var lz := 999; var hx := -1; var hy := -1; var hz := -1
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			var i := x0 + z * N + y * NN; var e := (z - c.z) * (z - c.z) + (y - c.y) * (y - c.y)
			for x in range(x0, x1 + 1):
				var d := sqrt(e + (x - c.x) * (x - c.x)) - r
				if d < 3.0:
					var n := clampi(int(128 - d * K), 0, 255); var v := S[i]
					if n > v:
						if v < 128 and n > 127: o[M[i]] = o.get(M[i], 0) + 1
						S[i] = n
						if v < 170: lx = mini(lx, x); hx = maxi(hx, x); ly = mini(ly, y); hy = maxi(hy, y); lz = mini(lz, z); hz = maxi(hz, z)
				i += 1
	if hx >= 0: _melde(Vector3i(lx, ly, lz), Vector3i(hx, hy, hz))
	return o

var tief := {}                     # Zeilen, deren Wassertiefe neu gelesen werden muss
func _melde(a: Vector3i, b: Vector3i) -> void:
	for y in range(maxi(0, a.y - 1) >> 3, mini(NY - 1, b.y + 1) / 8 + 1): for z in range(maxi(0, a.z - 1) >> 3, mini(N - 1, b.z + 1) / 8 + 1): for x in range(maxi(0, a.x - 1) >> 3, mini(N - 1, b.x + 1) / 8 + 1): _schmutz[x + z * B + y * B * B] = true
	for z in range(maxi(0, a.z), mini(N - 1, b.z) + 1): tief[z] = true

## Rechnet geänderte Teilnetze nach, höchstens so lange wie erlaubt
func rechne(us: int) -> void:
	if _schmutz.is_empty() and _brocken.is_empty(): return
	var t := Time.get_ticks_usec(); var n := 0
	for i: int in _schmutz.keys():
		_block[i] = _teilnetz(i % B, i / (B * B), (i / B) % B); _schmutz.erase(i); _brocken[(i % B) / 2 + ((i / B) % B) / 2 * (B / 2)] = true; n += 1
		if Time.get_ticks_usec() - t > us: break
	if n: ms = lerpf(ms, (Time.get_ticks_usec() - t) / 1000.0 / n, .1)
	if _schmutz.is_empty():
		for k: int in _brocken.keys():
			fern.erase(k); _setze(k); _brocken.erase(k)
			if Time.get_ticks_usec() - t > us: break
func fertig() -> bool: return _schmutz.is_empty() and _brocken.is_empty()

func _setze(k: int) -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var gx := PackedInt32Array(); var bx := k % (B / 2) * 2; var bz := k / (B / 2) * 2
	for j in 32:
		var b: Variant = _block[bx + (j & 1) + (bz + (j >> 1 & 1)) * B + (j >> 2) * B * B]
		if b == null: continue
		var o := v.size(); v.append_array(b[0]); n.append_array(b[1]); c.append_array(b[2]); u.append_array(b[3])
		if o == 0: ix.append_array(b[4]); gx.append_array(b[5])
		else:
			if b.size() < 7: b.resize(9); b[6] = -1
			if b[6] != o:
				var p: PackedInt32Array = b[4].duplicate(); var q: PackedInt32Array = b[5].duplicate()
				for i in p.size(): p[i] += o
				for i in q.size(): q[i] += o
				b[6] = o; b[7] = p; b[8] = q
			ix.append_array(b[7]); gx.append_array(b[8])
		if not backen and not fern.has(k):
			var e := v.size(); var voll := (e + 95) / 64 * 64; v.resize(voll); n.resize(voll); c.resize(voll); u.resize(voll); var p := v[o]
			for i in range(e, voll): v[i] = p      # Füllpunkte dürfen den Umriss nicht vergrößern, sonst wird er immer gezeichnet
	if backen and ix.size() > 300:
		var im := ImporterMesh.new(); var q := []; q.resize(Mesh.ARRAY_MAX); q[Mesh.ARRAY_VERTEX] = v; q[Mesh.ARRAY_NORMAL] = n; q[Mesh.ARRAY_INDEX] = ix; im.add_surface(Mesh.PRIMITIVE_TRIANGLES, q); im.generate_lods(180, 180, []); var d := {}
		for l in im.get_surface_lod_count(0): d[im.get_surface_lod_size(0, l)] = im.get_surface_lod_indices(0, l)
		if d.size(): fern[k] = d
	var m := _netz[k]
	if ix.is_empty() and gx.is_empty():
		if m: m.mesh = null
		return
	if not m: m = MeshInstance3D.new(); add_child(m); _netz[k] = m
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; var r := ArrayMesh.new()
	if ix.size(): a[Mesh.ARRAY_INDEX] = ix; r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], fern.get(k, {})); r.surface_set_material(0, fest)
	if gx.size(): a[Mesh.ARRAY_INDEX] = gx; r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); r.surface_set_material(r.get_surface_count() - 1, glas)
	m.mesh = r

const EA := [0, 2, 4, 6, 0, 1, 4, 5, 0, 1, 2, 3]
const EB := [1, 3, 5, 7, 2, 3, 6, 7, 4, 5, 6, 7]
const CX := [0.0, 1.0, 0.0, 1.0, 0.0, 1.0, 0.0, 1.0]
const CZ := [0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0, 1.0]
const CY := [0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 1.0]
const CO := [0, 1, N, N + 1, NN, NN + 1, NN + N, NN + N + 1]
## Weiches Netz (Surface Nets) für 8x8x8 Zellen plus eine Reihe Überlappung, damit keine Nähte entstehen
func _teilnetz(bx: int, by: int, bz: int) -> Variant:
	var x0 := bx * 8 - 1; var y0 := by * 8 - 1; var z0 := bz * 8 - 1; var xa := maxi(0, x0); var xe := mini(N - 1, x0 + 9); var id := PackedInt32Array(); id.resize(729); id.fill(-1)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var zelle := PackedInt32Array(); var maske := PackedInt32Array(); var s := S
	for y in range(maxi(0, y0), mini(NY - 1, y0 + 9)):
		for z in range(maxi(0, z0), mini(N - 1, z0 + 9)):
			var i := xa + z * N + y * NN; var m := (2 if s[i] < 128 else 0) | (8 if s[i + N] < 128 else 0) | (32 if s[i + NN] < 128 else 0) | (128 if s[i + NN + N] < 128 else 0)
			for x in range(xa, xe):
				m = (m >> 1) & 85; i += 1
				if s[i] < 128: m |= 2
				if s[i + N] < 128: m |= 8
				if s[i + NN] < 128: m |= 32
				if s[i + NN + N] < 128: m |= 128
				if m == 0 or m == 255: continue
				var j := i - 1; var q := Vector3.ZERO; var k := 0
				for e in 12:
					var a: int = EA[e]; var b: int = EB[e]
					if ((m >> a) ^ (m >> b)) & 1:
						var sa: int = s[j + CO[a]]; var sb: int = s[j + CO[b]]; var t := (128.0 - sa) / (sb - sa); q += Vector3(lerpf(CX[a], CX[b], t), lerpf(CY[a], CY[b], t), lerpf(CZ[a], CZ[b], t)); k += 1
				q /= k
				var s0: int = s[j]; var s1: int = s[j + 1]; var s2: int = s[j + N]; var s3: int = s[j + N + 1]; var s4: int = s[j + NN]; var s5: int = s[j + NN + 1]; var s6: int = s[j + NN + N]; var s7: int = s[j + NN + N + 1]
				var no := Vector3(s1 + s3 + s5 + s7 - s0 - s2 - s4 - s6, s4 + s5 + s6 + s7 - s0 - s1 - s2 - s3, s2 + s3 + s6 + s7 - s0 - s1 - s4 - s5).normalized()
				var f := Vector3.ZERO; var g := 0; var gl := 0.0; var ar := 0.0
				for e in 8:
					if (m >> e) & 1: var w: int = M[j + CO[e]]; f += PAL[w]; g += 1; gl += GLUEHT[w]; ar += ART[w]
				f /= g
				# Nischen dunkler: Abstand zweieinhalb Zellen vor der Fläche
				var h := q + Vector3(x, y, z); var r := h + no * 2.6 + Vector3(0, .8, 0); var ao := 1.0
				if r.x > 1 and r.z > 1 and r.y > 1 and r.x < N - 2 and r.z < N - 2 and r.y < NY - 2: ao = clampf((s[int(r.x + .5) + int(r.z + .5) * N + int(r.y + .5) * NN] - 128) / 104.0, 0, 1)
				id[x - x0 + (z - z0) * 9 + (y - y0) * 81] = v.size(); v.append(O + h * V); n.append(no); c.append(Color(f.x, f.y, f.z, ao)); u.append(Vector2(gl / g, ar / g))
				if x > x0 and y > y0 and z > z0: zelle.append(x - x0 + (z - z0) * 9 + (y - y0) * 81); maske.append(m); zelle.append(j)
	if v.is_empty(): return null
	var ix := PackedInt32Array(); var gx := PackedInt32Array()
	for w in maske.size():
		var m := maske[w]; var l := zelle[w * 2]; var j := zelle[w * 2 + 1]; var f0 := m & 1
		for a in 3:
			var bit := (m >> 1 & 1) if a == 0 else (m >> 4 & 1) if a == 1 else (m >> 2 & 1)
			if bit == f0: continue
			var d1 := 81 if a == 0 else 9 if a == 1 else 1; var d2 := 9 if a == 0 else 1 if a == 1 else 81
			var p := id[l]; var q := id[l - d1]; var r := id[l - d1 - d2]; var t := id[l - d2]
			if p < 0 or q < 0 or r < 0 or t < 0: continue
			var st: int = M[j] if f0 else M[j + (1 if a == 0 else NN if a == 1 else N)]
			if st == GLAS: gx.append_array([p, r, q, p, t, r] if f0 else [p, q, r, p, r, t])
			elif f0: ix.append_array([p, r, q, p, t, r])
			else: ix.append_array([p, q, r, p, r, t])
	return [v, n, c, u, ix, gx]
