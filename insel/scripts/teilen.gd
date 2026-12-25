class_name Teilen
extends RefCounted
## Packt die Insel in einen kurzen Text für den Link und wieder aus. Nur Änderungen gegenüber der Startinsel,
## gekürzt auf 13 Stufen je Zelle, dazu ein lernender Bereichskodierer. Hin und zurück läuft dieselbe Schleife
const L := 6
const STUFE := 40.0 / L
const FASSUNG := 2               # 1: ohne Fahrzeuge und Rennen, wird weiter gelesen
var aus := false                  # true = auspacken
var ende := false                 # über das Ende hinaus gelesen
var _p := PackedInt32Array()
var _o := PackedByteArray()
var _i := 0
var _low := 0
var _rng := 0xFFFFFFFF
var _code := 0
var _cache := 0
var _cs := 1
const C_C := 0
const C_Q := 32
const C_M := 260
const C_B := 1300
const C_Z := 1330
const C_G := 1400                 # Fahrzeuge
const C_S := 1640                 # Rennspur
func _init() -> void: _p.resize(1900); _p.fill(2048)
func bit(c: int, b: int) -> int:
	var p := _p[c]; var g := (_rng >> 12) * p
	if aus: b = 0 if _code < g else 1
	if b == 0: _rng = g; _p[c] = p + ((4096 - p) >> 4)
	else:
		if aus: _code -= g
		else: _low += g
		_rng -= g; _p[c] = p - (p >> 4)
	while _rng < 0x1000000:
		_rng = (_rng << 8) & 0xFFFFFFFF
		if aus: _code = ((_code << 8) | _byte()) & 0xFFFFFFFF
		else: _schieb()
	return b
func _byte() -> int:
	_i += 1
	if _i > _o.size(): ende = ende or _i > _o.size() + 8; return 0
	return _o[_i - 1]
func _schieb() -> void:
	if _low < 0xFF000000 or _low > 0xFFFFFFFF:
		var u := _low >> 32; _o.append((_cache + u) & 255); for k in _cs - 1: _o.append((255 + u) & 255)
		_cs = 0; _cache = (_low >> 24) & 255
	_cs += 1; _low = (_low & 0xFFFFFF) << 8
func baum(c: int, v: int, n: int) -> int:
	var m := 1
	for i in range(n - 1, -1, -1): m = m * 2 + bit(c + m, (v >> i) & 1)
	return m - (1 << n)
func zahl(v: int, n: int) -> int:
	var o := 0
	for i in range(n - 1, -1, -1): o = o * 2 + bit(C_Z + i, (v >> i) & 1); _p[C_Z + i] = 2048
	return o
static func stufe(s: int) -> int: var q := clampi(roundi((s - 128) / STUFE), -L, L); return mini(q, -1) if s < 128 else maxi(q, 0)

