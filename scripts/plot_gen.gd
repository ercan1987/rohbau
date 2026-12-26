class_name PlotGen
extends RefCounted
## Baut Grundstücke. Läuft nur beim Backen (tools/backen.gd), das Spiel lädt die fertigen Daten.
const S := 32
const H := 96
const G := Karte.G
var seed_value := 7
var b: PackedByteArray
var ht: PackedByteArray
var low := G
var lamps: PackedInt32Array
var rng := RandomNumberGenerator.new()
var k := Vector2i.ZERO
var c := ""
var I: Dictionary = DB.id_of
var _emit: PackedByteArray

func _init(s := 7) -> void: seed_value = s; _emit = DB.light
func ri(a: int, z: int) -> int: return rng.randi_range(a, z)
func pick(a: Array) -> Variant: return a[rng.randi() % a.size()]
func ch(p: float) -> bool: return rng.randf() < p

func put(x: int, y: int, z: int, n: String) -> void: puti(x, y, z, I[n] if n != "" else 0)
func puti(x: int, y: int, z: int, id: int) -> void:
	if x < 0 or z < 0 or x > 31 or z > 31 or y < 1 or y > 95: return
	var q := x * 32 + z; b[q * 96 + y] = id
	if id == 0: low = mini(low, y)
	else:
		if y > ht[q]: ht[q] = y
		if y < low and DB.opaque[id] == 0: low = y
func at(x: int, y: int, z: int) -> int: return b[(x * 32 + z) * 96 + y] if x >= 0 and z >= 0 and x < 32 and z < 32 else 0
func fill(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, n: String) -> void:
	var id: int = I[n] if n != "" else 0
	for x in range(x0, x1 + 1): for z in range(z0, z1 + 1): for y in range(y0, y1 + 1): puti(x, y, z, id)
## Vier Wände ohne Boden und Decke
func walls(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, n: String) -> void:
	fill(x0, y0, z0, x1, y1, z0, n); fill(x0, y0, z1, x1, y1, z1, n); fill(x0, y0, z0, x0, y1, z1, n); fill(x1, y0, z0, x1, y1, z1, n)
func frei(x: int, y: int, z: int) -> bool: return at(x, y, z) == 0

func build(p: Plot) -> void:
	k = p.key; c = Karte.ch(k); rng.seed = hash(Vector3i(k.x, k.y, seed_value)); b = PackedByteArray(); b.resize(S * S * H); ht = PackedByteArray(); ht.resize(S * S); ht.fill(G); low = G; lamps = PackedInt32Array()
	if c == "~":
		_meer()
		if k == Vector2i(6, -1): _frachter()
		if k == Vector2i(6, 1): _steg()
	else:
		_boden()
		if c != "b": _strassen()
		else: _strand()
		match c:
			"V": _villa()
			"v": _villa_hq()
			"P": _park()
			"S": _wolkenkratzer()
			"O": _buero()
			"T": _vandervault()
			"B": _bank()
			"R": _altbau()
			"D": _laeden()
			"W": _siedlung()
			"H": _container()
			"L": _halle()
			"K": _kai()
			"h": _hafen_hq()
			"N": _neon()
			"n": _neon_hq()
			"C": _casino(); _casino_keller()
			"J": _juwelier()
			"X": _heim()
			"x": _nachbar()
			"M": _werkstatt()
			"Q": _wache()
			"A": _flugplatz()
			"G": _tankstelle()
			"F": _baustelle()
			"Y": _klinik()
		if c != "b": _laternen()
		_kanal()
	for i in b.size(): if _emit[b[i]] > 0: lamps.append(i)
	p.blocks = b; p.ht = ht; p.low = low; p.lamps = lamps

# ---------- Untergrund und Straßen ----------
func _boden() -> void:
	for x in S: for z in S:
		var w := int(2 * sin((x + k.x * 32) * .21) + 2 * cos((z + k.y * 32) * .17))
		for y in G + 1: b[(x * 32 + z) * 96 + y] = I.grund if y == 0 else I.fels if y < 15 + w else I.erde if y < G else I.gras

func _meer() -> void:
	for x in S: for z in S:
		var gx := x + k.x * 32; var gz := z + k.y * 32; var d := maxi(maxi(-192 - gx, gx - 191), maxi(-192 - gz, gz - 191)); var ost := k.x == 6
		var bo := maxi(8, (16 if ost else 23 - d / 2) - int(1.5 + 1.5 * sin(gx * .3) * cos(gz * .27)))
		for y in range(0, G - 1): b[(x * 32 + z) * 96 + y] = I.grund if y == 0 else I.fels if y < bo - 3 else I.sand if y <= bo else I.wasser
		ht[x * 32 + z] = maxi(bo, G - 2); low = mini(low, bo)

func _strassen() -> void:
	for i in 32: for w in 10:
		var rand := w == 0 or w == 9
		put(i, G, w, "gehweg" if rand else "asphalt"); put(w, G, i, "gehweg" if rand else "asphalt")
	fill(1, G, 1, 8, G, 8, "asphalt")
	for i in range(10, 32):
		if i in [10, 11, 30, 31]:
			for w in range(1, 9): put(i, G, w, "zebra_x"); put(w, G, i, "zebra_z")
		else: put(i, G, 4, "linie_xa"); put(i, G, 5, "linie_xb"); put(4, G, i, "linie_za"); put(5, G, i, "linie_zb")
	fill(9, G, 1, 9, G, 8, "asphalt"); fill(1, G, 9, 8, G, 9, "asphalt"); fill(0, G, 1, 0, G, 8, "asphalt"); fill(1, G, 0, 8, G, 0, "asphalt")
	if not c in "VvWPX": fill(10, G, 10, 31, G, 31, "gehweg")

func _laternen() -> void:
	for q: Array in [[10, 15], [10, 27], [15, 10], [27, 10]]:
		if frei(q[0], G + 1, q[1]) and frei(q[0], G + 4, q[1]) and at(q[0], G, q[1]) != 0:
			fill(q[0], G + 1, q[1], q[0], G + 4, q[1], "mast"); put(q[0], G + 5, q[1], "laterne")

func _kanal() -> void:
	# Abwasserkanal: unter zwei langen Straßen und einer Querstraße, Schächte an den Ecken
	var lang := k.y in [-3, 1]; var quer := k.x == 1 and k.y >= -3 and k.y <= 1
	if lang and k.x >= -4: fill(0, 16, 3, 31, 20, 7, "beton"); fill(0, 17, 4, 31, 19, 6, ""); fill(0, 17, 5, 31, 17, 5, ""); for x in range(4, 32, 12): put(x, 19, 3, "lampe")
	if quer and k.y != 1: fill(3, 16, 0 if k.y > -3 else 5, 7, 20, 31, "beton"); fill(4, 17, 0 if k.y > -3 else 5, 6, 19, 31, ""); for z in range(10, 32, 12): put(3, 19, z, "lampe")
	if lang and k.x >= -4 and posmod(k.x, 2) == 1: fill(20, 16, 7, 22, 20, 9, "beton"); fill(21, 17, 7, 21, 19, 8, ""); fill(21, 17, 9, 21, G, 9, "geruest"); fill(21, 17, 8, 21, 19, 8, "")
	if lang and k.x == -1: put(28, 17, 6, "kiste")
	if quer and k.y == -1: put(6, 17, 20, "kiste")

# ---------- Bausteine ----------
func palme(x: int, z: int, h := 0) -> void:
	if h == 0: h = ri(5, 7)
	if not frei(x, G + 1, z) or not frei(x, G + h + 1, z): return
	fill(x, G + 1, z, x, G + h, z, "palme")
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		for i in [1, 2]: if frei(x + d.x * i, G + h, z + d.y * i): put(x + d.x * i, G + h, z + d.y * i, "palmblatt")
func baum(x: int, z: int) -> void:
	var h := ri(4, 6)
	if not frei(x, G + 1, z): return
	for dx in range(-2, 3): for dz in range(-2, 3): for dy in range(h - 2, h + 2):
		var r := 2 if dy < h else 1
		if absi(dx) <= r and absi(dz) <= r and not (absi(dx) == r and absi(dz) == r and ch(.7)) and frei(x + dx, G + dy, z + dz): put(x + dx, G + dy, z + dz, "laub")
	fill(x, G + 1, z, x, G + h, z, "stamm")
