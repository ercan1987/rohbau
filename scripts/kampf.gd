class_name Kampf
extends Node3D
## Schüsse, Raketen, Granaten und Explosionen. Wände halten Kugeln auf, Sprengstoff reißt echte Löcher.
var game: Main
var flug: Array = []             # {k, pos, vel, t, who, n}
var zuender: Array = []          # [Zelle, Restzeit]
var _spur := MeshInstance3D.new()
var _im := ImmediateMesh.new()
var _linien: Array = []          # [a, b, Rest]
var blitz := OmniLight3D.new()
var _laerm := 0.0

func _ready() -> void:
	_spur.mesh = _im; _spur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _spur.custom_aabb = AABB(Vector3(-400, -10, -400), Vector3(800, 200, 800))
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.cull_mode = BaseMaterial3D.CULL_DISABLED; _spur.material_override = m; add_child(_spur)

## Was trifft ein Strahl zuerst? {t, node} oder {t, zelle, id}
func strahl(from: Vector3, dir: Vector3, reach: float, who: Node) -> Dictionary:
	var h := game.world.ray(from, dir, reach); var o := {"t": reach}
	if h.size(): o = {"t": h.t, "zelle": h.pos, "id": h.id, "normal": h.normal}
	var fr: bool = who is Player or who is Versteck or (who is Person and who.job == "freund")
	for m: Person in game.people.all():
		if m == who or m.tot >= 0 or (fr and m.job == "freund") or (who is Person and not fr and m.job == who.job): continue
		if (m.body.pos - from).dot(dir) < -.5: continue
		var a: Variant = AABB(m.body.pos - Vector3(.32, 0, .32), Vector3(.64, 1.8, .64)).intersects_segment(from, from + dir * o.t)
		if a != null: o = {"t": from.distance_to(a), "node": m, "kopf": a.y - m.body.pos.y > 1.18}
	var ausser: Node = who.riding if who is Player else null
	var c := game.traffic.hit(from, dir, o.t, ausser)
	if c.size(): o = {"t": c.t, "node": c.car}
	if not who is Player and not fr and game.player.riding == null and game.player.hp > 0:
		var a: Variant = AABB(game.player.pos() - Vector3(.3, 0, .3), Vector3(.6, 1.75, .6)).intersects_segment(from, from + dir * o.t)
		if a != null: o = {"t": from.distance_to(a), "node": game.player}
	return o

func schuss(from: Vector3, dir: Vector3, g: Dictionary, who: Node, streu: float, kraft := 1.0, muendung := Vector3.INF) -> void:
	var mu := from if muendung == Vector3.INF else muendung
	if g.boom > 0: werfen("rakete", mu, dir * 34, who); Sfx.at("rakete", mu, .9)
	else:
		for i in int(g.pellets):
			var d := (dir + Vector3(randfn(0, streu), randfn(0, streu), randfn(0, streu))).normalized(); var h := strahl(from, d, g.range, who); var end: Vector3 = from + d * h.t
			if i < 4: _linien.append([mu, end, .06])
			if h.has("node"): _trifft(h, g.dmg * kraft, from, who, end)
			elif h.has("id"): _wand(h, end, who, g.dmg)
		Sfx.at({12.0: "schuss_mp", 11.0: "schuss_schrot", 20.0: "schuss_gewehr", 95.0: "schuss_gross"}.get(float(g.dmg), "schuss_pistole"), mu, .85 if who is Player else .6, 1.0)
	game.fx.muendung(mu, who is Player)
	if who is Player: laerm(mu, 34); game.coups.krach()

## Schüsse erschrecken Leute und rufen die Polizei auf den Plan
func laerm(p: Vector3, r: float) -> void:
	for m: Person in game.people.all():
		if m.tot < 0 and m.job in ["gehen", "stehen", "laden", "tanz"] and m.body.pos.distance_to(p) < r: m.angst = maxf(m.angst, 9)
	if _laerm <= 0: _laerm = 6.0; game.police.crime("Schüsse gefallen", 1, r)