## Geänderte Teilnetze. Beim Auspacken wird in w geschrieben, das dafür noch die Startinsel enthalten muss
func welt(w: Welt, bS: PackedByteArray, bM: PackedByteArray) -> void:
	var N := Welt.N; var NN := Welt.NN; var B := Welt.B; var liste: Array[int] = []; var aend := {}
	if not aus:
		var k := w._geaendert.keys(); for b: int in w._offen: if not w._geaendert.has(b): k.append(b)
		k.sort()
		for b: int in k:
			var x0 := b % B * 8; var z0 := (b / B) % B * 8; var y0 := b / (B * B) * 8; var da := PackedByteArray(); da.resize(512); var n := 0
			for q in 512:
				var x := x0 + (q & 7); var z := z0 + (q >> 3 & 7); var y := y0 + (q >> 6); var i := x + z * N + y * NN; var s := w.S[i]; var fest := s < 128
				if s == bS[i] and (not fest or w.M[i] == bM[i]): continue
				if x < 1 or z < 1 or y < 1 or x > N - 2 or z > N - 2 or y > Welt.NY - 2: continue
				if fest != (bS[i] < 128) or (w.S[i - 1] < 128) != fest or (w.S[i + 1] < 128) != fest or (w.S[i - N] < 128) != fest or (w.S[i + N] < 128) != fest or (w.S[i - NN] < 128) != fest or (w.S[i + NN] < 128) != fest: da[q] = 1; n += 1
			if n: liste.append(b); aend[b] = da
	var anz := zahl(liste.size(), 13); var letzt := 0; var D := PackedByteArray(); D.resize(N * N * Welt.NY); var K := PackedByteArray(); K.resize(D.size()); var Mn := bM.duplicate()
	for j in anz:
		if ende: return
		var d := liste[j] - letzt if not aus else 0; var k := 0
		if not aus: while d >> k: k += 1
		k = baum(C_B, k, 4); var e := 1 if k else 0
		for i in range(k - 2, -1, -1): e = e * 2 + bit(C_Z + 20 + i, (d >> i) & 1)
		letzt += e; if letzt >= B * B * 8: ende = true; return
		if aus: liste.append(letzt)
		var x0 := letzt % B * 8; var z0 := (letzt / B) % B * 8; var y0 := letzt / (B * B) * 8; var da: PackedByteArray = aend.get(letzt, PackedByteArray())
		for q in 512:
			var x := x0 + (q & 7); var z := z0 + (q >> 3 & 7); var y := y0 + (q >> 6)
			if x < 1 or z < 1 or y < 1 or x > N - 2 or z > N - 2 or y > Welt.NY - 2: continue
			var i := x + z * N + y * NN; var g := stufe(bS[i])
			if bit(C_C + K[i - 1] + 2 * K[i - N] + 4 * K[i - NN] + 8 * (0 if g == -L else 2 if g == L else 1), 0 if aus else da[q]) == 0: continue
			K[i] = 1; var a := _d(D, bS, i - 1); var v := _d(D, bS, i - N); var u := _d(D, bS, i - NN)
			var vor := clampi(roundi((a + u - _d(D, bS, i - NN - 1) + v + u - _d(D, bS, i - NN - N)) * .5), -L, L)
			var t := baum(C_Q + (vor + L) * 16, 0 if aus else stufe(w.S[i]) + L, 4) - L; D[i] = t + L + 1
			if aus: w.S[i] = clampi(roundi(128 + t * STUFE), 0, 255)
			if t < 0:
				var m := Mn[i - 1] if a < 0 else Mn[i - NN] if u < 0 else Mn[i - N] if v < 0 else 0
				m = mini(baum(C_M + m * 32, 0 if aus else w.M[i], 5), Welt.FARBE.size() - 1); Mn[i] = m; if aus: w.M[i] = m
	if aus:
		for b: int in liste:
			var a := Vector3i(b % B * 8, b / (B * B) * 8, (b / B) % B * 8); w.glaette(a - Vector3i.ONE * 2, a + Vector3i.ONE * 9); w._offen[b] = true; w._melde(a, a + Vector3i.ONE * 7)
func _d(D: PackedByteArray, bS: PackedByteArray, i: int) -> int: return D[i] - L - 1 if D[i] else stufe(bS[i])

## Alles andere: Möbel, Lichter, Bewohner, Standort
func rest(d: Dictionary, fassung := FASSUNG) -> void:
	d.pos = _ort(d.get("pos", Vector3.ZERO)); d.dreh = zahl(int(wrapf(d.get("dreh", 0.0), 0, TAU) / TAU * 255), 8) / 255.0 * TAU
	var M: Array = d.get("moebel", []); var n := zahl(mini(M.size(), 255), 8)
	if aus: M = []
	for i in n:
		var e: Array = M[i] if not aus else [0, 0, Vector3.ZERO, 0.0]; var f := [zahl(e[0], 4), zahl(e[1], 5), _ort(e[2]), zahl(int(roundf(wrapf(e[3], 0, TAU) / TAU * 16)) & 15, 4) / 16.0 * TAU]; if aus and not ende: M.append(f)
	d.moebel = M; var A: Array = d.get("licht", []); n = zahl(mini(A.size(), 63), 6)
	if aus: A = []
	for i in n: var p := _ort(A[i] if not aus else Vector3.ZERO); if aus: A.append(p)
	d.licht = A; A = d.get("leute", []); n = zahl(mini(A.size(), 15), 4)
	if aus: A = []
	for i in n: var e: Array = A[i] if not aus else [Vector3.ZERO, false]; var f := [_ort(e[0]), zahl(int(e[1]), 1) == 1]; if aus: A.append(f)
	d.leute = A; d.bogen = zahl(int(d.get("bogen", false)), 1) == 1; d.kalt = zahl(int(d.get("kalt", false)), 1) == 1
	A = d.get("wagen", []); n = zahl(mini(A.size(), 3), 2) if fassung > 1 else 0
	if aus: A = []
	for i in n:
		var e: Array = A[i] if not aus else [{}, Vector3.ZERO, 0.0]; var v := _gitter(e[0]); var f := [v, _ort(e[1]), zahl(int(wrapf(e[2], 0, TAU) / TAU * 255), 8) / 255.0 * TAU]
		if aus and not ende and v.has("haupt"): A.append(f)
	d.wagen = A; d.rennen = _spur(d.get("rennen", {})) if fassung > 1 else {}
