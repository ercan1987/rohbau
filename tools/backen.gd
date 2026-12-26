extends Node
## Rechnet die ganze Stadt aus: Blöcke, Licht und Fernmodell -> assets/stadt.bin. Aufruf: godot --headless --path . res://tools/backen.tscn
func _ready() -> void:
	var t0 := Time.get_ticks_msec(); var w := World.new(); w.gen = PlotGen.new(); w.set_process(false); Mesher._setup()
	for z in range(-7, 7): for x in range(-7, 7):
		var p := Plot.new(); p.key = Vector2i(x, z); w.gen.build(p); Lighting.init_plot(p); w.plots[p.key] = p; w._last_key = Vector2i(99999, 99999); Lighting.join_neighbours(w, p)
	print("Grundstücke in ms ", Time.get_ticks_msec() - t0)
	var f := FileAccess.open("res://assets/stadt.bin", FileAccess.WRITE); var kopf := []; var pos := 0; var teile: Array[PackedByteArray] = []; var quads := 0
	for i in 196:
		var p: Plot = w.plots[Vector2i(i % 14 - 7, i / 14 - 7)]; var r := PackedByteArray(); r.append_array(p.blocks); r.append_array(p.sky); r.append_array(p.blk); r.append_array(p.ht); r.append_array(p.top)
		var c := r.compress(FileAccess.COMPRESSION_ZSTD); kopf.append([pos, c.size(), p.low]); pos += c.size(); teile.append(c)
	var gruppen := []
	for g in 25:
		var a := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
		for i in 196:
			if (i % 14) / 3 + (i / 14) / 3 * 5 != g: continue
			var q := Fern.new(w.plots[Vector2i(i % 14 - 7, i / 14 - 7)], i)
			while not q.step(): pass
			a[0].append_array(q.v); a[1].append_array(q.n); a[2].append_array(q.col); a[3].append_array(q.u); quads += q.v.size() / 4
		# klein ablegen: Ort als Bytes und Halbworte, Rest je Viereck
		var b := StreamPeerBuffer.new()
		b.put_32(a[0].size() / 4)
		for i in a[0].size(): b.put_16(int(a[0][i].x)); b.put_u8(int(a[0][i].y)); b.put_16(int(a[0][i].z))
		for i in range(0, a[0].size(), 4): b.put_u8(DB.DIRS.find(Vector3i(a[1][i]))); b.put_u8(int(round(a[2][i].a * 255))); b.put_u8(int(a[3][i].x))
		gruppen.append(b.data_array)
	var fern := PackedByteArray(); var laengen := []
	for g: PackedByteArray in gruppen: laengen.append(g.size()); fern.append_array(g)
	var fc := fern.compress(FileAccess.COMPRESSION_ZSTD)
	f.store_var({"kopf": kopf, "fern": laengen, "fern_n": fern.size(), "fern_c": fc.size()}); f.store_buffer(fc)
	for c in teile: f.store_buffer(c)
	_karte(w)
	f.close(); print("Vierecke fern ", quads, "  Fern KB ", fc.size() / 1024, "  Blöcke KB ", pos / 1024, "  gesamt ms ", Time.get_ticks_msec() - t0); w.free(); get_tree().quit()

## Übersichtskarte: ein Bildpunkt je Meter
func _karte(w: World) -> void:
	var b := Image.create(384, 384, false, Image.FORMAT_RGB8)
	for x in 384: for z in 384:
		var p: Plot = w.plots[Vector2i((x >> 5) - 6, (z >> 5) - 6)]; var c := (x & 31) * 32 + (z & 31); var y := p.ht[c]; var id := p.blocks[c * 96 + y]
		var k := DB.layer_color[DB.tex[id * 6 + 2]] if id else Color.BLACK; var n := str(DB.blocks[id].key) if id else ""
		if y <= 24: k = Color("4a5566") if n == "asphalt" else Color("c8ced6") if n.begins_with("linie") or n.begins_with("zebra") else Color("7d8794") if n == "gehweg" else Color("2f7fc4") if n == "wasser" else k * .8
		else:
			var g := k.get_luminance(); k = Color(g * .95, g, g * 1.08).lerp(k, .4) * (.8 + minf(y - 24, 60) * .009); k = k.lerp(Color("8793a6"), .3)
			if x > 0 and z > 0: var l: Plot = w.plots[Vector2i(((x - 1) >> 5) - 6, ((z - 1) >> 5) - 6)]; var h := l.ht[((x - 1) & 31) * 32 + ((z - 1) & 31)]; k = k * (1.25 if h < y - 2 else .7 if h > y + 2 else 1.0)
		b.set_pixel(x, z, k.clamp())
	var f := FileAccess.open("res://assets/karte.bin", FileAccess.WRITE); f.store_buffer(b.save_webp_to_buffer(false)); f.close(); b.save_png("/tmp/karte.png")
