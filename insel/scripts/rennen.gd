class_name Rennen
extends Node3D
## Rennen durch selbst aufgestellte Renntore: durch Tor 1 startet die Uhr, durchs letzte endet sie. Die Bestfahrt fährt als Geist mit
const TAKT := .2
var g: Spiel
var an := false
var i := 0                        # nächstes Tor
var zeit := 0.0
var spur := PackedVector3Array()
var best := {}                    # {k, zeit, spur, wer} für die aktuelle Strecke
var siege := 0
var _alt := Vector3.ZERO
var _geist := MeshInstance3D.new()
var _kw := 0
var _zeigt := 0.0                 # Geist fährt nach dem Rennen noch kurz zu Ende
func bau(spiel: Spiel) -> void:
	g = spiel; var k := Bau.new(); k.ball(Vector3(0, .75, 0), Vector3(.62, .72, .62), Color.WHITE, 14); for s in [-.22, .22]: k.ball(Vector3(s, .95, .52), Vector3(.12, .17, .08), Color("2b2640"), 8)
	k.lathe(Vector3(0, .02, 0), [[.3, 0], [.85, .1], [.9, .22], [.6, .34], [0, .36]], Color.WHITE, 16); _geist.mesh = k.mesh(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.albedo_color = Color(.8, .95, 1, .5); _geist.material_override = m; _geist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _geist.visible = false; add_child(_geist)
func tore() -> Array: return g.de.moebel.filter(func(m: Dictionary) -> bool: return m.art == "tor")
## Fingerabdruck der Strecke: andere Tore, andere Bestzeit
func kennung(T: Array) -> int:
	var h := 17
	for m: Dictionary in T: var p: Vector3 = m.p; h = (h * 31 + int((p.x + 60) * 2) * 7 + int((p.z + 60) * 2) * 131 + int(p.y * 2)) & 0xFFFFFF
	return h
func hier() -> bool: return best.get("k", -1) == _kw and _kw != 0
static func durch(m: Dictionary, a: Vector3, b: Vector3) -> bool:
	var q := Basis(Vector3.UP, -m.d); var u: Vector3 = q * (a - m.p); var v: Vector3 = q * (b - m.p)
	if u.z * v.z > 0 or absf(u.z - v.z) > 6: return false
	var k := lerpf(0.0, 1.0, absf(u.z) / maxf(.001, absf(u.z) + absf(v.z))); var t := u.lerp(v, k); return absf(t.x) < 2.6 and t.y > -1.5 and t.y < 5.5
func ziel() -> Variant:
	if not an: return null
	var T := tore(); return T[i].p + Vector3(0, 3.6, 0) if i < T.size() else null
func uhr(z: float) -> String: return "%d:%02d,%d" % [int(z) / 60, int(z) % 60, int(z * 10) % 10]
func schritt(dt: float) -> void:
	var T := tore(); var p := g.sp.faehrt.position + Vector3(0, .8, 0) if g.sp.faehrt else g.sp.position + Vector3(0, .8, 0); var a := _alt; _alt = p
	if T.size() < 2 or g.stand != "spiel": if T.size() < 2: an = false; _kw = 0; _geist.visible = false
	if T.size() < 2 or g.stand != "spiel": return
	var k := kennung(T); if k != _kw: _kw = k; an = false; _geist.visible = false
	if durch(T[0], a, p) and (not an or i <= 1):
		an = true; i = 1; zeit = 0; spur = PackedVector3Array([p]); Sfx.play("tut", -6, 1.5); g.hud.sage("Los! Nächstes Tor!" if not hier() else "Los! Schlag %s!" % best.wer); g.brumm(40); return
	if an:
		zeit += dt; while spur.size() < int(zeit / TAKT) + 1: spur.append(p)
		if zeit > 180: an = false; g.hud.sage("Rennen abgebrochen")
		elif durch(T[i], a, p):
			i += 1; Sfx.play("plopp", 0, 1 + i * .12); g.brumm(25); for j in 16: g.funke(p + Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1)), Vector3(randf_range(-3, 3), randf_range(1, 5), randf_range(-3, 3)), Welt.LEUCHT if j % 2 else Welt.GUMMI, .8)
			if i >= T.size(): _ziel(p)
	_geist.visible = hier() and (an or _zeigt > 0); _zeigt -= dt
	if _geist.visible:
		var s: PackedVector3Array = best.spur; var u := minf(zeit if an else best.zeit, best.zeit) / TAKT; var j := mini(int(u), s.size() - 1); var q := s[j].lerp(s[mini(j + 1, s.size() - 1)], u - int(u)); var r := q - _geist.position; if Vector2(r.x, r.z).length() > .02: _geist.rotation.y = lerp_angle(_geist.rotation.y, atan2(r.x, r.z), minf(1, dt * 8))
		_geist.position = q - Vector3(0, .8, 0); (_geist.material_override as StandardMaterial3D).albedo_color.a = clampf((_geist.position.distance_to(p) - 1.5) * .3, .08, .5)