func gruen(n: int, x0 := 10, z0 := 10, x1 := 31, z1 := 31) -> void:
	for i in n:
		var x := ri(x0, x1); var z := ri(z0, z1)
		if at(x, G, z) == I.gras and frei(x, G + 1, z): put(x, G + 1, z, "blume" if ch(.35) else "farn")
## Geldautomat in einer Wand mit Blick nach Norden (zur Straße)
func geld(x: int, z: int) -> void: put(x, G + 1, z, "automat"); put(x, G + 2, z, "stahl")
func aufzug(x: int, z: int, y1: int, dach: int) -> void: put(x, y1, z, "aufzug"); put(x, y1 + 1, z, "beton_dunkel"); put(x, dach, z, "aufzug"); put(x, dach + 1, z, "beton_dunkel")
func dachkram(x0: int, z0: int, x1: int, z1: int, y: int) -> void:
	for i in 3:
		var x := ri(x0 + 2, x1 - 4); var z := ri(z0 + 2, z1 - 4)
		if ch(.6): fill(x, y, z, x + ri(1, 2), y + 1, z + ri(1, 2), "wellblech")
		else: fill(x, y, z, x + 1, y, z + 2, "solar")
	if ch(.5): fill(x1 - 3, y, z1 - 3, x1 - 3, y + ri(4, 7), z1 - 3, "kran")
	if ch(.35): put(ri(x0 + 3, x1 - 3), y, ri(z0 + 3, z1 - 3), "kiste")
func bild(x: int, y: int, z: int, laengs_x: bool, n: int) -> void:
	# Reklame 4x4 auf dem Weltraster
	for i in 4: for j in 4: put(x + (i if laengs_x else 0), y + j, z + (0 if laengs_x else i), "reklame%d" % n)

## Turmkörper: Fassade außen, innen Leerstand (billig zu zeichnen, trotzdem zum Durchgraben)
func turm(x0: int, z0: int, x1: int, z1: int, y0: int, y1: int, n: String) -> void:
	fill(x0 + 1, y0, z0 + 1, x1 - 1, y1, z1 - 1, "kern"); walls(x0, y0, z0, x1, y1, z1, n)
func dach(x0: int, z0: int, x1: int, z1: int, y: int, n := "dachkies", rand := "beton_dunkel") -> void: fill(x0, y, z0, x1, y, z1, n); walls(x0, y, z0, x1, y + 1, z1, rand)
func lobby(x0: int, z0: int, x1: int, z1: int, h: int, bodn: String, wand: String) -> void:
	fill(x0, G, z0, x1, G, z1, bodn); fill(x0 + 1, G + 1, z0 + 1, x1 - 1, G + h, z1 - 1, ""); walls(x0, G + 1, z0, x1, G + h, z1, "glas")
	for x: int in [x0, x0 + 4, x1 - 4, x1]: for z: int in [z0, z0 + 4, z1 - 4, z1]: if x in [x0, x1] or z in [z0, z1]: fill(x, G + 1, z, x, G + h, z, wand)
	var m := (x0 + x1) / 2
	fill(m - 1, G + 1, z0, m + 1, G + 3, z0, ""); fill(m - 4, G + 1, z1 - 4, m + 4, G + h, z1 - 1, wand)
	for x in range(x0 + 3, x1 - 1, 4): for z in range(z0 + 3, z1 - 5, 4): put(x, G + h + 1, z, "lampe")
	fill(m - 3, G + 1, z0 + 6, m + 3, G + 1, z0 + 6, "tresen"); fill(x0 + 2, G + 1, z0 + 2, x0 + 2, G + 1, z0 + 5, "polster"); fill(x1 - 2, G + 1, z0 + 2, x1 - 2, G + 1, z0 + 5, "polster")

func _wolkenkratzer() -> void:
	var hoch := ri(9, 15); var f: String = pick(["fassade_glas", "fassade_glas", "fassade_dunkel", "fassade_dunkel", "fassade_stein", "fassade_gold"]); var w: String = {"fassade_glas": "marmor", "fassade_dunkel": "beton_dunkel", "fassade_stein": "putz_creme", "fassade_gold": "marmor_schwarz"}[f]
	fill(12, G, 12, 29, G, 29, "marmor"); lobby(12, 12, 29, 29, 7, pick(["marmor", "marmor_schwarz"]), w)
	var y := G + 8; fill(12, y - 1 + 0, 12, 29, y - 1, 29, w); for x in range(15, 28, 4): for z in range(15, 25, 4): put(x, y - 1, z, "lampe")
	var e1 := ri(3, 6); turm(12, 12, 29, 29, y, y + e1 * 4 - 1, f); y += e1 * 4; dach(12, 12, 29, 29, y, "dachkies", w)
	var a := 14 if ch(.6) else 12; var z2 := 29 - (a - 12); var rest := maxi(2, hoch - e1 - 2)
	if y + 4 + rest * 4 > 88: rest = (84 - y) / 4
	fill(a, y, a, z2, y + 3, z2, w); turm(a, a, z2, z2, y + 0, y + rest * 4 - 1, f); y += rest * 4; dach(a, a, z2, z2, y, "dachkies", w)
	if ch(.5) and y < 78:
		turm(16, 16, 25, 25, y, y + 7, f); y += 8; dach(16, 16, 25, 25, y, "dachkies", w); aufzug(20, 25, G + 1, y + 1); put(20, y + 3, 25, "neon_cyan"); aufbau_oben(16, 25, y)
	else: aufzug(20, 25, G + 1, y + 1); dachkram(a, a, z2, z2, y + 1); aufbau_oben(a, z2, y)
	fill(19, G + 1, 23, 21, G + 3, 24, ""); fill(19, G + 1, 25, 19, G + 3, 25, w); fill(21, G + 1, 25, 21, G + 3, 25, w)
	if ch(.55): geld(14, 12)
	if f == "fassade_dunkel": var n: String = pick(["neon_pink", "neon_cyan"]); walls(12, G + 8, 12, 29, G + 8, 29, n)
func aufbau_oben(x0: int, x1: int, y: int) -> void:
	if y > 84: return
	if ch(.5): fill(x1 - 2, y + 1, x1 - 2, x1 - 2, mini(y + ri(5, 9), 94), x1 - 2, "kran"); put(x1 - 2, mini(y + 10, 95), x1 - 2, "neon_pink")
	elif x1 - x0 >= 9: # Landeplatz
		var m := (x0 + x1) / 2; fill(m - 3, y, m - 3, m + 3, y, m + 3, "asphalt"); fill(m - 1, y, m - 2, m - 1, y, m + 2, "neon_gelb"); fill(m + 1, y, m - 2, m + 1, y, m + 2, "neon_gelb"); put(m, y, m, "neon_gelb")

func _buero() -> void:
	var fl := ri(4, 7); var f: String = pick(["fassade_stein", "fassade_stein", "fassade_ziegel", "fassade_glas", "fassade_hotel"]); var w: String = {"fassade_stein": "putz_creme", "fassade_ziegel": "ziegel", "fassade_glas": "beton", "fassade_hotel": "putz_weiss"}[f]
	lobby(12, 12, 29, 29, 3, "marmor", w); fill(12, G + 4, 12, 29, G + 4, 29, w); for x in range(15, 28, 4): for z in range(15, 25, 4): put(x, G + 4, z, "lampe")
	turm(12, 12, 29, 29, G + 4, G + 3 + fl * 4, f); fill(13, G + 4, 13, 28, G + 4, 28, w); for x in range(15, 28, 4): for z in range(15, 25, 4): put(x, G + 4, z, "lampe")
	var y := G + 4 + fl * 4; dach(12, 12, 29, 29, y, "dachkies", w); aufzug(20, 25, G + 1, y + 1); fill(19, G + 1, 23, 21, G + 3, 24, ""); dachkram(12, 12, 29, 22, y + 1)
	if ch(.6): geld(26, 12)
	if ch(.5) and k.x % 2 == 0: bild(16, y + 1, 12, true, ri(1, 4))