## Fahrzeug: kleines Gitter, vorhergesagt aus den Nachbarzellen
func _gitter(v: Dictionary) -> Dictionary:
	var g := zahl(v.get("g", 0), 6); var h := zahl(v.get("h", 0), 6); if ende or g < 3 or g > 41 or h > 45: return {}
	var s: PackedByteArray = v.get("s", PackedByteArray()); var m: PackedByteArray = v.get("m", PackedByteArray()); var Q := PackedInt32Array(); Q.resize(g * g * h); Q.fill(L); var n := {}; var letzt := 0
	if aus: s.resize(Q.size()); s.fill(255); m.resize(Q.size())
	for i in Q.size():
		var x := i % g; var a := Q[i - 1] if x else L; var b := Q[i - g] if i / g % g else L; var c := Q[i - g * g] if i >= g * g else L; var ab := Q[i - g - 1] if x and i / g % g else L
		var q := baum(C_G + (clampi(roundi((a + b - ab + c) * .5), -L, L) + L) * 16, 0 if aus else stufe(s[i]) + L, 4) - L; Q[i] = q
		if ende: return {}
		if aus and q < L: s[i] = clampi(roundi(128 + q * STUFE), 0, 254)
		if q < 0: letzt = mini(baum(C_M + letzt * 32, 0 if aus else m[i], 5), Welt.FARBE.size() - 1); m[i] = letzt if aus else m[i]; n[letzt] = n.get(letzt, 0) + 1
	if not aus: return v
	if n.is_empty(): return {}
	return {"g": g, "h": h, "s": s, "m": m, "n": n, "haupt": n.keys().reduce(func(o: int, k: int) -> int: return k if n[k] > n[o] else o, n.keys()[0])}
## Bestfahrt als Geist: Beschleunigungen in Zehntelmetern
func _spur(d: Dictionary) -> Dictionary:
	var s: PackedVector3Array = d.get("spur", PackedVector3Array()); var n := zahl(mini(s.size(), 901), 10); if n < 2: return {}
	var ze := zahl(int(d.get("zeit", 0.0) * 100), 15) / 100.0; var p := _ort(s[0] if not aus else Vector3.ZERO); var v := Vector3i.ZERO; var o := PackedVector3Array([p]); var q := Vector3i.ZERO
	for i in range(1, n):
		if ende: return {}
		var z := Vector3i(((s[i] - p) * 10).round()) if not aus else Vector3i.ZERO; var u := Vector3i.ZERO
		for k in 3: u[k] = baum(C_S + k * 64, clampi(z[k] - q[k] - v[k], -31, 31) + 32, 6) - 32
		v += u; q += v; o.append(p + Vector3(q) / 10)
	return {"zeit": ze, "spur": o}
func _ort(p: Vector3) -> Vector3: return Vector3(zahl(clampi(int((p.x + 52) * 20), 0, 2047), 11) / 20.0 - 52, zahl(clampi(int(p.y * 20), 0, 1023), 10) / 20.0, zahl(clampi(int((p.z + 52) * 20), 0, 2047), 11) / 20.0 - 52)

static func _pruef(b: PackedByteArray, n: int) -> int:
	var a := 1; var c := 0
	for i in n: a = (a + b[i]) % 251; c = (c + a) % 251
	return a | c << 8
static func kennung(bS: PackedByteArray) -> int:
	var h := 0
	for i in range(0, bS.size(), 997): h = (h * 31 + bS[i]) & 0xFFFF
	return h
static func packen(w: Welt, d: Dictionary) -> String:
	var u := Welt.start(); var t := Teilen.new(); t.welt(w, u[0], u[1]); t.rest(d); for i in 5: t._schieb()
	var k := kennung(u[0]); var o := PackedByteArray([FASSUNG, k & 255, k >> 8]); o.append_array(t._o.slice(1)); var p := _pruef(o, o.size()); o.append(p & 255); o.append(p >> 8)
	return Marshalls.raw_to_base64(o).replace("+", "-").replace("/", "_").rstrip("=")
## Rückgabe: Beschreibung der Insel oder ein Text, warum es nicht ging
static func auspacken(w: Welt, s: String) -> Variant:
	if s.length() < 12 or s.length() > 200000: return "Der Link ist unvollständig"
	s = s.replace("-", "+").replace("_", "/"); while s.length() % 4: s += "="
	var b := Marshalls.base64_to_raw(s); var n := b.size() - 2; if n < 8: return "Der Link ist unvollständig"
	if _pruef(b, n) != b[n] | b[n + 1] << 8: return "Der Link ist unvollständig"
	if b[0] < 1 or b[0] > FASSUNG or b[1] | b[2] << 8 != kennung(w.S): return "Diese Insel stammt aus einer anderen Fassung"
	var t := Teilen.new(); t.aus = true; t._o = b.slice(3, n); for i in 4: t._code = t._code << 8 | t._byte()
	t.welt(w, w.S.duplicate(), w.M.duplicate()); var d := {}; if not t.ende: t.rest(d, b[0])
	return d if not t.ende else "Der Link ist beschädigt"