func _trifft(h: Dictionary, dmg: float, from: Vector3, who: Node, at: Vector3) -> void:
	var n: Node = h.node
	if n is Person:
		n.treffer(dmg * (2.2 if h.kopf else 1.0), from, who); game.fx.funken(at, Color("ff5a5a"), 5)
		if who is Player: game.hud.treffer(n.tot >= 0, h.kopf)
	elif n is Vehicle: n.schaden(dmg * .55, who); game.fx.funken(at, Color("ffd35a"), 5); Sfx.at("hieb_metall", at, .5)
	elif n is Player: n.hurt(dmg, from)

func _wand(h: Dictionary, at: Vector3, who: Node, dmg: float) -> void:
	var id: int = h.id; var z: Vector3i = h.zelle; var b: Dictionary = DB.blocks[id]
	game.fx.chips(at, id, 4); Sfx.at("hieb_" + str(b.snd), at, .35)
	if b.key == "dynamit": zuender.append([z, .05, who]); return
	if id == 100: game.krieg.generator(z, dmg); return
	if DB.weak[id] == 1 and (id == 41 or dmg >= 12):
		game.world.set_block(z, 0, false); game.fx.chips(Vector3(z) + Vector3.ONE * .5, id, 12)
		if id == 107: game.fx.drop(Vector3(z) + Vector3.ONE * .5, DB.id("schmuck"), 1)
		Sfx.at("weg_glas" if id == 41 else "weg_metall", at, .8)

func werfen(k: String, p: Vector3, v: Vector3, who: Node) -> void:
	var n := MeshInstance3D.new(); n.mesh = Toon.mesh([["c", Vector3.ZERO, Vector3(.1, .5, .1), "5d6b3a", Vector3(90, 0, 0)], ["e", Vector3(0, 0, -.28), Vector3(.11, .11, .22), "e8552d"], ["e", Vector3(0, 0, .34), Vector3(.16, .16, .5), "ffc533", Vector3.ZERO, true]] if k == "rakete" else Toon.tool_parts("granate")); n.material_override = Toon.mat(); add_child(n); n.position = p
	flug.append({"k": k, "pos": p, "vel": v, "t": 0.0, "who": who, "n": n})

func zuende(z: Vector3i, sek := 3.0) -> void:
	for e: Array in zuender: if e[0] == z: return
	zuender.append([z, sek, game.player]); Sfx.at("klick", Vector3(z), 1)

func _process(dt: float) -> void:
	if not game.laeuft(): return
	_laerm -= dt
	for e: Array in zuender:
		var vor: float = e[1]; e[1] -= dt
		if e[1] > 0 and fmod(vor, .5) < fmod(e[1], .5): Sfx.at("piep", Vector3(e[0]), .8); game.fx.funken(Vector3(e[0]) + Vector3(.5, 1.1, .5), Color("ffb02e"), 6)
	for e: Array in zuender.filter(func(q: Array) -> bool: return q[1] <= 0):
		zuender.erase(e)
		if game.world.gv(e[0]) == 63: game.world.set_block(e[0], 0, false); explosion(Vector3(e[0]) + Vector3.ONE * .5, 3.6, 130, e[2])
	for f: Dictionary in flug.duplicate():
		f.t += dt; var v: Vector3 = f.vel
		if f.k == "granate": v.y -= 18 * dt
		var l := v.length() * dt; var h := strahl(f.pos, v.normalized(), l + .1, f.who); var ende: bool = f.t > (2.6 if f.k == "granate" else 4.0)
		if h.has("node") and f.k == "rakete": ende = true; f.pos += v.normalized() * h.t
		elif h.has("id"):
			if f.k == "rakete": ende = true; f.pos += v.normalized() * maxf(0, h.t - .2)
			else:
				var n := Vector3(h.normal); v = v.bounce(n) * .42; l = 0
				if v.length() > 1.5: Sfx.at("hieb_metall", f.pos, .4)
		f.vel = v
		if ende: flug.erase(f); f.n.queue_free(); explosion(f.pos, 3.4 if f.k == "rakete" else 2.7, 120, f.who)
		else:
			f.pos += v * dt * (1.0 if l > 0 else .2); f.n.position = f.pos
			if v.length() > 2: f.n.look_at(f.pos + v, Vector3.UP if absf(v.normalized().y) < .98 else Vector3.RIGHT)
			if f.k == "rakete" and Engine.get_process_frames() % 3 == 0: game.fx.rauch(f.pos, .35, Color(.8, .8, .8))
	_im.clear_surfaces()
	if _linien.size():
		var cam := game.player.cam.global_position; _im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for e: Array in _linien:
			var a: Vector3 = e[0]; var b: Vector3 = e[1]; var s := (b - a).cross(cam - a).normalized() * .018 * clampf(cam.distance_to(b) * .12, 1, 3); var k := Color(1, .85, .5, e[2] * 9)
			for q: Vector3 in [a - s, a + s, b + s, a - s, b + s, b - s]: _im.surface_set_color(k); _im.surface_add_vertex(q)
			e[2] -= dt
		_im.surface_end(); _linien = _linien.filter(func(e: Array) -> bool: return e[2] > 0)