func _altbau() -> void:
	# Zwei Häuser mit Läden unten und Feuerleiter
	for h in 2:
		var x0 := 12 if h == 0 else 22; var x1 := x0 + (9 if h == 0 else 9); var fl := ri(2, 5); var zieg := ch(.7); var f := "fassade_ziegel" if zieg else "fassade_stein"; var w: String = pick(["ziegel", "klinker", "ziegel"]) if zieg else "putz_creme"
		turm(x0, 12, x1, 29, G + 4, G + 3 + fl * 4, f); fill(x0, G, 12, x1, G + 4, 29, w); fill(x0 + 1, G + 1, 13, x1 - 1, G + 3, 24, ""); fill(x0 + 1, G, 13, x1 - 1, G, 24, "holz")
		fill(x0 + 1, G + 1, 12, x1 - 1, G + 3, 12, "glas"); fill(x0 + 4, G + 1, 12, x0 + 5, G + 3, 12, ""); put(x0 + 3, G + 4, 17, "lampe"); put(x0 + 6, G + 4, 21, "lampe")
		for x in range(x0 + 1, x1): put(x, G + 4, 11, pick(["cont_rot", "cont_gruen", "putz_weiss"]) if x % 2 else "putz_weiss")
		var y := G + 4 + fl * 4; dach(x0, 12, x1, 29, y, "dachkies", w); if fl > 2: dachkram(x0, 12, x1, 29, y + 1)
		if h == 0: put(x0 + 2, G + 1, 19, "kasse"); fill(x0 + 1, G + 1, 19, x0 + 1, G + 1, 19, "tresen"); fill(x0 + 3, G + 1, 19, x0 + 6, G + 1, 19, "tresen"); fill(x1 - 1, G + 1, 14, x1 - 1, G + 2, 17, "holz")
		else: put(x0 + 4, G + 1, 23, "kiste"); fill(x0 + 1, G + 1, 23, x0 + 2, G + 1, 23, "polster")
		fill(11 if h == 0 else 31, G + 1, 22, 11 if h == 0 else 31, y + 1, 22, "geruest"); 
		if h == 0:
			for yy in range(G + 5, y, 4): fill(11, yy, 20, 11, yy, 24, "geruest")
		elif ch(.6): for yy in range(G + 6, G + 10): put(x0, yy, 11, "neon_pink" if k.x % 2 else "neon_cyan")
	if ch(.5): geld(20, 12)

func _laeden() -> void:
	# Ladenzeile: drei bunte Häuser, das mittlere ist ein Kiosk mit Kasse
	var farben := ["putz_rosa", "putz_mint", "putz_gelb", "putz_weiss", "putz_creme", "klinker", "ziegel_weiss"]; farben.shuffle()
	for h in 3:
		var x0: int = [11, 18, 25][h]; var x1 := x0 + 6; var w: String = farben[(h + absi(k.x * 3 + k.y)) % 7]; var fl: int = [1, 2, 1, 3][absi(k.x + h * 3 + k.y) % 4]; var y := G + 4 * fl
		fill(x0, G, 12, x1, y + 4 - 4, 26, w); fill(x0 + 1, G + 1, 13, x1 - 1, G + 3, 25, ""); fill(x0 + 1, G, 13, x1 - 1, G, 25, pick(["holz", "marmor", "parkett"]))
		fill(x0 + 1, G + 1, 12, x1 - 1, G + 3, 12, "glas"); fill(x0 + 3, G + 1, 12, x0 + 3, G + 2, 12, "")
		if fl > 1: walls(x0, G + 4, 12, x1, y - 1, 26, w); for yy in range(G + 5, y, 4): for x: int in [x0 + 1, x0 + 2, x0 + 4, x0 + 5]: fill(x, yy, 12, x, yy + 1, 12, "glas")
		dach(x0, 12, x1, 26, y, "dachkies", w); put(x0 + 3, G + 4, 17, "lampe"); put(x0 + 3, G + 4, 22, "lampe")
		var n: String = ["neon_pink", "neon_gelb", "neon_cyan"][h]; fill(x0 + 1, G + 4, 11, x1 - 1, G + 4, 11, n)
		if h == 1: put(x0 + 3, G + 1, 20, "kasse"); fill(x0 + 1, G + 1, 20, x0 + 2, G + 1, 20, "tresen"); fill(x0 + 4, G + 1, 20, x0 + 4, G + 1, 20, "tresen"); fill(x0 + 1, G + 1, 24, x1 - 1, G + 2, 24, "holz")
		elif ch(.5): fill(x0 + 1, G + 1, 23, x1 - 1, G + 1, 23, "tresen"); put(x0 + 1, G + 1, 15, "polster"); put(x1 - 1, G + 1, 15, "polster")
		else: fill(x0 + 1, G + 1, 16, x0 + 1, G + 2, 22, "holz"); fill(x1 - 1, G + 1, 16, x1 - 1, G + 2, 22, "holz"); if ch(.5): put(x0 + 3, G + 1, 24, "kiste")
	geld(24, 12) if ch(.6) else null
	fill(11, G + 1, 29, 30, G + 1, 29, "hecke"); if ch(.4): bild(16, G + 9 if at(18, G + 8, 12) else G + 5, 14, true, ri(1, 4))
	if ch(.5): palme(12, 10); palme(29, 10)

func _siedlung() -> void:
	for h in 2:
		var x := 12 + h * 10; var z := 13; var w: String = pick(["putz_creme", "putz_weiss", "putz_mint", "ziegel_weiss", "putz_gelb"]); var x1 := x + 8; var z1 := z + 9
		fill(x, G, z, x1, G, z1, "parkett"); walls(x, G + 1, z, x1, G + 4, z1, w)
		for s: int in [x + 2, x + 6]: fill(s, G + 2, z, s, G + 3, z, "glas"); fill(s, G + 2, z1, s, G + 3, z1, "glas")
		for s: int in [z + 3, z + 6]: fill(x, G + 2, s, x, G + 3, s, "glas"); fill(x1, G + 2, s, x1, G + 3, s, "glas")
		fill(x + 4, G + 1, z, x + 4, G + 2, z, ""); fill(x, G + 5, z, x1, G + 5, z1, "holz"); put(x + 4, G + 5, z + 5, "lampe")
		for i in 5: fill(x - (1 if h == 0 else 0), G + 5 + i, z + i - 1, x1 + (1 if h else 0), G + 5 + i, z + i - 1, "dachziegel"); fill(x - (1 if h == 0 else 0), G + 5 + i, z1 - i + 1, x1 + (1 if h else 0), G + 5 + i, z1 - i + 1, "dachziegel"); fill(x, G + 5 + i, z + i, x, G + 5 + i, z1 - i, w); fill(x1, G + 5 + i, z + i, x1, G + 5 + i, z1 - i, w)
		fill(x, G + 10, z + 4, x1, G + 10, z1 - 4, "dachziegel"); fill(x + 1, G + 6, z + 7, x + 1, G + 11, z + 7, "ziegel")
		fill(x + 1, G + 1, z1 - 1, x + 3, G + 1, z1 - 1, "polster"); put(x1 - 1, G + 1, z1 - 1, "kiste" if ch(.4) else "holz")
		fill(x + 4, G, 10, x + 4, G, z - 1, "gehweg")
	for i in range(11, 32): if i != 16 and i != 26: put(i, G + 1, 11, "hecke")
	fill(11, G + 1, 25, 31, G + 1, 25, "hecke"); baum(14, 28); baum(27, 28); baum(20, 29); gruen(40)

