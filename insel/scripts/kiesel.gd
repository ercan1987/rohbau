class_name Kiesel
extends Node3D
## Bewohner der Insel: rund wie Kieselsteine. Stehen, hüpfen vor Freude, schauen den Spieler an, laufen zu einem Ziel
var name_ := ""
var weg: Array = []               # Wegpunkte (x, z)
var jubel := 0.0
var redet := 0.0
var heim := Vector2.ZERO          # um diesen Punkt herum
var bleibt := true
var hat_haus := false
var satz := ""                    # Sprechblase
var satz_t := 0.0
var stups := Vector3.ZERO          # vom Mischer weggeschubst
var tut := {}                     # schaut sich gerade etwas an oder sitzt (Auftraege._leben)
var huepft := false               # Trampolin
var platz := {}                   # Möbelstück, auf dem jemand sitzt oder liegt
var wunsch := {}                  # {m: Material, n: Menge, text}
var _t := randf() * 9
var _leib := MeshInstance3D.new()
var _fuss: Array[MeshInstance3D] = []
var _arm: Array[MeshInstance3D] = []
var _y := 0.0
var _ausd := 0.0
var _seite := 0.0
var _um := 0.0
func _init(farbe: String, hut: String, gross: float, mat: Material) -> void:
	var c := Color(farbe); var tin := Color("2b2640"); var haut := Color("ffd9b8"); var k := Bau.new()
	k.lathe(Vector3(0, .12, 0), [[0, 0], [.3, .02], [.44, .2], [.46, .45], [.4, .75], [.28, 1.0], [.12, 1.13], [0, 1.15]], c, 18)
	k.ball(Vector3(0, .78, .2), Vector3(.3, .27, .24), haut, 14); k.ball(Vector3(0, .74, .45), Vector3(.075, .07, .07), Color("f09a7c"), 8)
	for s in [-.12, .12]: k.ball(Vector3(s, .84, .41), Vector3(.04, .06, .03), tin, 8); k.ball(Vector3(s * 1.7, .7, .38), Vector3(.05, .035, .03), Color("f7a48e"), 7)
	match hut:
		"helm": k.lathe(Vector3(0, .98, 0), [[.33, -.03], [.42, 0], [.42, .04], [.36, .07], [.32, .2], [.16, .32], [0, .35]], Color("ffc53d"), 16); k.box(Vector3(0, 1.0, .3), Vector3(.4, .04, .22), Color("ffc53d"), .02); k.box(Vector3(0, .42, .4), Vector3(.5, .1, .14), Color("fff3c0"), .04)
		"suedwester": k.lathe(Vector3(0, .98, 0), [[.5, -.06], [.48, 0], [.3, .06], [.26, .22], [0, .3]], Color("ffd23d"), 16); k.box(Vector3(0, .58, .42), Vector3(.34, .24, .12), Color("f4f1ea"), .07)
		"blume": k.ball(Vector3(0, 1.32, 0), Vector3.ONE * .09, Color("ffc53d"), 8); for i in 6: k.ball(Vector3(cos(i * PI / 3) * .15, 1.31, sin(i * PI / 3) * .15), Vector3(.1, .05, .1), Color("ff8fb0"), 8)
		"imker": k.lathe(Vector3(0, 1.0, 0), [[0, -.02], [.56, -.02], [.56, .03], [.3, .06], [.26, .26], [0, .3]], Color("f3e2b0"), 18)
		"brille": for s in [-.13, .13]: k.lathe(Vector3(s, .84, .43), [[.1, 0], [.1, .02]], tin, 12, Basis(Vector3.RIGHT, PI / 2)); k.ball(Vector3(0, 1.18, -.02), Vector3(.2, .12, .2), Color("8a5a4a"), 10)
		"zopf": k.ball(Vector3(0, 1.05, -.06), Vector3(.33, .22, .3), Color("5a3550"), 12); for s in [-.36, .36]: k.ball(Vector3(s, .95, -.08), Vector3.ONE * .13, Color("5a3550"), 9)
	_leib.mesh = k.mesh(); k = Bau.new(); k.ball(Vector3(0, .06, .05), Vector3(.13, .09, .18), tin, 9); var fm := k.mesh(); k = Bau.new(); k.ball(Vector3(0, -.17, 0), Vector3(.09, .2, .1), c.darkened(.08), 9); k.ball(Vector3(0, -.34, 0), Vector3.ONE * .09, haut, 8); var am := k.mesh()
	for s in [-1.0, 1.0]: var f := MeshInstance3D.new(); f.mesh = fm; f.position.x = s * .18; _fuss.append(f); var a := MeshInstance3D.new(); a.mesh = am; a.position = Vector3(s * .43, .68, .05); _arm.append(a)
	for o: MeshInstance3D in [_leib, _fuss[0], _fuss[1], _arm[0], _arm[1]]: o.material_override = mat; o.visibility_range_end = 90 if o == _leib else 26; add_child(o)
	scale = Vector3.ONE * gross
func gehe(p: Array) -> void: weg = p
func sag(s: String) -> void: satz = s; satz_t = 3.6; redet = 1.6
func nimm_platz(m: Dictionary) -> void:
	platz = m; weg = []; var lang: bool = m.art == "bett"; position = m.p + Basis(Vector3.UP, m.d) * (Vector3(0, .5, .5) if lang else Vector3(0, .34 if m.art == "hocker" else .02, 0)); rotation = (Basis(Vector3.UP, m.d) * Basis(Vector3.RIGHT, -PI / 2)).get_euler() if lang else Vector3(0, m.d, 0)
