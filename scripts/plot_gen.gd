class_name PlotGen
extends RefCounted
## Baut Grundstücke. Alles hängt nur vom Weltsamen und der Grundstücksnummer ab.
const S := 32
const H := 96
const G := 40   # Straßenhöhe
const IN := 8   # ab hier beginnt das Baugrundstück hinter der Straße

var seed_value := 1
var b: PackedByteArray
var ht: PackedByteArray
var low := G
var lamps: PackedInt32Array
var rng := RandomNumberGenerator.new()
var _cols: Array[PackedByteArray] = []
var _emit: PackedByteArray

var FELS := DB.id("fels"); var ERDE := DB.id("erde"); var GRAS := DB.id("gras"); var KIES := DB.id("kies")
var SAND := DB.id("sand"); var LEHM := DB.id("lehm"); var ASPH := DB.id("asphalt"); var LX := DB.id("linie_x"); var LZ := DB.id("linie_z")
var GEHW := DB.id("gehweg"); var BETON := DB.id("beton"); var SCHAL := DB.id("schalung"); var ZIEG := DB.id("ziegel"); var POR := DB.id("porenbeton")
var STAHL := DB.id("stahl"); var KRAN := DB.id("kranstahl"); var GER := DB.id("geruest"); var GLAS := DB.id("glas"); var WELL := DB.id("wellblech")
var DAEMM := DB.id("daemmung"); var BRETT := DB.id("bretter"); var STAMM := DB.id("stamm"); var LAUB := DB.id("laub"); var ROHR := DB.id("rohr")
var FLIES := DB.id("fliese"); var ABSP := DB.id("absperrung"); var DACH := DB.id("dachziegel"); var KISTE := DB.id("kiste"); var BENCH := DB.id("werkbank")
var WASSER := DB.id("wasser"); var BEW := DB.id("bewehrung"); var NOT := DB.id("notlicht"); var GLEIS := DB.id("gleis"); var BUNK := DB.id("bunker")
var SERV := DB.id("server"); var KRAUT := DB.id("unkraut"); var BLUME := DB.id("blume"); var SCHILD := DB.id("schild"); var DIEL := DB.id("teppich")
var SOLAR := DB.id("solar"); var SCHR := DB.id("schaltschrank"); var KUEHL := DB.id("kuehlschrank"); var WASCH := DB.id("waschmaschine"); var AUTOM := DB.id("automat")
var CONT: Array[int] = [DB.id("cont_rot"), DB.id("cont_blau"), DB.id("cont_gelb"), DB.id("cont_gruen")]
var PUTZ: Array[int] = [DB.id("putz"), DB.id("putz_gelb"), DB.id("putz_blau"), DB.id("ziegel")]

func _init(world_seed: int) -> void:
	seed_value = world_seed
	_emit = DB.light
	for v in 8:
		var c := PackedByteArray()
		c.resize(H)
		for y in H:
			if y == 0: c[y] = DB.id("grund")
			elif y < 22 + v / 2: c[y] = FELS
			elif y < 30 + v % 3: c[y] = LEHM
			elif y < G: c[y] = ERDE
			elif y == G: c[y] = GRAS
		_cols.append(c)

func h2(x: int, y: int, salt: int) -> float:
	var n: int = hash(Vector4i(x, y, salt, seed_value))
	return float(n & 0xffff) / 65536.0

## stadt, gewerbe, siedlung, wild
func biome(k: Vector2i) -> String:
	if absi(k.x) <= 1 and absi(k.y) <= 1:
		return "stadt" if k.x == 1 else "gewerbe" if k.x == -1 else "siedlung" if k.y == 1 else "wild"
	if k.x == 2 and absi(k.y) <= 1: return "stadt"
	var r := Vector2i(floori((k.x + 1) / 3.0), floori((k.y + 1) / 3.0))
	var v := h2(r.x, r.y, 11)
	return "stadt" if v < .36 else "gewerbe" if v < .6 else "siedlung" if v < .8 else "wild"

const BIOME_NAMES := {"stadt": "Rohbau-Stadt", "gewerbe": "Gewerbegebiet", "siedlung": "Neubausiedlung", "wild": "Bauerwartungsland"}

func highway(k: Vector2i) -> bool:
	return posmod(k.y, 7) == 4 and h2(floori(k.x / 5.0), k.y, 12) < .6 and biome(k) != "siedlung"