func _villa() -> void:
	var w: String = pick(["putz_weiss", "putz_creme", "putz_weiss", "marmor"]); var ak: String = pick(["holz", "beton_dunkel", "klinker"])
	walls(11, G + 1, 11, 31, G + 2, 31, "hecke"); fill(15, G + 1, 11, 18, G + 2, 11, ""); fill(15, G, 10, 18, G, 14, "gehweg"); fill(15, G + 1, 11, 15, G + 3, 11, ak); fill(18, G + 1, 11, 18, G + 3, 11, ak)
	fill(13, G, 15, 28, G, 23, "parkett"); walls(13, G + 1, 15, 28, G + 3, 23, w); fill(13, G + 4, 14, 29, G + 4, 24, "beton"); fill(20, G + 1, 23, 27, G + 3, 23, "glas"); fill(23, G + 1, 23, 24, G + 3, 23, ""); fill(20, G + 2, 15, 26, G + 3, 15, "glas"); fill(16, G + 1, 15, 17, G + 3, 15, "")
	for q: Array in [[17, 19], [24, 19]]: put(q[0], G + 4, q[1], "lampe")
	fill(18, G + 5, 16, 28, G + 7, 24, w); fill(19, G + 5, 17, 27, G + 7, 23, ""); fill(19, G + 5, 24, 27, G + 7, 24, "glas"); fill(18, G + 6, 18, 18, G + 7, 22, "glas"); fill(17, G + 8, 15, 29, G + 8, 25, "beton"); fill(17, G + 5, 16, 17, G + 7, 16, ak); put(23, G + 8, 20, "lampe")
	fill(14, G + 1, 21, 17, G + 1, 22, "polster"); put(26, G + 1, 17, "kiste" if ch(.6) else "tresen"); fill(13, G + 1, 24, 13, G + 5, 24, "geruest")
	fill(19, G, 26, 28, G, 30, "poolfliese"); fill(20, G - 2, 27, 27, G, 29, "poolfliese"); fill(20, G - 1, 27, 27, G - 1, 29, "wasser"); fill(20, G, 27, 27, G, 29, ""); 
	palme(13, 28); palme(30, 13); palme(13, 13); baum(15, 28) if ch(.5) else null; gruen(18)

func _park() -> void:
	fill(20, G, 10, 21, G, 31, "gehweg"); fill(10, G, 20, 31, G, 21, "gehweg"); fill(17, G, 17, 24, G, 24, "gehweg")
	fill(18, G, 18, 23, G, 23, "marmor"); fill(19, G - 1, 19, 22, G - 1, 22, "poolfliese"); fill(19, G, 19, 22, G, 22, "wasser"); fill(20, G, 20, 21, G + 2, 21, "marmor"); put(20, G + 3, 20, "wasser")
	for q: Array in [[13, 13], [28, 13], [13, 28], [28, 28], [16, 25], [25, 16], [12, 23], [29, 25]]: baum(q[0], q[1])
	for q: Array in [[16, 19], [16, 22], [25, 19], [25, 22]]: put(q[0], G + 1, q[1], "holz")
	gruen(90)

func _container() -> void:
	fill(10, G, 10, 31, G, 31, "asphalt")
	for ix in 4: for iz in 2:
		var x := 11 + ix * 5; var z := 12 + iz * 10
		for l in ri(0, 3):
			var y := G + 1 + l * 3; var f: String = pick(["cont_rot", "cont_blau", "cont_gelb", "cont_gruen"]); fill(x, y, z, x + 2, y + 2, z + 7, f); fill(x + 1, y + 1, z + 1, x + 1, y + 1, z + 6, "")
			if ch(.4): fill(x + 1, y, z, x + 1, y + 1, z, ""); put(x + 1, y, z + 5, "kiste" if ch(.6) else "holz"); fill(x + 1, y, z + 1, x + 1, y + 1, z + 4, "")
	fill(30, G + 1, 12, 30, G + 9, 12, "geruest"); if ch(.4): _kran_turm(26, 21, G + 34)

func _kran_turm(x: int, z: int, y: int) -> void:
	fill(x - 1, G, z - 1, x + 2, G + 1, z + 2, "beton"); fill(x, G + 2, z, x + 1, y, z + 1, "kran"); fill(3, y + 1, z, 31, y + 1, z, "kran"); fill(x - 3, y + 2, z, x + 1, y + 2, z, "kran"); fill(30, y - 1, z, 31, y, z, "beton"); fill(x - 2, y - 1, z, x - 1, y, z + 1, "cont_gelb"); fill(8, y - 9, z, 8, y, z, "mast"); fill(7, y - 11, z - 1, 9, y - 10, z + 1, "cont_rot"); put(3, y + 2, z, "neon_pink")

func _halle() -> void:
	var w: String = pick(["wellblech", "cont_blau", "cont_rot", "wellblech", "ziegel"]); fill(10, G, 10, 31, G, 31, "asphalt"); fill(12, G, 13, 30, G, 29, "beton"); walls(12, G + 1, 13, 30, G + 7, 29, w); walls(12, G + 6, 13, 30, G + 6, 29, "glas"); fill(12, G + 8, 13, 30, G + 8, 29, "wellblech"); fill(18, G + 1, 13, 23, G + 5, 13, "")
	for x: int in [15, 27]: for z in range(16, 28): if z % 5: put(x, G + 1, z, pick(["holz", "stahl", "holz", "cont_rot"])); if ch(.4): put(x, G + 2, z, pick(["holz", "kiste", "wellblech"]))
	for q: Array in [[16, 18], [26, 18], [21, 24]]: put(q[0], G + 8, q[1], "lampe")
	put(21, G + 1, 27, "werkbank"); put(20, G + 1, 28, "kiste"); fill(29, G + 1, 28, 29, G + 8, 28, "geruest"); put(29, G + 8, 28, "geruest")
	if ch(.4): fill(10, G + 1, 30, 11, G + 3, 31, "cont_gruen")

func _kai() -> void:
	fill(10, G, 10, 31, G, 31, "beton"); fill(28, G, 10, 31, G, 31, "asphalt"); for z in range(12, 32, 5): put(31, G + 1, z, "stahl")
	# Portalkran über dem Wasser
	for q: Array in [[14, 14], [24, 14], [14, 26], [24, 26]]: fill(q[0], G + 1, q[1], q[0], G + 18, q[1], "kran")
	fill(12, G + 19, 14, 31, G + 19, 14, "kran"); fill(12, G + 19, 26, 31, G + 19, 26, "kran"); for x in range(12, 32, 3): fill(x, G + 19, 15, x, G + 19, 25, "kran")
	fill(18, G + 17, 18, 21, G + 19, 21, "cont_gelb"); fill(20, G + 9, 20, 20, G + 16, 20, "mast"); fill(17, G + 6, 18, 23, G + 8, 21, pick(["cont_blau", "cont_rot"]))
	fill(26, G + 1, 28, 29, G + 1, 30, "holz"); put(12, G + 1, 29, "kiste"); fill(11, G + 1, 11, 13, G + 3, 13, "cont_gruen")

func _hafen_hq() -> void:
	# Hauptquartier der Krake: Festung aus Containern mit Halle
	fill(10, G, 10, 31, G, 31, "asphalt"); walls(11, G + 1, 11, 31, G + 3, 31, "wellblech"); fill(19, G + 1, 11, 23, G + 3, 11, ""); fill(14, G + 1, 20, 28, G + 6, 29, "ziegel"); fill(15, G + 1, 21, 27, G + 5, 28, ""); fill(15, G, 21, 27, G, 28, "holz"); fill(19, G + 1, 20, 22, G + 3, 20, "")
	fill(16, G + 4, 20, 17, G + 5, 20, "glas"); fill(25, G + 4, 20, 26, G + 5, 20, "glas"); put(18, G + 6, 25, "lampe"); put(24, G + 6, 25, "lampe"); put(26, G + 1, 27, "tresor"); put(25, G + 1, 27, "tresor"); put(16, G + 1, 27, "werkbank"); put(17, G + 1, 27, "kiste"); fill(20, G + 1, 25, 22, G + 1, 25, "tresen")
	fill(12, G + 1, 13, 14, G + 3, 17, "cont_rot"); fill(27, G + 1, 13, 29, G + 3, 17, "cont_blau"); fill(12, G + 4, 13, 14, G + 6, 17, "cont_gelb"); fill(17, G + 1, 15, 17, G + 1, 17, "holz"); fill(25, G + 1, 15, 25, G + 1, 17, "holz"); fill(15, G + 1, 17, 15, G + 6, 17, "geruest")
	fill(14, G + 7, 20, 28, G + 7, 20, "ziegel"); fill(21, G + 7, 25, 21, G + 13, 25, "fahnenmast"); put(12, G + 4, 12, "kamera"); put(30, G + 4, 12, "kamera"); fill(29, G + 1, 24, 29, G + 6, 24, "geruest")