func _ziel(p: Vector3) -> void:
	an = false; var vor := hier(); var alt: float = best.get("zeit", 0.0) if vor else 0.0; var wer: String = best.get("wer", "") if vor else ""; g.feier(p); g.au.rennen(not vor or zeit < alt)
	if not vor or zeit < alt:
		siege += 1; g.au.erfolg("renn", siege); best = {"k": _kw, "zeit": zeit, "spur": spur.duplicate(), "wer": "deine Bestzeit"}
		g.hud.sage("Im Ziel! %s" % uhr(zeit) if not vor else "Schneller als %s! %s" % [wer, uhr(zeit)])
	else: g.hud.sage("%s. %s war %.1f Sekunden schneller" % [uhr(zeit), wer.left(1).to_upper() + wer.substr(1), zeit - alt])
	g.sich = 99
## Kiris Strecke: bis zu sieben Tore rund um die Hauptinsel, Kiri fährt gemütlich vor
func strecke() -> void:
	if tore().size() >= 2: return
	var L: Array[Vector3] = []
	for m: Vector2 in [Vector2(8, 8), Vector2(-1, 13), Vector2(-9.5, 9), Vector2(-14.5, 2), Vector2(-1.5, .8), Vector2(8.5, -.8), Vector2(6, -6.5)]:
		for k in 37:      # freie Stelle in der Nähe, falls dort schon gebaut wurde
			var r := ceilf(k / 12.0) * .9; var q := Vector3(m.x + cos(k * TAU / 12) * r, 0, m.y + sin(k * TAU / 12) * r); q.y = g.w.boden(q.x, q.z)
			if q.y < 5.4 or q.y > 8.8 or g.w.normale(q).y < .8 or g.w.abstand(q + Vector3(0, 1.9, 0)) < .9 or g.de.dinge.any(func(e: Dictionary) -> bool: return e.art == "baum" and e.p.distance_squared_to(q) < 5): continue
			L.append(q); break
	for j in L.size(): var d := L[mini(j + 1, L.size() - 1)] - L[maxi(j - 1, 0)]; g._stelle("tor", [Welt.GUMMI, Welt.LEUCHT, Welt.KERAMIK, Welt.TURBO, Welt.REGEN][j % 5], L[j], atan2(d.x, d.z))
	kiri(L)
func kiri(L: Array) -> void:
	var s := PackedVector3Array(); var v := 3.2 * TAKT
	for j in L.size() - 1:
		var n := maxi(1, ceili(L[j].distance_to(L[j + 1]) / v))
		for u in n: var q: Vector3 = L[j].lerp(L[j + 1], u / float(n)); q.y = maxf(g.w.boden(q.x, q.z, maxf(L[j].y, L[j + 1].y) + 3.5), Welt.WASSER - .3) + .8; s.append(q)
	s.append(L[-1] + Vector3(0, .8, 0)); best = {"k": kennung(tore()), "zeit": (s.size() - 1) * TAKT, "spur": s, "wer": "Kiri"}