func build(p: Plot) -> void:
	rng.seed = hash(Vector3i(p.key.x, p.key.y, seed_value))
	b = PackedByteArray()
	ht = PackedByteArray(); ht.resize(S * S); ht.fill(G)
	low = G; lamps = PackedInt32Array()
	var ox := p.key.x * 7 + 3; var oz := p.key.y * 5
	for x in S:
		for z in S:
			b.append_array(_cols[(((x + ox) >> 3) + ((z + oz) >> 2) * 3 + (x >> 4)) & 7])
	var bio := biome(p.key)
	_ores()
	if bio != "wild": _roads(p.key)
	var subway := posmod(p.key.y, 3) == 0
	if p.key == Vector2i.ZERO: _spawn()
	elif highway(p.key): _highway(p.key)
	else:
		var v := rng.randf()
		if p.key == Vector2i(1, 0): _tower(5, true)
		elif p.key == Vector2i(-1, 0): _containers()
		elif p.key == Vector2i(0, 1): _houses(true)
		elif p.key == Vector2i(-1, 1): _substation()
		elif p.key == Vector2i(1, -1): _tv_tower()
		elif p.key == Vector2i(-1, -1): _garage()
		elif p.key == Vector2i(1, 1): _bank()
		elif p.key == Vector2i(2, 0): _police()
		elif p.key == Vector2i(0, -1): _pit()
		elif bio == "stadt":
			if v < .5: _tower(rng.randi_range(3, 7), rng.randf() < .55)
			elif v < .68: _office()
			elif v < .84: _pit()
			else: _crane_lot()
		elif bio == "gewerbe":
			if v < .36: _hall()
			elif v < .7: _containers()
			elif v < .85: _solar_field()
			else: _pit()
		elif bio == "siedlung":
			if v < .88: _houses()
			else: _wild(true)
		else: _wild(false)
	if subway: _subway(p.key)
	_open_sites(p.key)
	p.blocks = b; p.ht = ht; p.low = low; p.lamps = lamps

func put(x: int, y: int, z: int, id: int) -> void:
	if x < 0 or z < 0 or x > 31 or z > 31 or y < 1 or y > 95: return
	var c := x * 32 + z
	b[c * 96 + y] = id
	if id == 0:
		if y < low: low = y
	else:
		if y > ht[c]: ht[c] = y
		if _emit[id] > 0: lamps.append(c * 96 + y)
		if y < low and DB.opaque[id] == 0: low = y

func at(x: int, y: int, z: int) -> int:
	return b[(x * 32 + z) * 96 + y] if x >= 0 and z >= 0 and x < 32 and z < 32 else 0

func fill(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, id: int) -> void:
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			for y in range(y0, y1 + 1): put(x, y, z, id)

## Vier Wände ohne Boden und Decke
func walls(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, id: int) -> void:
	fill(x0, y0, z0, x1, y1, z0, id); fill(x0, y0, z1, x1, y1, z1, id)
	fill(x0, y0, z0, x0, y1, z1, id); fill(x1, y0, z0, x1, y1, z1, id)

func ri(a: int, c: int) -> int: return rng.randi_range(a, c)
func pick(a: Array) -> int: return a[rng.randi() % a.size()]
func device() -> int: return pick([KUEHL, WASCH, AUTOM, SCHR, KISTE, KISTE])

func _ores() -> void:
	for i in 26:
		var x := ri(1, 30); var z := ri(1, 30)
		var kind := rng.randf()
		var id: int; var y: int
		if kind < .4: id = DB.id("schrott"); y = ri(24, 38)
		elif kind < .7: id = DB.id("kabelsalat"); y = ri(24, 38)
		elif kind < .85: id = DB.id("quarz"); y = ri(4, 22)
		else: id = KIES if rng.randf() < .5 else SAND; y = ri(28, 38)
		for j in ri(3, 7):
			if y > 1 and y < G: b[(x * 32 + z) * 96 + y] = id
			match rng.randi() % 3:
				0: x = clampi(x + (1 if rng.randf() < .5 else -1), 0, 31)
				1: z = clampi(z + (1 if rng.randf() < .5 else -1), 0, 31)
				2: y = clampi(y + (1 if rng.randf() < .5 else -1), 2, G - 1)

func _roads(k: Vector2i) -> void:
	for i in 32:
		for w in 8:
			var edge := w == 0 or w == 7
			put(i, G, w, GEHW if edge else ASPH)
			put(w, G, i, GEHW if edge else ASPH)
	for i in range(8, 32):
		if i % 4 < 2:
			put(i, G, 3, LX); put(3, G, i, LZ)
	fill(1, G, 1, 6, G, 6, ASPH)
	for i in 32:
		b[(i * 32 + 5) * 96 + 37] = ROHR
		b[(5 * 32 + i) * 96 + 37] = ROHR
	# Straße endet im Nichts: Baken zum Bauerwartungsland hin
	if biome(k + Vector2i(1, 0)) == "wild":
		for z in range(1, 7, 2): put(31, G + 1, z, ABSP)
	if biome(k + Vector2i(-1, 0)) == "wild":
		for z in range(1, 7, 2): put(0, G + 1, z, ABSP)
	if rng.randf() < .3: put(ri(9, 30), G + 1, 7, ABSP)
	# Laternen warten auf Strom
	for z: int in [12, 27]:
		fill(8, G + 1, z, 8, G + 3, z, DB.id("pfosten")); put(8, G + 4, z, DB.id("laterne"))

func _tree(x: int, z: int) -> void:
	var h := ri(4, 6)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for dy in range(h - 2, h + 2):
				var r := 2 if dy < h else 1
				if absi(dx) <= r and absi(dz) <= r and not (absi(dx) == r and absi(dz) == r and rng.randf() < .7):
					if at(x + dx, G + dy, z + dz) == 0: put(x + dx, G + dy, z + dz, LAUB)
	for y in range(1, h + 1): put(x, G + y, z, STAMM)