func _neon() -> void:
	# Hotel im Strandstil mit Neonband, dahinter Pool
	var w: String = pick(["putz_rosa", "putz_mint", "putz_gelb", "putz_weiss"]); var n: String = {"putz_rosa": "neon_cyan", "putz_mint": "neon_pink", "putz_gelb": "neon_pink", "putz_weiss": "neon_gelb"}[w]; var fl := ri(2, 6); var a := 12; var e := 29
	fill(a, G, 12, e, G + 4, 23, w); fill(a + 1, G + 1, 13, e - 1, G + 3, 22, ""); fill(a + 1, G, 13, e - 1, G, 22, "marmor"); fill(a + 1, G + 1, 12, e - 1, G + 3, 12, "glas"); fill(19, G + 1, 12, 22, G + 3, 12, ""); fill(19, G + 1, 23, 22, G + 3, 23, "")
	for x in range(a + 3, e, 4): put(x, G + 4, 16, "lampe"); put(x, G + 4, 20, "lampe")
	turm(a, 12, e, 23, G + 4, G + 3 + fl * 4, "fassade_hotel"); fill(a + 1, G + 4, 13, e - 1, G + 4, 22, w); for x in range(a + 3, e, 4): put(x, G + 4, 16, "lampe")
	walls(a, G + 4, 12, e, G + 4, 23, n); var y := G + 4 + fl * 4; dach(a, 12, e, 23, y, "dachkies", w); walls(a, y + 1, 12, e, y + 1, 23, n)
	fill(20, y + 1, 12, 21, mini(y + 7, 94), 12, w); fill(20, y + 2, 11, 21, mini(y + 6, 93), 11, n); fill(a + 1, G + 1, 19, a + 5, G + 1, 19, "tresen"); fill(e - 4, G + 1, 15, e - 1, G + 1, 15, "polster"); put(e - 2, G + 1, 21, "roulette" if ch(.2) else "polster")
	aufzug(16, 22, G + 1, y + 1)
	fill(13, G, 25, 28, G, 31, "dielen"); fill(16, G - 2, 26, 25, G, 30, "poolfliese"); fill(17, G - 1, 27, 24, G - 1, 29, "wasser"); fill(17, G, 27, 24, G, 29, ""); palme(12, 26); palme(29, 26); palme(12, 10, 6); palme(20, 10, 7); palme(29, 10, 6)
	if ch(.4): geld(27, 12)

func _neon_hq() -> void:
	# Club „Schnappatmung“ von Lady Lametta
	fill(11, G, 12, 30, G + 8, 30, "beton_dunkel"); fill(12, G + 1, 13, 29, G + 6, 29, ""); fill(12, G, 13, 29, G, 29, "marmor_schwarz"); fill(16, G, 16, 25, G, 24, "tanzflaeche"); fill(19, G + 1, 12, 22, G + 4, 12, "")
	walls(11, G + 6, 12, 30, G + 6, 30, "neon_pink"); walls(11, G + 1, 12, 30, G + 1, 30, "neon_cyan"); fill(19, G + 1, 12, 22, G + 4, 12, ""); bild(12, G + 2 + 2 - 0, 11, true, 4); bild(24, G + 4, 11, true, 4); fill(16, G + 5, 11, 23, G + 5, 11, "neon_pink")
	fill(18, G + 1, 27, 23, G + 1, 28, "dielen"); put(20, G + 2, 27, "dj"); put(21, G + 2, 27, "dj"); fill(13, G + 1, 15, 13, G + 1, 25, "tresen"); fill(28, G + 1, 15, 28, G + 1, 25, "polster"); for q: Array in [[14, 18], [14, 22], [27, 18], [27, 22]]: put(q[0], G + 7, q[1], "neon_pink")
	fill(24, G + 1, 27, 29, G + 5, 27, "beton_dunkel"); fill(25, G + 1, 27, 25, G + 2, 27, ""); put(28, G + 1, 28, "tresor"); put(27, G + 1, 29, "tresor"); put(29, G + 1, 28, "kiste"); fill(12, G + 1, 29, 12, G + 8, 29, "geruest"); put(12, G + 8, 29, "geruest")
	walls(11, G + 9, 12, 30, G + 9, 30, "beton_dunkel"); fill(20, G + 9, 22, 20, G + 15, 22, "fahnenmast"); put(18, G + 5, 12, "kamera"); palme(11, 10, 6); palme(30, 10, 6)

func _casino() -> void:
	fill(11, G, 12, 30, G + 9, 28, "marmor"); fill(12, G + 1, 13, 29, G + 6, 27, ""); fill(12, G, 13, 29, G, 27, "teppich"); fill(18, G + 1, 12, 23, G + 5, 12, ""); fill(12, G + 7, 13, 29, G + 8, 27, "marmor"); walls(11, G + 8, 12, 30, G + 8, 28, "neon_gelb"); walls(11, G + 7, 12, 30, G + 7, 28, "gold")
	for q: Array in [[14, 16], [18, 16], [23, 16], [27, 16], [14, 21], [27, 21]]: put(q[0], G + 1, q[1], "roulette")
	for x in range(14, 29, 5): put(x, G + 7, 17, "lampe"); put(x, G + 7, 23, "lampe")
	fill(17, G + 1, 25, 24, G + 1, 25, "tresen"); put(20, G + 1, 25, "kasse"); put(13, G + 1, 26, "automat"); put(14, G + 1, 26, "automat"); fill(16, G + 10, 12, 25, G + 15, 13, "marmor_schwarz"); fill(16, G + 11, 11, 25, G + 14, 11, "neon_gelb"); fill(17, G + 12, 11, 24, G + 13, 11, "gold")
	for x: int in [16, 25]: fill(x, G + 1, 10, x, G + 7, 11, "marmor")
	walls(11, G + 10, 12, 30, G + 10, 28, "marmor"); palme(12, 10, 7); palme(29, 10, 7); fill(12, G, 30, 29, G, 31, "gras")

func _casino_keller() -> void:
	# Unter dem Casino: Vorraum mit Aufzug, dahinter der Tresor
	fill(12, 16, 14, 29, 22, 25, "beton_dunkel"); fill(23, 17, 15, 28, 21, 24, ""); fill(13, 17, 15, 21, 21, 24, ""); fill(13, 16, 15, 28, 16, 24, "marmor_schwarz"); fill(22, 17, 15, 22, 21, 24, "bunker"); fill(22, 17, 19, 22, 18, 20, "stahltuer")
	for z in [16, 18, 21, 23]: put(14, 17, z, "tresor"); put(14, 18, z, "gold")
	for q: Array in [[17, 19], [26, 19]]: put(q[0], 22, q[1], "lampe")
	aufzug(28, 24, 17, G + 1); fill(28, 19, 24, 28, 21, 24, "beton_dunkel"); put(24, 21, 15, "kamera"); put(16, 21, 24, "kamera")

func _juwelier() -> void:
	# Juwelier „Blendwerk“: vorn Marmor und Vitrinen, Glasdach, hinten der Tresorraum
	fill(12, G, 13, 29, G, 28, "marmor_schwarz"); walls(12, G + 1, 13, 29, G + 5, 28, "putz_weiss"); fill(13, G + 1, 13, 28, G + 3, 13, "glas"); fill(19, G + 1, 13, 21, G + 3, 13, ""); fill(12, G + 6, 13, 29, G + 6, 28, "marmor"); fill(16, G + 6, 16, 25, G + 6, 20, "glas"); walls(12, G + 5, 13, 29, G + 5, 28, "neon_cyan"); walls(12, G + 7, 13, 29, G + 7, 28, "marmor_schwarz")
	fill(12, G + 1, 22, 29, G + 5, 22, "putz_weiss"); fill(26, G + 1, 22, 26, G + 2, 22, "stahltuer")
	for q: Array in [[14, 15], [14, 18], [17, 17], [23, 17], [27, 15], [27, 18]]: put(q[0], G + 1, q[1], "vitrine")
	fill(17, G + 1, 20, 23, G + 1, 20, "tresen"); put(20, G + 1, 20, "kasse"); put(13, G + 4, 14, "kamera"); put(28, G + 4, 21, "kamera"); put(13, G + 4, 27, "kamera")
	for q: Array in [[14, 26], [16, 26], [18, 26]]: put(q[0], G + 1, q[1], "tresor")
	put(20, G + 6, 14, "lampe"); put(15, G + 6, 25, "lampe"); put(24, G + 6, 25, "lampe"); fill(21, G + 1, 27, 24, G + 2, 27, "holz"); fill(12, G + 1, 29, 12, G + 7, 29, "geruest"); fill(14, G + 8, 13, 27, G + 8, 13, "neon_gelb"); fill(12, G, 29, 29, G, 31, "gehweg")

