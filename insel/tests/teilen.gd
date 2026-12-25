extends Node
## Link packen und auspacken, Vorlagen kopieren und stempeln.  tests/lauf.sh teilen schnell --alt=/tmp/voll.dat
var fehler := 0
func soll(n: String, ok: bool) -> void: print(("OK " if ok else "FEHLER ") + n); if not ok: fehler += 1
func _ready() -> void:
	for pf in ["res://tests/daten/halb.dat", "res://tests/daten/voll.dat", ""]:
		var w := Welt.new(); w.laden("res://assets/welt/insel.bin"); if pf: w.stand_laden(pf)
		var t0 := Time.get_ticks_msec(); var d := {"pos": Vector3(3.3, 7.1, -8.2), "dreh": 1.0, "moebel": [[1, 7, Vector3(4, 6.5, 3), PI / 4]], "licht": [Vector3(1, 8, 1)], "leute": [[Vector3(20, 7, -15.6), true]], "bogen": true}
		var s := Teilen.packen(w, d); var t1 := Time.get_ticks_msec(); var u := Welt.new(); u.laden("res://assets/welt/insel.bin"); var e: Variant = Teilen.auspacken(u, s); var t2 := Time.get_ticks_msec()
		soll("%s: %d Zeichen, packen %d ms, auspacken %d ms" % [pf, s.length(), t1 - t0, t2 - t1], e is Dictionary); if not e is Dictionary: print(e); continue
		var falsch := 0; var mat := 0; var fest := 0; var grob := 0.0
		for i in w.S.size():
			if (w.S[i] < 128) != (u.S[i] < 128): falsch += 1
			elif w.S[i] < 128 and w.M[i] != u.M[i]: mat += 1
			if absi(w.S[i] - 128) < 40 and absi(u.S[i] - w.S[i]) > 8: fest += 1
		soll("Form gleich (anders %d, Material %d, Oberfläche grob %d)" % [falsch, mat, fest], falsch == 0 and mat < 300 and fest < 4000)
		soll("Rest gleich %s" % [e], e.moebel.size() == 1 and e.moebel[0][2].distance_to(Vector3(4, 6.5, 3)) < .1 and absf(e.moebel[0][3] - PI / 4) < .01 and e.bogen and e.leute[0][1])
		if pf: soll("Abgeschnittener Link wird erkannt", Teilen.auspacken(u, s.left(s.length() / 2)) is String); var k := s.substr(0, 90) + ("A" if s[90] != "A" else "B") + s.substr(91); soll("Fehler im Link wird erkannt", Teilen.auspacken(u, k) is String)
	# Vorlage
	var w := Welt.new(); w.laden("res://assets/welt/insel.bin"); var p := Vector3(-6, w.boden(-6, 5), 5); var q := (p - Welt.O) / Welt.V; var n := w.auftrag("kuppel", q, q, .37 / Welt.V, 2.8 / Welt.V, Welt.BETON, int(q.y - 8), int(q.y + 12))
	var t0 := Time.get_ticks_usec(); var v: Variant = w.kopiere(p + Vector3(0, 1, 0), 4.5); var t1 := Time.get_ticks_usec(); soll("Kuppel kopiert (%d von %d, %.1f ms)" % [v.n.get(Welt.BETON, 0) if v else 0, n, (t1 - t0) / 1000.0], v != null and v.n[Welt.BETON] > n * .8)
	var z := Vector3(-12, w.boden(-12, -4), -4); t0 = Time.get_ticks_usec(); var m := w.stemple(v, z, 1, {Welt.BETON: Welt.GLAS}); t1 = Time.get_ticks_usec(); var gl := 0; for y in range(0, 12): for x in range(-9, 10): for r in range(-9, 10): if w.stoff(z + Vector3(x, y, r) * .4) == Welt.GLAS: gl += 1
	soll("Aus Glas aufgestellt (%d neu, %.1f ms), innen hohl %.2f" % [m, (t1 - t0) / 1000.0, w.abstand(z + Vector3(0, 1.2, 0))], m > n * .6 and w.abstand(z + Vector3(0, 1.2, 0)) > .5 and w.strahl(z + Vector3(0, 1, 0), Vector3.UP, 6.0) != null)
	soll("Leere Stelle gibt keine Vorlage", w.kopiere(Vector3(-2, 7, -12), 2.0) == null)
	# Alter Link (Fassung 1) wird weiter gelesen
	var al := Welt.new(); al.laden("res://assets/welt/insel.bin"); var ad: Variant = Teilen.auspacken(al, FileAccess.get_file_as_string("res://tests/daten/link1.txt").strip_edges()); soll("Link der ersten Fassung lesbar", ad is Dictionary and ad.wagen.is_empty() and ad.rennen.is_empty())
	# Fahrzeug und Rennen im Link
	var sp := PackedVector3Array(); for i in 300: sp.append(Vector3(sin(i * .05) * 12, 7 + sin(i * .3), cos(i * .05) * 12))
	var x := Welt.new(); x.laden("res://assets/welt/insel.bin"); var leer := Teilen.packen(x, {}); var lk := Teilen.packen(x, {"wagen": [[v, Vector3(1, 7, 2), 1.5]], "rennen": {"zeit": 59.8, "spur": sp}}); var y: Variant = Teilen.auspacken(x, lk); var ab := 0.0; for i in 300: ab = maxf(ab, sp[i].distance_to(y.rennen.spur[i]) if y is Dictionary and y.rennen else 99.0)
	var nn := 0; for i in v.s.size(): if (v.s[i] < 128) != (y.wagen[0][0].s[i] < 128): nn += 1
	soll("Fahrzeug und Rennen im Link: %d Zeichen mehr, Spur auf %.2f m genau, Fahrzeug falsch %d" % [lk.length() - leer.length(), ab, nn], ab < .2 and nn == 0 and y.wagen[0][0].haupt == v.haupt and absf(y.rennen.zeit - 59.8) < .02)
	print("Fehler: %d" % fehler); get_tree().quit()