func _heap(x: int, z: int, r: int, id: int) -> void:
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var hh := int(r - sqrt(float(dx * dx + dz * dz)) + rng.randf() * .8)
			if hh > 0: fill(x + dx, G + 1, z + dz, x + dx, G + hh, z + dz, id)

func _green(n: int) -> void:
	for i in n:
		var x := ri(IN, 31); var z := ri(IN, 31)
		if at(x, G, z) == GRAS and at(x, G + 1, z) == 0:
			put(x, G + 1, z, BLUME if rng.randf() < .3 else KRAUT)

func _spawn() -> void:
	# Baucontainer, dein Zuhause
	fill(12, G, 14, 21, G, 19, GEHW)
	fill(13, G + 1, 15, 20, G + 1, 18, 0)
	walls(12, G + 1, 14, 21, G + 3, 19, CONT[3]); fill(12, G + 4, 14, 21, G + 4, 19, CONT[3])
	fill(13, G, 15, 20, G, 18, DIEL)
	fill(16, G + 1, 14, 17, G + 2, 14, 0)          # Tür zur Straße
	put(19, G + 2, 14, GLAS); put(14, G + 2, 14, GLAS); put(12, G + 2, 16, GLAS); put(12, G + 2, 17, GLAS); put(21, G + 2, 17, GLAS)
	put(20, G + 1, 18, KISTE); put(13, G + 1, 18, KUEHL); put(13, G + 1, 16, DB.id("bett")); fill(20, G + 1, 15, 20, G + 2, 15, DB.id("spind")); put(16, G + 4, 16, NOT)
	put(23, G + 1, 14, SCHILD); put(23, G + 2, 14, SCHILD)
	fill(14, G, 8, 31, G, 12, ASPH); fill(16, G, 13, 17, G, 13, GEHW)
	_heap(5, 16, 3, KIES); _heap(27, 18, 3, SAND); _heap(10, 27, 3, LEHM)
	fill(24, G + 1, 23, 27, G + 1, 24, BRETT); put(25, G + 2, 23, BRETT); put(26, G + 2, 24, BRETT)
	# Eine fertige Schalung, die nur noch auf Beton wartet
	walls(14, G + 1, 25, 21, G + 3, 27, SCHAL); fill(15, G + 1, 26, 20, G + 3, 26, 0)
	for t: Vector2i in [Vector2i(9, 13), Vector2i(24, 29), Vector2i(29, 27), Vector2i(10, 21)]: _tree(t.x, t.y)
	_green(60)

func _tower(floors: int, crane: bool) -> void:
	var x0 := 11; var z0 := 11; var x1 := 27; var z1 := 27
	fill(9, G, 9, 30, G, 30, KIES)
	# Tiefgarage
	fill(x0, 35, z0, x1, 35, z1, BETON); walls(x0, 36, z0, x1, 39, z1, BETON); fill(x0 + 1, 36, z0 + 1, x1 - 1, 39, z1 - 1, 0)
	put(x0 + 3, 38, z0, NOT); put(x1 - 3, 38, z1, NOT); put(x1 - 2, 36, z0 + 2, device()); put(x1 - 3, 36, z0 + 2, KISTE)
	var skin: int = pick([POR, POR, ZIEG, DAEMM])
	for f in range(-1, floors):
		var y := G + f * 4
		if f >= 0:
			fill(x0, y, z0, x1, y, z1, BETON)
			var top_floor := f == floors - 1
			var done := clampf(1.15 - float(f + 1) / floors, 0, 1)
			for px: int in [x0, (x0 + x1) / 2, x1]:
				for pz: int in [z0, (z0 + z1) / 2, z1]:
					if top_floor: put(px, y + 1, pz, BEW)
					else: fill(px, y + 1, pz, px, y + 3, pz, BETON)
			if not top_floor:
				for i in range(1, 16):
					if i == 8: continue
					for side in 4:
						var wx: int = [x0 + i, x0 + i, x0, x1][side]; var wz: int = [z0, z1, z0 + i, z0 + i][side]
						if f == 0 and side == 0 and i >= 10 and i <= 12: continue   # Eingang
						if h2(p_salt(wx, wz) / 3, f, 21) > done:
							if rng.randf() < .35: put(wx, y + 1, wz, ABSP)
							continue
						put(wx, y + 1, wz, skin)
						put(wx, y + 2, wz, GLAS if i % 4 in [2, 3] else skin); put(wx, y + 3, wz, skin)
			else:
				for i in range(1, 16):
					if rng.randf() < .4: put(x0 + i, y + 1, z0, ABSP)
					if rng.randf() < .4: put(x0 + i, y + 1, z1, ABSP)
				_heap_at(ri(15, 23), y, ri(18, 24), pick([BRETT, KIES, ZIEG]))
			if f < floors - 1:
				if rng.randf() < .75: put(ri(x0 + 7, x1 - 2), y + 1, z1 - 1, device())
				if rng.randf() < .4: put(x1 - 1, y + 1, ri(z0 + 6, z1 - 3), KISTE)
				if rng.randf() < .6: put((x0 + x1) / 2, y + 3, z0 + 9 if f % 2 else z0 + 7, NOT)
				if rng.randf() < .5: fill(x0 + 9, y + 1, z0 + 9, x0 + 9, y + 3, z1 - 1, pick([POR, ZIEG, DAEMM]))
	# Treppen (nach den Decken, damit die Öffnungen frei bleiben)
	for f in range(-1, floors - 1):
		var y := G + f * 4 if f >= 0 else 35
		var rise := 4 if f >= 0 else 5
		var zz := z0 + 2 if f % 2 == 0 else z0 + 5
		for i in rise:
			var sx := x0 + 2 + i
			fill(sx, y + 1, zz, sx, y + 1 + i, zz + 1, BETON)
			fill(sx, y + 2 + i, zz, sx, y + rise + 3, zz + 1, 0)
		fill(x0 + 2, y + rise, zz, x0 + 1 + rise - 1, y + rise, zz + 1, 0)
	# Gerüst außen
	fill(x0 + 1, G + 1, z1 + 1, x0 + 8, G + (floors - 1) * 4, z1 + 1, GER)
	fill(9, G + 1, 12, 9, G + 2, 14, SCHILD if rng.randf() < .3 else 0)
	if crane: _crane(29, 9, G + floors * 4 + 9)