func _frachter() -> void:
	# Frachter „Fette Berta“ am Kai
	for z in range(1, 31):
		var e := 0 if z > 5 and z < 28 else 6 - z if z <= 5 else z - 27; var a := 4 + e / 2; var b2 := 15 - e / 2
		fill(a, 17, z, b2, 25, z, "cont_rot" if z % 9 else "stahl"); fill(a + 1, 19, z, b2 - 1, 24, z, "" if z > 3 and z < 29 else "stahl"); fill(a, 26, z, b2, 26, z, "dielen"); put(a, 27, z, "stahl"); put(b2, 27, z, "stahl")
	fill(5, 18, 4, 14, 18, 28, "stahl"); fill(0, G, 14, 3, G, 15, "dielen"); put(3, G + 1, 14, "geruest"); put(3, G + 2, 14, "geruest"); put(3, G + 1, 15, "geruest"); put(3, G + 2, 15, "geruest"); put(4, 27, 14, ""); put(4, 27, 15, "")
	fill(5, 27, 22, 14, 33, 28, "putz_weiss"); fill(6, 27, 23, 13, 32, 27, ""); fill(5, 31, 22, 14, 32, 22, "glas"); fill(9, 27, 22, 10, 29, 22, ""); fill(5, 34, 22, 14, 34, 28, "stahl"); fill(9, 34, 26, 10, 38, 27, "cont_gelb"); put(9, 33, 24, "lampe"); fill(6, 30, 25, 13, 30, 27, "holz"); put(12, 27, 26, "tresor"); put(7, 27, 26, "tresor")
	for q: Array in [[6, 6, "cont_blau"], [11, 6, "cont_gruen"], [6, 14, "cont_gelb"], [11, 15, "cont_blau"]]: fill(q[0], 27, q[1], q[0] + 2, 29, q[1] + 5, q[2])
	fill(9, 25, 12, 10, 26, 13, ""); fill(9, 19, 11, 9, 26, 11, "geruest"); for z in range(6, 26, 4): put(7, 19, z, "tresor" if z in [6, 22] else "ware"); put(12, 19, z, "ware"); put(9, 25, z, "lampe")

func _steg() -> void:
	# Krummer Steg: hier legen die Schmuggelboote an, direkt über dem Ende des alten Kanals
	fill(0, G, 14, 6, G, 17, "dielen"); fill(5, G, 11, 8, G, 17, "dielen"); fill(8, G, 11, 13, G, 13, "dielen")
	for q: Array in [[2, 14], [2, 17], [6, 17], [8, 17], [5, 11], [13, 11], [13, 13], [9, 13]]: fill(q[0], 14, q[1], q[0], G - 1, q[1], "stamm")
	fill(1, G + 1, 17, 2, G + 1, 17, "ware"); put(1, G + 2, 17, "ware"); put(6, G + 1, 11, "kiste"); fill(13, G + 1, 11, 13, G + 3, 11, "mast"); put(13, G + 4, 11, "laterne"); fill(4, G - 2, 18, 4, G, 18, "geruest"); fill(10, G - 2, 14, 10, G, 14, "geruest")

func _strand() -> void:
	fill(0, G, 0, 31, G, 9, "asphalt")
	for i in 32: put(i, G, 0, "gehweg"); put(i, G, 9, "gehweg"); put(i, G, 4, "linie_xa"); put(i, G, 5, "linie_xb")
	var ostkante := k.x == 5 and k.y < 5
	if ostkante: _strassen()
	elif k.y == 5: fill(1, G, 1, 8, G, 8, "asphalt")
	if k.y == 5 and posmod(k.x, 3) == 0 and k.x < 5: fill(13, G + 1, 3, 13, G + 1, 6, "rampe")
	for x in range(10 if ostkante else 0, 32): for z in range(10, 32):
		var t := (x - 14) if ostkante else (z - 14); var y := G - clampi(t / 5, 0, 4) if t > 0 else G
		if t < 0: put(x, G, z, "dielen"); continue
		fill(x, y - 1, z, x, y, z, "sand"); if y < G: fill(x, y + 1, z, x, G, z, "")
		if y < G - 2: fill(x, y + 1, z, x, G - 2, z, "wasser")
	for i in 4:
		var x := ri(12, 29); var z := ri(16, 19)
		if not ostkante: put(x, G + 1, z, "polster"); fill(x + 1, G + 1, z, x + 1, G + 2, z, "mast"); fill(x, G + 3, z - 1, x + 2, G + 3, z + 1, pick(["cont_rot", "cont_blau", "cont_gelb", "putz_weiss"]))
	for x: int in [2, 13, 24]: palme(x, 12, 7) if not ostkante else palme(12, x + 5, 7)
	if posmod(k.x, 3) == 0 and not ostkante: fill(18, G + 1, 11, 23, G + 1, 13, "tresen"); fill(19, G + 1, 12, 22, G + 1, 12, ""); for x: int in [17, 24]: fill(x, G + 1, 11, x, G + 3, 11, "palme"); fill(x, G + 1, 14, x, G + 3, 14, "palme")
	if posmod(k.x, 3) == 0 and not ostkante: fill(16, G + 4, 10, 25, G + 4, 15, "dachziegel"); put(20, G + 3, 12, "lampe")
	if posmod(k.x, 3) == 1 and not ostkante: fill(14, G, 14, 17, G, 31, "dielen"); for z in range(18, 32, 4): put(14, G + 1, z, "mast"); put(17, G + 1, z, "mast"); put(14, G + 2, 30, "laterne")

# ---------- Besondere Orte ----------
func _heim() -> void:
	fill(10, G, 10, 31, G, 31, "gehweg"); fill(11, G, 11, 31, G, 31, "dachkies"); walls(11, G + 1, 11, 31, G + 2, 31, "zaun"); fill(17, G + 1, 11, 22, G + 2, 11, "")
	# Wohnwagen
	fill(25, G + 1, 13, 30, G + 1, 17, "stahl"); fill(25, G + 1, 13, 30, G + 4, 17, "putz_mint"); fill(26, G + 1, 14, 29, G + 3, 16, ""); fill(26, G, 14, 29, G, 16, "parkett"); fill(25, G + 1, 15, 25, G + 2, 15, ""); fill(27, G + 2, 13, 28, G + 3, 13, "glas"); fill(27, G + 2, 17, 28, G + 3, 17, "glas"); put(27, G + 4, 15, "lampe"); walls(25, G + 1, 13, 30, G + 1, 17, "putz_weiss"); fill(25, G + 1, 15, 25, G + 2, 15, "")
	fill(29, G + 1, 14, 29, G + 1, 15, "polster"); put(28, G + 1, 16, "kiste"); put(26, G + 1, 16, "werkbank")
	put(24, G + 1, 19, "polster"); put(23, G + 1, 20, "holz"); palme(29, 20, 6); put(28, G + 1, 28, "holz"); put(29, G + 1, 28, "holz"); put(29, G + 2, 28, "holz")
func _nachbar() -> void:
	fill(11, G, 11, 31, G, 31, "dachkies"); walls(11, G + 1, 11, 31, G + 2, 31, "zaun"); fill(17, G + 1, 11, 22, G + 2, 11, ""); fill(14, G + 1, 24, 14, G + 3, 29, "ziegel"); fill(15, G + 1, 29, 20, G + 2, 29, "ziegel"); put(24, G + 1, 14, "schild"); gruen(10)