## r = Radius in Blöcken. Härte über 9 hält stand, Panzerbeton immer
func explosion(c: Vector3, r: float, dmg: float, who: Node, bloecke := true) -> void:
	if who is Player and game.crew.hat("bumm"): r *= 1.33
	if who is Player: game.coups.krach(); Bus.quest_event.emit("knall", 1)
	var w := game.world; var z := Vector3i(c.floor()); var n := ceili(r); var teile: Array = []; var beute := 0
	if bloecke:
		for x in range(-n, n + 1): for y in range(-n, n + 1): for q in range(-n, n + 1):
			var v := z + Vector3i(x, y, q); var d := (Vector3(v) + Vector3.ONE * .5).distance_to(c)
			if d > r + randf() * .5 - .25 or v.y < 2: continue
			var id := w.gv(v)
			if id == 0 or id == 50: continue
			var h: float = DB.hard[id]
			if h > 11 or h * (d / r) > 5.5 and h < 8: continue
			var k: String = DB.blocks[id].key
			match k:
				"dynamit": zuender.append([v, randf_range(.1, .25), who]); continue
				"automat": beute += randi_range(260, 480); Bus.quest_event.emit("automat", 1); game.fx.drop(Vector3(v) + Vector3.ONE * .5, DB.id("elektronik"), 1)
				"tresor":
					if game.coups.tresor(v): w.set_block(v, 0, false); continue
					beute += randi_range(900, 1600); Bus.quest_event.emit("tresor", 1); if randf() < .6: game.fx.drop(Vector3(v) + Vector3.ONE * .5, DB.id("schmuck"), 1)
				"generator": game.krieg.gen_weg(v)
				"vitrine": game.fx.drop(Vector3(v) + Vector3.ONE * .5, DB.id("schmuck"), 1)
				"gold": game.fx.drop(Vector3(v) + Vector3.ONE * .5, id, 1)
			if teile.size() < 34 and (randf() < .5 or d > r * .6): teile.append([v, id])
			w.set_block(v, 0, false)
	if beute > 0: game.fx.geld(c + Vector3(0, .5, 0), beute, 9)
	game.fx.truemmer(teile, c); game.fx.feuerball(c, r); Sfx.at("bumm", c, 1.4)
	var pp := game.player.pos() + Vector3(0, .9, 0); var dp := pp.distance_to(c); game.player._shake = maxf(game.player._shake, clampf(1.7 - dp * .04, 0, 1.5))
	if dp < r * 2.0: game.player.hurt(dmg * .75 * (1.0 - dp / (r * 2.0)), c)
	for m: Person in game.people.all():
		var d: float = (m.body.pos + Vector3(0, .9, 0)).distance_to(c)
		if d < r * 2.1: m.treffer(dmg * (1.15 - d / (r * 2.1)), c, who, 9)
		elif d < 40 and m.job in ["gehen", "stehen", "laden", "tanz"]: m.angst = 14
	for v: Vehicle in game.traffic.cars():
		var d: float = (v.body.pos + Vector3(0, .6, 0)).distance_to(c)
		if d < r * 2.2: v.schaden(dmg * (1.2 - d / (r * 2.2)), who); v.body.vel += (v.body.pos - c + Vector3(0, 2, 0)).normalized() * 6
	if who is Player: game.police.crime("Explosion", 2, 46); game.reich.ruhm(randi_range(6, 14), "")