func p_salt(x: int, z: int) -> int: return x * 3 + z * 5

func _heap_at(x: int, y: int, z: int, id: int) -> void:
	fill(x, y + 1, z, x + 2, y + 1, z + 1, id); put(x + 1, y + 2, z, id)

func _crane(x: int, z: int, top_y: int) -> void:
	var ty := mini(top_y, 88)
	fill(x - 1, G, z - 1, x + 2, G, z + 2, BETON)
	fill(x, G + 1, z, x + 1, ty, z + 1, KRAN)
	fill(2, ty + 1, z, 31, ty + 1, z, KRAN)
	fill(x - 3, ty + 2, z, x + 1, ty + 2, z, KRAN)
	fill(x - 2, ty + 3, z, x, ty + 4, z, KRAN)
	fill(30, ty - 1, z, 31, ty, z, BETON)
	fill(x - 2, ty - 1, z, x - 1, ty, z + 1, CONT[2]); put(x - 2, ty, z, GLAS); put(x - 2, ty, z + 1, GLAS)
	var hx := ri(6, 20)
	for y in range(ty - 7, ty + 1): put(hx, y, z, BEW)
	fill(hx - 1, ty - 8, z, hx + 1, ty - 8, z, STAHL)

func _crane_lot() -> void:
	fill(8, G, 8, 31, G, 31, KIES)
	_crane(20, 18, G + ri(26, 38))
	_heap(12, 26, 3, SAND); _heap(27, 27, 3, KIES)
	fill(10, G + 1, 10, 15, G + 2, 11, STAHL); fill(22, G + 1, 10, 26, G + 1, 12, BRETT)
	put(28, G + 1, 22, KISTE); put(29, G + 1, 22, SCHR)

func _office() -> void:
	var fl := ri(3, 6); var col: int = pick([PUTZ[0], PUTZ[2], WELL, FLIES])
	fill(9, G, 9, 30, G, 30, GEHW)
	for f in fl:
		var y := G + f * 4
		fill(11, y, 11, 28, y, 28, BETON)
		walls(11, y + 1, 11, 28, y + 3, 28, GLAS)
		walls(11, y + 1, 11, 28, y + 1, 28, col)
		for px: int in [11, 17, 22, 28]:
			for pz: int in [11, 17, 22, 28]:
				if px in [11, 28] or pz in [11, 28]: fill(px, y + 1, pz, px, y + 3, pz, col)
		put(20, y + 1, 26, device()); put(21, y + 1, 26, AUTOM); put(26, y + 1, ri(14, 24), device()); put(20, y + 3, 20, NOT)
	fill(11, G + fl * 4, 11, 28, G + fl * 4, 28, BETON); walls(11, G + fl * 4 + 1, 11, 28, G + fl * 4 + 1, 28, col)
	fill(19, G + 1, 11, 21, G + 3, 11, 0)
	fill(20, G + fl * 4 + 1, 20, 23, G + fl * 4 + 1, 22, SOLAR)
	for f in fl:
		var y := G + f * 4; var zz := 13 if f % 2 == 0 else 16
		for i in 4:
			fill(13 + i, y + 1, zz, 13 + i, y + 1 + i, zz + 1, BETON); fill(13 + i, y + 2 + i, zz, 13 + i, y + 7, zz + 1, 0)
		fill(13, y + 4, zz, 15, y + 4, zz + 1, 0)