func _werkstatt() -> void:
	fill(10, G, 10, 31, G, 31, "asphalt"); fill(12, G, 14, 30, G, 29, "beton"); walls(12, G + 1, 14, 30, G + 5, 29, "wellblech"); fill(12, G + 6, 14, 30, G + 6, 29, "wellblech"); walls(12, G + 5, 14, 30, G + 5, 29, "neon_gelb"); fill(13, G + 1, 14, 20, G + 4, 14, ""); fill(22, G + 1, 15, 22, G + 5, 28, "wellblech"); fill(22, G + 1, 19, 22, G + 3, 20, ""); fill(24, G + 2, 14, 28, G + 3, 14, "glas"); fill(26, G + 1, 14, 26, G + 3, 14, "")
	fill(24, G + 1, 18, 28, G + 1, 18, "tresen"); put(25, G + 1, 28, "werkbank"); fill(27, G + 1, 27, 29, G + 2, 28, "holz"); put(23, G + 1, 28, "kiste"); fill(14, G + 1, 28, 19, G + 2, 28, "stahl"); for q: Array in [[16, 18], [16, 24], [26, 21]]: put(q[0], G + 6, q[1], "lampe")
	bild(16, G + 7, 14, true, 2); fill(29, G + 1, 11, 30, G + 1, 12, "stahl")
func _wache() -> void:
	fill(10, G, 10, 31, G, 14, "asphalt"); fill(12, G, 15, 29, G, 29, "marmor"); fill(12, G + 1, 15, 29, G + 12, 29, "fassade_stein"); fill(13, G + 1, 16, 28, G + 3, 28, ""); fill(12, G + 1, 15, 29, G + 3, 15, "glas"); fill(19, G + 1, 15, 22, G + 3, 15, ""); dach(12, 15, 29, 29, G + 13, "dachkies", "beton"); fill(12, G + 4, 14, 29, G + 4, 14, "neon_cyan"); fill(16, G + 1, 21, 25, G + 1, 21, "tresen"); put(15, G + 4, 19, "lampe"); put(26, G + 4, 19, "lampe"); put(20, G + 4, 25, "lampe"); put(19, G + 4, 15, "kamera"); put(22, G + 4, 15, "kamera")
	fill(24, G + 1, 25, 28, G + 3, 25, "geruest"); fill(17, G + 13, 19, 23, G + 13, 25, "asphalt"); fill(19, G + 13, 20, 19, G + 13, 24, "neon_gelb"); fill(21, G + 13, 20, 21, G + 13, 24, "neon_gelb"); put(20, G + 13, 22, "neon_gelb"); aufzug(14, 28, G + 1, G + 14); put(27, G + 1, 27, "kiste")
func _flugplatz() -> void:
	fill(10, G, 10, 31, G, 31, "asphalt")
	if k.y == 3:
		fill(14, G, 14, 22, G, 22, "beton_dunkel"); walls(14, G, 14, 22, G, 22, "neon_gelb"); fill(16, G, 16, 16, G, 20, "neon_gelb"); fill(20, G, 16, 20, G, 20, "neon_gelb"); fill(17, G, 18, 19, G, 18, "neon_gelb"); fill(25, G + 1, 24, 30, G + 5, 30, "putz_weiss"); fill(26, G + 1, 25, 29, G + 4, 29, ""); fill(25, G + 1, 26, 25, G + 3, 27, ""); walls(25, G + 4, 24, 30, G + 4, 30, "glas"); put(27, G + 5, 27, "lampe"); put(29, G + 1, 29, "kiste")
	else: fill(12, G + 1, 13, 29, G + 9, 28, "wellblech"); fill(13, G + 1, 14, 28, G + 8, 27, ""); fill(14, G + 1, 13, 27, G + 7, 13, ""); put(16, G + 9, 20, "lampe"); put(25, G + 9, 20, "lampe"); fill(26, G + 1, 24, 28, G + 2, 27, "holz"); put(14, G + 1, 26, "werkbank"); put(15, G + 1, 26, "kiste")
	walls(11, G + 1, 11, 31, G + 2, 31, "zaun"); fill(11, G + 1, 11, 31, G + 2, 11, "") if k.y == 3 else null; fill(11, G + 1, 31, 31, G + 2, 31, "") if k.y == 3 else fill(11, G + 1, 11, 31, G + 2, 11, "")
func _tankstelle() -> void:
	fill(10, G, 10, 31, G, 31, "asphalt"); for x: int in [15, 24]: fill(x, G + 1, 15, x, G + 4, 15, "mast"); fill(x, G + 1, 19, x, G + 4, 19, "mast"); put(x, G + 1, 17, "cont_rot"); put(x, G + 2, 17, "kasse")
	fill(12, G + 5, 13, 27, G + 5, 21, "putz_weiss"); walls(12, G + 5, 13, 27, G + 5, 21, "neon_pink"); for x: int in [15, 20, 24]: put(x, G + 5, 17, "lampe")
	fill(13, G, 24, 28, G + 4, 30, "putz_weiss"); fill(14, G + 1, 25, 27, G + 3, 29, ""); fill(14, G + 1, 24, 27, G + 3, 24, "glas"); fill(20, G + 1, 24, 21, G + 3, 24, ""); walls(13, G + 4, 24, 28, G + 4, 30, "neon_cyan"); put(18, G + 1, 27, "kasse"); fill(15, G + 1, 27, 17, G + 1, 27, "tresen"); fill(24, G + 1, 26, 24, G + 2, 28, "holz"); put(17, G + 4, 27, "lampe"); put(24, G + 4, 27, "lampe"); geld(26, 24)
func _baustelle() -> void:
	fill(10, G, 10, 31, G, 31, "sand"); walls(11, G + 1, 11, 31, G + 2, 31, "zaun"); fill(18, G + 1, 11, 22, G + 2, 11, "")
	for f in 5:
		var y := G + f * 4; fill(13, y, 14, 25, y, 26, "beton"); for x: int in [13, 19, 25]: for z: int in [14, 20, 26]: fill(x, y + 1, z, x, y + 3, z, "beton")
		if f < 2: fill(13, y + 1, 26, 25, y + 3, 26, "ziegel"); fill(13, y + 1, 20, 13, y + 3, 26, "ziegel")
		fill(15, y + 1, 26, 15, y + 4, 26, "geruest") if f == 9 else null
	fill(13, G + 1, 27, 16, G + 20, 27, "geruest"); for i in range(4): put(ri(15, 23), G + 4 * i + 1, ri(16, 24), "kiste" if i % 2 else "holz")
	_kran_turm(28, 23, G + 36); fill(27, G + 1, 13, 29, G + 1, 15, "holz"); fill(27, G + 1, 17, 28, G + 2, 18, "stahl")
func _klinik() -> void:
	fill(12, G, 13, 29, G, 29, "marmor"); fill(12, G + 1, 13, 29, G + 16, 29, "putz_weiss"); turm(12, 13, 29, 29, G + 5, G + 16, "fassade_hotel"); fill(13, G + 1, 14, 28, G + 3, 28, ""); fill(12, G + 1, 13, 29, G + 3, 13, "glas"); fill(19, G + 1, 13, 22, G + 3, 13, ""); fill(18, G + 5, 12, 23, G + 10, 12, "putz_weiss"); fill(20, G + 6, 12, 21, G + 9, 12, "cont_rot"); fill(19, G + 7, 12, 22, G + 8, 12, "cont_rot"); dach(12, 13, 29, 29, G + 17, "dachkies", "putz_weiss"); fill(16, G + 1, 20, 25, G + 1, 20, "tresen"); for x in range(15, 28, 4): put(x, G + 4, 18, "lampe"); put(x, G + 4, 24, "lampe")
	aufzug(27, 27, G + 1, G + 18)