func steh_auf() -> void:
	huepft = false; if platz.is_empty(): return
	position += Basis(Vector3.UP, platz.d) * Vector3(1.0, .1, 0); rotation = Vector3(0, rotation.y, 0); platz = {}
func schritt(dt: float, w: Welt, du: Vector3) -> void:
	satz_t -= dt
	if stups.length() > .1:
		if w.abstand(position + stups * dt * 3 + Vector3(0, .9, 0)) > .3: position += stups * dt
		stups = stups.lerp(Vector3.ZERO, minf(1, dt * 3))
		if stups.length() <= .1 and tut.is_empty() and weg.is_empty(): weg = [heim]      # wieder an den alten Platz
	if position.distance_squared_to(du) > 3600 and weg.is_empty(): return      # weit weg: Rechenzeit sparen
	if platz:
		_t += dt; redet = maxf(0, redet - dt); var lang: bool = platz.art == "bett"; _leib.position.y = 0; _leib.rotation.z = 0; _leib.scale = Vector3(1, 1 + sin(_t * 1.8) * .03, 1)
		for i in 2: _fuss[i].position.y = 0.0 if lang else .06; _fuss[i].position.z = .05 if lang else .34 + sin(_t * 2 + i * 2) * .05; _arm[i].position.y = .68; _arm[i].rotation = Vector3(0, 0, (-1.0 if i == 0 else 1.0) * .3)
		if lang and satz_t < -5: satz = "Zzz ..."; satz_t = 2.5
		return
	_t += dt; jubel = maxf(0, jubel - dt); redet = maxf(0, redet - dt); var geht := false
	if weg.is_empty() and not bleibt and randf() < dt * .25: weg = [heim + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5))]
	if weg.size() and jubel <= 0:
		var z: Vector2 = weg[0]; var d := z - Vector2(position.x, position.z)
		if d.length() < .25: weg.pop_front()
		else:
			var r := d.normalized(); var n := position + Vector3(r.x, 0, r.y) * dt * 1.7; geht = true; rotation.y = lerp_angle(rotation.y, atan2(r.x, r.y), minf(1, dt * 7))
			_ausd -= dt; _um += dt
			if _ausd > 0: var q := r.rotated(_seite); n = position + Vector3(q.x, 0, q.y) * dt * 1.7; r = q
			if w.abstand(n + Vector3(r.x * .4, .95, r.y * .4)) > .2: position = n
			else: _ausd = .8; _seite = (1.3 if randf() < .5 else -1.3) * randf_range(.7, 1.5)
			if _um > 30: _um = 0; weg.clear()
	elif position.distance_to(du) < 9: var d := du - position; rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1, dt * 4))
	# Boden suchen. Wer eingemauert wird, ploppt nach oben
	if w.abstand(position + Vector3(0, .7, 0)) < -.1:
		_y = 0; var frei := false
		for i in 24:
			var q := position + Vector3(cos(i * PI / 4), 0, sin(i * PI / 4)) * (.7 + i / 8 * .6)
			if not frei and w.abstand(q + Vector3(0, .7, 0)) > .4: frei = true; position = position.lerp(q, .5) if i < 8 else q
		if not frei: position.y += dt * 7
	else:
		var h: Variant = w.strahl(position + Vector3(0, .9, 0), Vector3.DOWN, 6.0); var b: float = h.y if h != null else position.y - .5
		if position.y > b + .05: _y -= 16 * dt; position.y = maxf(b, position.y + _y * dt)
		else:
			_y = 0; position.y = lerpf(position.y, b, minf(1, dt * 14))
			if h != null and tut:
				var st := w.stoff(Vector3(position.x, b - .1, position.z)); var n := w.normale(Vector3(position.x, b, position.z)) if st == Welt.SEIFE else Vector3.UP
				if huepft and st == Welt.GUMMI: _y = randf_range(5.0, 7.5); position.y = b + .07; jubel = .8; rotation.y += randf_range(-1, 1)
				elif st == Welt.SEIFE and n.y < .97 and w.abstand(position + Vector3(n.x, .9, n.z)) > .3: position += Vector3(n.x, 0, n.z) * dt * 9; jubel = .3
	var hu := absf(sin(_t * 8)) * .35 if jubel > 0 else absf(sin(_t * 9)) * .06 if geht else 0.0; _leib.position.y = hu; _leib.rotation.z = sin(_t * 9) * .09 if geht else 0.0; _leib.scale = Vector3(1 - sin(_t * 2.3) * .012, 1 + sin(_t * 2.3) * .02 + (sin(_t * 17) * .025 if redet > 0 else 0.0), 1)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; _fuss[i].position.y = hu + (maxf(0, sin(_t * 9 + i * PI)) * .1 if geht else 0.0); _fuss[i].position.z = cos(_t * 9 + i * PI) * .12 if geht else 0.0; _arm[i].position.y = .68 + hu
		_arm[i].rotation = Vector3(sin(_t * 9 + i * PI) * .5 if geht else 0.0, 0, s * (2.6 + sin(_t * 14) * .3 if jubel > 0 else .35 + (sin(_t * 7 + i) * .35 + .3 if redet > 0 and i == 1 else 0.0)))