func _pit() -> void:
	var d := ri(7, 11)
	fill(9, G, 9, 31, G, 31, KIES)
	for s in d:
		var e := s / 4
		fill(11 + e, G - s, 11 + e, 29 - e, G - s, 29 - e, 0)
	for i in d:   # Rampe
		fill(11 + i, G - i - 1, 11 + d / 4, 12 + i, G - i - 1, 13 + d / 4, KIES)
		fill(11 + i, G - d - 1, 11 + d / 4, 12 + i, G - i - 2, 13 + d / 4, LEHM)
	var fy := G - d + 1
	fill(17, fy, 20, 22, fy, 25, BETON)
	for q: Vector2i in [Vector2i(17, 20), Vector2i(22, 20), Vector2i(17, 25), Vector2i(22, 25)]: fill(q.x, fy + 1, q.y, q.x, fy + 2, q.y, BEW)
	fill(24, fy, 24, 27, fy, 27, WASSER); fill(24, fy - 1, 24, 27, fy - 1, 27, LEHM)
	put(16, fy, 27, KISTE); put(20, fy + 1, 22, KISTE if rng.randf() < .5 else 0)
	for i in range(10, 31, 2): put(i, G + 1, 30, ABSP); put(30, G + 1, i, ABSP)
	put(9, G + 1, 10, SCHILD); _heap(25, 9, 2, LEHM)
	if rng.randf() < .4: _crane(29, 9, G + ri(24, 34))

func _containers() -> void:
	fill(8, G, 8, 31, G, 31, ASPH)
	for ix in 4:
		for iz in 2:
			var n := ri(0, 2)
			if ix == 1 and iz == 0: n = 2
			for l in n:
				var x := 9 + ix * 5; var z := 9 + iz * 11; var y := G + 1 + l * 4; var c: int = pick(CONT)
				fill(x, y, z, x + 3, y, z + 8, c); walls(x, y + 1, z, x + 3, y + 2, z + 8, c); fill(x, y + 3, z, x + 3, y + 3, z + 8, c)
				if rng.randf() < .7:
					fill(x + 1, y + 1, z, x + 2, y + 2, z, 0)
					if l == 0: fill(x + 1, y, z - 1, x + 2, y, z - 1, KIES if z > 9 else 0)
					if rng.randf() < .8: put(x + ri(1, 2), y + 1, z + 7, device())
					if rng.randf() < .5: put(x + 1, y + 1, z + 5, pick([STAHL, BRETT, KISTE, GLAS]))
	for q in 3: put(ri(9, 30), G + 1, 19, pick([ABSP, KISTE, BRETT]))
	fill(14, G + 1, 19, 14, G + 8, 19, GER)

func _hall() -> void:
	var c: int = pick([WELL, WELL, CONT[1], CONT[0]])
	fill(8, G, 8, 31, G, 31, ASPH); fill(10, G, 10, 30, G, 30, BETON)
	walls(10, G + 1, 10, 30, G + 8, 30, c); walls(10, G + 6, 10, 30, G + 6, 30, GLAS)
	fill(10, G + 9, 10, 30, G + 9, 30, WELL)
	for z in [14, 15, 20, 21, 26, 27]: fill(13, G + 9, z, 27, G + 9, z, GLAS)
	for i: int in [10, 15, 20, 25, 30]:
		for z: int in [10, 30]: fill(i, G + 1, z, i, G + 8, z, STAHL)
	fill(17, G + 1, 10, 22, G + 5, 10, 0)
	for x: int in [13, 26]:
		for z in range(14, 28):
			if z % 7 == 0: continue
			put(x, G + 1, z, GER if rng.randf() < .3 else pick([BRETT, STAHL, ZIEG, POR, DAEMM, GLAS]))
			put(x, G + 2, z, GER)
			if rng.randf() < .55: put(x, G + 3, z, pick([DAEMM, BRETT, KISTE, WELL, CONT[2]]))
	put(19, G + 1, 28, BENCH); put(20, G + 1, 28, device()); put(21, G + 1, 28, SCHR); put(22, G + 1, 28, WASCH if rng.randf() < .5 else AUTOM)
	put(12, G + 4, 29, NOT); put(28, G + 4, 29, NOT); put(20, G + 5, 29, NOT)

## Bauplätze freiräumen: was der Bauplan verlangt, fehlt noch
func _open_sites(k: Vector2i) -> void:
	for n: String in {Vector2i(0, 1): ["haus"], Vector2i(-1, 1): ["werk"], Vector2i(1, -1): ["schaft", "kanzel", "antenne"]}.get(k, []):
		var c := Sites.cells(n)
		for p: Vector3i in c: put(p.x - k.x * 32, p.y, p.z - k.y * 32, 0)
		var s: Vector3i = Sites.SIGNS[Sites.SIGN_OF[n]]
		for y in 2: put(s.x - k.x * 32, s.y + y, s.z - k.y * 32, SCHILD)