func _bank() -> void:
	var m := "marmor"; fill(10, G, 10, 31, G, 31, "gehweg"); fill(11, G, 13, 26, G, 29, m); fill(11, G + 1, 13, 26, G + 9, 29, m); fill(12, G + 1, 14, 25, G + 7, 28, ""); fill(12, G + 8, 14, 25, G + 8, 28, m)
	for x: int in [11, 14, 17, 20, 23, 26]: fill(x, G + 1, 11, x, G + 8, 11, m)
	fill(11, G, 11, 26, G, 12, m); fill(11, G + 9, 11, 26, G + 10, 13, m); fill(13, G + 11, 11, 24, G + 11, 12, m); fill(16, G + 12, 11, 21, G + 12, 12, "gold"); fill(18, G + 1, 13, 19, G + 4, 13, "")
	for z in range(16, 28, 4): fill(11, G + 3, z, 11, G + 6, z + 1, "glas"); fill(26, G + 3, z, 26, G + 6, z + 1, "glas")
	fill(13, G + 1, 20, 24, G + 1, 20, "tresen"); fill(18, G + 1, 20, 19, G + 1, 20, ""); put(12, G + 5, 14, "kamera"); put(25, G + 5, 27, "kamera"); put(18, G + 6, 13, "kamera"); for q: Array in [[15, 17], [22, 17], [15, 24], [22, 24]]: put(q[0], G + 8, q[1], "lampe")
	fill(12, G, 15, 25, G, 19, "marmor_schwarz"); put(13, G + 1, 28, "automat"); put(15, G + 1, 28, "automat")
	# Tresorraum aus Panzerbeton, hinten liegt nur Erde
	var v := Vector3i(13, 11, 11); fill(v.x, v.y, v.z, v.x + 9, v.y + 5, v.z + 8, "bunker"); fill(v.x + 1, v.y + 1, v.z + 1, v.x + 8, v.y + 4, v.z + 7, ""); fill(v.x + 1, v.y, v.z + 1, v.x + 8, v.y, v.z + 7, "marmor_schwarz")
	for i in range(1, 9, 2): put(v.x + i, v.y + 1, v.z + 1, "gold"); put(v.x + i, v.y + 1, v.z + 7, "tresor"); put(v.x + i, v.y + 2, v.z + 7, "gold")
	put(v.x + 4, v.y + 4, v.z + 4, "lampe"); put(v.x + 8, v.y + 4, v.z + 4, "kamera")
	# Personalschacht: Leiter hinter dem Tresen, unten eine Stahltür
	fill(24, 11, 16, 26, G - 1, 18, "beton_dunkel"); fill(24, 12, 17, 24, G, 17, ""); fill(25, 12, 17, 25, G, 17, "geruest"); fill(23, 11, 17, 23, 14, 17, "beton_dunkel"); fill(22, 12, 17, 23, 13, 17, ""); fill(22, 12, 17, 22, 13, 17, "stahltuer"); put(24, G + 1, 16, "zaun"); put(24, G + 1, 18, "zaun")
	# Hinterhof: hier gräbt es sich leicht
	fill(27, G, 13, 31, G, 31, "gras"); fill(27, G + 1, 31, 31, G + 1, 31, "hecke"); fill(14, G, 30, 26, G, 31, "gras")
func _villa_hq() -> void:
	# Anwesen von Doktor Schnösel
	fill(10, G, 10, 31, G, 31, "gras"); walls(11, G + 1, 11, 31, G + 3, 31, "marmor"); fill(19, G + 1, 11, 22, G + 3, 11, ""); fill(19, G, 10, 22, G, 16, "marmor"); fill(13, G, 17, 28, G, 28, "parkett"); walls(13, G + 1, 17, 28, G + 5, 28, "putz_weiss"); fill(13, G + 6, 17, 28, G + 6, 28, "marmor"); fill(20, G + 1, 17, 21, G + 3, 17, "")
	for x: int in [15, 18, 23, 26]: fill(x, G + 1, 15, x, G + 5, 15, "marmor"); fill(x, G + 2, 17, x, G + 4, 17, "glas")
	fill(14, G + 6, 15, 27, G + 6, 16, "marmor"); fill(15, G + 7, 19, 26, G + 10, 27, "putz_weiss"); fill(16, G + 7, 20, 25, G + 9, 26, ""); fill(16, G + 8, 19, 25, G + 9, 19, "glas"); fill(14, G + 11, 18, 27, G + 11, 28, "dachziegel"); put(20, G + 6, 22, "lampe"); put(17, G + 6, 25, "lampe"); put(24, G + 6, 25, "lampe"); put(20, G + 11, 23, "lampe")
	put(26, G + 1, 27, "tresor"); put(27, G + 1, 27, "tresor"); put(25, G + 1, 27, "gold"); put(14, G + 1, 27, "kiste"); fill(16, G + 1, 22, 16, G + 1, 25, "tresen"); fill(19, G + 1, 24, 22, G + 1, 24, "polster"); fill(14, G + 1, 18, 14, G + 6, 18, "geruest"); fill(20, G + 12, 23, 20, G + 18, 23, "fahnenmast"); fill(15, G + 7, 21, 15, G + 8, 22, ""); fill(28, G + 1, 29, 28, G + 11, 29, "geruest")
	fill(13, G, 13, 17, G, 14, "poolfliese"); put(18, G + 4, 11, "kamera"); put(23, G + 4, 11, "kamera"); palme(13, 12, 6); palme(28, 13, 6); gruen(20, 12, 12, 30, 15)
func _vandervault() -> void:
	# Der höchste Turm der Stadt. Ganz oben wohnt Viktor Vandervault
	fill(10, G, 10, 31, G, 31, "marmor_schwarz"); lobby(11, 11, 30, 30, 7, "marmor_schwarz", "gold"); fill(11, G + 8, 11, 30, G + 8, 30, "marmor_schwarz"); for x in range(14, 29, 4): for z in range(14, 25, 4): put(x, G + 8, z, "lampe")
	turm(11, 11, 30, 30, G + 8, G + 31, "fassade_dunkel"); fill(12, G + 8, 12, 29, G + 8, 29, "marmor_schwarz"); for x in range(14, 29, 4): for z in range(14, 25, 4): put(x, G + 8, z, "lampe")
	walls(11, G + 8, 11, 30, G + 8, 30, "neon_gelb"); dach(11, 11, 30, 30, G + 32, "marmor_schwarz", "gold"); turm(13, 13, 28, 28, G + 32, G + 55, "fassade_gold"); 
	# Penthouse
	var y := G + 56; fill(13, y, 13, 28, y, 28, "parkett"); fill(14, y + 1, 14, 27, y + 4, 27, ""); walls(13, y + 1, 13, 28, y + 4, 28, "glas"); for q: Array in [[13, 13], [28, 13], [13, 28], [28, 28]]: fill(q[0], y + 1, q[1], q[0], y + 4, q[1], "gold")
	fill(13, y + 5, 13, 28, y + 5, 28, "marmor_schwarz"); walls(13, y + 5, 13, 28, y + 5, 28, "neon_gelb"); for q: Array in [[17, 17], [24, 17], [17, 24], [24, 24]]: put(q[0], y + 5, q[1], "lampe")
	fill(16, y + 1, 24, 19, y + 1, 24, "polster"); fill(23, y + 1, 16, 26, y + 1, 16, "tresen"); put(26, y + 1, 26, "tresor"); put(25, y + 1, 26, "tresor"); put(27, y + 1, 26, "gold"); fill(15, y, 15, 26, y, 26, "teppich"); fill(20, y, 20, 23, y, 23, "tanzflaeche"); put(15, y + 1, 15, "kiste")
	fill(16, y + 6, 16, 25, y + 6, 25, "asphalt"); fill(18, y + 6, 18, 18, y + 6, 23, "neon_gelb"); fill(23, y + 6, 18, 23, y + 6, 23, "neon_gelb"); fill(19, y + 6, 20, 22, y + 6, 20, "neon_gelb"); fill(28, y + 6, 28, 28, y + 9, 28, "fahnenmast"); fill(14, y + 5, 26, 14, y + 5, 26, ""); fill(14, y + 1, 26, 14, y + 5, 26, "geruest"); put(14, y + 6, 26, "geruest") 
	aufzug(20, 26, G + 1, y + 1); fill(19, G + 1, 24, 21, G + 3, 25, "")