## Mannis Werkstatt: Umlackieren, Einkaufen, heiße Autos
func _garage() -> void:
	var gb := CONT[2]; var bl := CONT[1]
	fill(8, G, 7, 31, G, 31, ASPH); fill(10, G, 10, 28, G, 25, BETON)
	walls(10, G + 1, 10, 28, G + 5, 25, WELL); fill(10, G + 6, 10, 28, G + 6, 25, gb); walls(10, G + 5, 10, 28, G + 5, 25, gb)
	fill(13, G + 1, 10, 18, G + 4, 10, 0)                      # Einfahrt
	fill(21, G + 1, 11, 21, G + 5, 24, WELL); fill(21, G + 1, 15, 21, G + 3, 16, 0)
	fill(23, G + 2, 10, 26, G + 3, 10, GLAS); fill(24, G + 1, 10, 24, G + 3, 10, 0)
	fill(23, G + 1, 14, 26, G + 1, 14, DB.id("tresen"))
	fill(11, G + 1, 23, 13, G + 1, 24, DB.id("pfosten")); fill(17, G + 1, 24, 20, G + 2, 24, GER); put(17, G + 3, 24, KIES); put(19, G + 3, 24, KISTE)
	put(27, G + 1, 24, BENCH); fill(23, G + 1, 24, 23, G + 2, 24, DB.id("spind")); put(25, G + 1, 24, SCHR)
	for x: int in [12, 19, 25]: put(x, G + 5, 17, NOT)
	for x in range(13, 19): put(x, G + 5, 10, bl if x % 2 else gb)
	_heap(11, 29, 2, DB.id("schrott")); fill(26, G + 1, 28, 28, G + 2, 30, STAHL)

const VAULT := Vector3i(15, 30, 15)
## Konzernbank mit Tresor im Keller. Hinten liegt weicher Boden zum Graben
func _bank() -> void:
	var m := DB.id("marmor"); var cam := DB.id("kamera")
	fill(8, G, 8, 31, G, 31, GEHW); fill(10, G, 10, 26, G, 26, m)
	walls(10, G + 1, 10, 26, G + 9, 26, m); fill(10, G + 10, 10, 26, G + 10, 26, m); walls(10, G + 11, 10, 26, G + 11, 26, m)
	for x: int in [12, 15, 21, 24]:
		fill(x, G + 1, 9, x, G + 9, 9, m)
	fill(10, G + 10, 9, 26, G + 10, 9, m)
	for x: int in [13, 22]: fill(x, G + 4, 10, x + 1, G + 7, 10, GLAS)
	for z in range(13, 25, 4):
		fill(10, G + 4, z, 10, G + 7, z + 1, GLAS); fill(26, G + 4, z, 26, G + 7, z + 1, GLAS)
	fill(17, G + 1, 10, 19, G + 4, 10, 0)
	fill(12, G + 1, 17, 17, G + 1, 17, DB.id("tresen")); fill(20, G + 1, 17, 24, G + 1, 17, DB.id("tresen"))
	put(11, G + 5, 11, cam); put(25, G + 5, 25, cam); put(18, G + 6, 9, cam)
	for z: int in [14, 22]: put(18, G + 9, z, NOT)
	# Tresorraum aus Bunkerbeton
	var v := VAULT
	fill(v.x, v.y, v.z, v.x + 8, v.y + 5, v.z + 8, BUNK); fill(v.x + 1, v.y + 1, v.z + 1, v.x + 7, v.y + 4, v.z + 7, 0)
	for i in range(1, 8, 2):
		for y in 2: put(v.x + i, v.y + 1 + y, v.z + 7, DB.id("geldkoffer")); put(v.x + i, v.y + 1 + y, v.z + 1, DB.id("geldkoffer"))
	put(v.x + 1, v.y + 4, v.z + 4, NOT); put(v.x + 7, v.y + 4, v.z + 4, NOT); put(v.x + 4, v.y + 4, v.z + 1, cam)
	# Treppe vom Schalterraum, unten eine Stahltür
	for i in 9:
		fill(24 - i, G - i, 25, 24 - i, G + 3 - i, 25, 0); put(24 - i, G - 1 - i, 25, m)
	fill(15, 32, 24, 16, 34, 25, 0); fill(16, 31, 24, 16, 31, 25, m); fill(18, 31, 23, 19, 33, 23, STAHL)
	fill(16, 31, 24, 20, 31, 25, m); fill(16, 32, 24, 19, 34, 25, 0)
	# Hinterhof
	fill(27, G, 27, 31, G, 31, GRAS); fill(28, G + 1, 25, 28, G + 2, 25, SCHR)
	for x in range(27, 31): put(x, G + 1, 26, ABSP)
	_heap(30, 30, 1, ERDE)

func _police() -> void:
	var w := PUTZ[2]
	fill(8, G, 8, 31, G, 31, GEHW); fill(8, G, 8, 31, G, 13, ASPH); fill(12, G, 15, 28, G, 27, FLIES)
	walls(12, G + 1, 15, 28, G + 7, 27, w); fill(12, G + 4, 15, 28, G + 4, 27, BETON); fill(12, G + 8, 15, 28, G + 8, 27, BETON)
	for x: int in [14, 17, 23, 26]:
		for y: int in [2, 6]: fill(x, G + y, 15, x, G + y + 1, 15, GLAS); fill(x, G + y, 27, x, G + y + 1, 27, GLAS)
	fill(20, G + 1, 15, 21, G + 3, 15, 0); put(20, G + 5, 15, DB.id("kamera")); put(21, G + 5, 15, DB.id("kamera"))
	fill(12, G + 4, 14, 28, G + 4, 14, CONT[1])
	fill(17, G + 1, 20, 24, G + 1, 20, DB.id("tresen")); put(14, G + 3, 20, NOT); put(26, G + 3, 20, NOT)
	fill(20, G + 9, 20, 20, G + 13, 20, KRAN)

func _substation() -> void:
	fill(9, G, 9, 30, G, 30, KIES); fill(12, G, 14, 20, G, 20, BETON)
	walls(12, G + 1, 14, 20, G + 1, 20, BETON); fill(15, G + 1, 14, 17, G + 1, 14, 0)
	fill(13, G + 1, 18, 19, G + 1, 19, SCHR); put(16, G + 1, 17, SCHR)
	for q: Vector2i in [Vector2i(13, 15), Vector2i(19, 15), Vector2i(13, 19), Vector2i(19, 19)]: fill(q.x, G + 1, q.y, q.x, G + 4, q.y, STAHL)
	for i in range(9, 31, 3): put(i, G + 1, 30, ABSP); put(30, G + 1, i, ABSP)
	_heap(26, 25, 3, KIES); put(24, G + 1, 12, KISTE); fill(25, G + 1, 16, 27, G + 2, 17, STAHL)

func _tv_tower() -> void:
	fill(9, G, 9, 31, G, 31, GEHW)
	for x in range(-6, 7):
		for z in range(-6, 7):
			var d := Vector2(x, z).length()
			if d < 6.2: put(19 + x, G, 19 + z, BETON)
			for y in range(1, 18):
				var r := 2.9 + maxf(0, 5 - y) * .6
				if d >= r - 1.0 and d <= r: put(19 + x, G + y, 19 + z, BETON)
	fill(19, G + 1, 22, 19, G + 2, 26, 0); fill(19, G + 1, 19, 19, G + 17, 19, GER)
	for y in range(5, 17, 4): put(19, G + y, 21, NOT)
	for i in range(10, 30, 4): put(i, G + 1, 29, ABSP)
	fill(26, G + 1, 25, 28, G + 1, 26, STAHL); put(27, G + 1, 23, KISTE); _heap(27, 12, 2, KIES)

func _houses(start := false) -> void:
	for ix in 2:
		for iz in 2:
			var x := 9 + ix * 12; var z := 9 + iz * 12
			_house(x, z, rng.randf() < .65 or (start and ix + iz == 0), start and ix + iz == 0)
	for i in range(8, 32):
		if at(i, G + 1, 20) == 0 and i % 12 != 0: put(i, G + 1, 20, LAUB)
	_green(26)

func _house(x: int, z: int, done: bool, rita := false) -> void:
	var w: int = pick(PUTZ) if done else pick([POR, ZIEG, DAEMM])
	if rita: w = PUTZ[1]
	var x1 := x + 8; var z1 := z + 8
	fill(x, G, z, x1, G, z1, DIEL if done else BETON)
	walls(x, G + 1, z, x1, G + 4, z1, w)
	fill(x + 1, G + 1, z + 1, x1 - 1, G + 4, z1 - 1, 0)
	for s: int in [x + 2, x + 6]:
		put(s, G + 2, z1, GLAS); put(s, G + 3, z1, GLAS)
		put(s, G + 2, z, GLAS); put(s, G + 3, z, GLAS)
	for s: int in [z + 3, z + 5]: put(x, G + 2, s, GLAS); put(x1, G + 2, s, GLAS)
	fill(x + 4, G + 1, z, x + 4, G + 2, z, 0)
	fill(x + 5, G + 1, z + 5, x + 5, G + 3, z1 - 1, w); fill(x + 6, G, z + 5, x1 - 1, G, z1 - 1, FLIES)
	put(x + 7, G + 1, z + 7, WASCH); put(x + 1, G + 1, z + 7, KUEHL)
	if rng.randf() < .5: put(x + 2, G + 1, z + 7, KISTE)
	if done:
		put(x + 4, G + 4, z + 4, NOT)
		for i in 5:
			fill(x - (1 if x > 9 else 0), G + 4 + i, z + i - (1 if i == 0 else 0), x1 + 1, G + 4 + i, z + i, DACH)
			fill(x - (1 if x > 9 else 0), G + 4 + i, z1 - i, x1 + 1, G + 4 + i, z1 - i + (1 if i == 0 else 0), DACH)
			if i > 0 and i < 4:
				fill(x, G + 4 + i, z + i + 1, x, G + 4 + i, z1 - i - 1, w); fill(x1, G + 4 + i, z + i + 1, x1, G + 4 + i, z1 - i - 1, w)
		fill(x + 2, G + 5, z + 6, x + 2, G + 9, z + 6, ZIEG)
	else:
		for i in range(1, 8, 2): put(x + i, G + 5, z, BEW)
		fill(x + 9, G + 1, z + 2, x + 9, G + 4, z + 6, GER)
		if rng.randf() < .5: _heap_at(x + 2, G, z + 3, w)

func _solar_field() -> void:
	for z in range(10, 31, 4):
		for x in range(9, 31):
			if x % 8 == 0: continue
			put(x, G + 1, z + 1, STAHL if x % 8 in [1, 7] else 0)
			put(x, G + 1, z, SOLAR); put(x, G + 2, z + 1, SOLAR)
	put(24, G + 1, 12, SCHR); put(24, G + 1, 20, SCHR); _green(30)

func _wild(road: bool) -> void:
	var a := IN if road else 0
	if rng.randf() < .4:   # Baggersee
		var cx := ri(14, 22); var cz := ri(14, 22); var r := ri(5, 8)
		for x in range(cx - r - 2, cx + r + 3):
			for z in range(cz - r - 2, cz + r + 3):
				var d := Vector2(x - cx, z - cz).length() + sin(x * 1.3) * .6 + cos(z * 1.1) * .6
				if d < r:
					var dep := clampi(int(r - d) + 1, 1, 4)
					fill(x, G - dep + 1, z, x, G, z, WASSER)
					put(x, G - dep, z, SAND)
				elif d < r + 1.6: put(x, G, z, SAND)
	else:
		_heap(ri(12, 24), ri(12, 24), ri(4, 7), pick([ERDE, KIES, LEHM, SAND]))
	for i in ri(5, 12):
		var x := ri(a + 2, 29); var z := ri(a + 2, 29)
		if at(x, G, z) == GRAS and at(x, G + 1, z) == 0: _tree(x, z)
	for i in 50:
		var x := ri(a, 31); var z := ri(a, 31)
		if at(x, G, z) == GRAS and at(x, G + 1, z) == 0: put(x, G + 1, z, BLUME if rng.randf() < .35 else KRAUT)
	if rng.randf() < .4: put(ri(a + 2, 28), G + 1, ri(a + 2, 28), KISTE)
	if rng.randf() < .3: put(4 + a, G + 1, 4 + a, SCHILD); put(4 + a, G + 2, 4 + a, SCHILD)

func _highway(k: Vector2i) -> void:
	var y := G + 12
	var west := highway(k + Vector2i(-1, 0)); var east := highway(k + Vector2i(1, 0))
	var xa := 0 if west else 10; var xb := 31 if east else 21
	for x in range(xa, xb + 1):
		for z in range(13, 26):
			if (not west and x < 13 or not east and x > 18) and rng.randf() < .35:
				put(x, y, z, BEW if rng.randf() < .5 else 0); continue
			put(x, y - 1, z, BETON)
			put(x, y, z, (LX if x % 6 < 3 else ASPH) if z in [16, 22] else GEHW if z == 19 else ASPH)
		put(x, y + 1, 13, STAHL if x % 5 == 0 else ABSP); put(x, y + 1, 25, STAHL if x % 5 == 0 else ABSP)
	fill(15, G - 3, 15, 16, y - 2, 16, BETON); fill(15, G - 3, 22, 16, y - 2, 23, BETON)
	fill(13, y - 2, 14, 18, y - 2, 24, BETON)
	fill(17, G + 1, 12, 18, y, 12, GER)
	put(20, y + 1, 19, device()); put(ri(12, 20), y + 1, 15, KISTE)
	_heap(24, 28, 2, KIES)

func _subway(k: Vector2i) -> void:
	# Tunnel in x-Richtung, Sohle auf 22
	fill(0, 21, 9, 31, 28, 15, BETON); fill(0, 23, 10, 31, 27, 14, 0)
	for x in 32: put(x, 22, 12, GLEIS)
	fill(0, 22, 10, 31, 22, 11, KIES); fill(0, 22, 13, 31, 22, 14, KIES)
	put(4, 26, 9, NOT); put(20, 26, 15, NOT)
	if h2(k.x, k.y, 31) < .55 and k != Vector2i.ZERO:   # Haltestelle, Treppe kommt am Gehweg heraus
		fill(8, 22, 3, 31, 28, 9, BETON); fill(9, 24, 4, 30, 27, 9, 0); fill(8, 23, 4, 30, 23, 11, FLIES)
		fill(8, 23, 11, 30, 23, 11, CONT[2]); fill(8, 24, 10, 30, 27, 11, 0)
		put(12, 24, 4, AUTOM); put(26, 24, 4, KISTE); put(20, 27, 3, NOT); put(11, 27, 3, NOT)
		for i in 17:
			var sx := 30 - i
			fill(sx, 24, 7, sx, 24 + i, 8, BETON)
			fill(sx, 25 + i, 7, sx, mini(28 + i, G + 2), 8, 0)
			if i > 3 and 29 + i < G: fill(sx, 29 + i, 7, sx, 29 + i, 8, BETON)
		put(22, 31, 6, NOT); put(17, 37, 6, NOT)
		fill(12, G, 7, 13, G, 8, GEHW)
		fill(13, G + 1, 9, 13, G + 3, 9, CONT[1])
		for x in range(15, 20): put(x, G + 1, 6, ABSP)
	if h2(k.x, k.y, 32) < .4:   # Bunker darunter
		fill(8, 4, 18, 24, 11, 30, BUNK); fill(9, 6, 19, 23, 10, 29, 0)
		fill(15, 6, 19, 15, 10, 29, BUNK); fill(15, 6, 24, 15, 7, 24, 0)
		for z in range(20, 29, 2): put(22, 6, z, SERV)
		put(10, 6, 28, KISTE); put(11, 6, 28, KISTE); put(9, 8, 23, NOT); put(23, 9, 24, NOT)
		fill(10, 6, 13, 11, 22, 13, GER); fill(10, 6, 14, 11, 7, 18, 0); fill(10, 5, 13, 11, 5, 18, BUNK)
