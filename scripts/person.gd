class_name Person
extends Node3D
## Ein Mensch: Passant, Polizist, Gangster, Freund oder Boss. Ein einziges Netz, Arme und Beine bewegt der Shader.
const HW := .28
const H := 1.74
const SKIN: Array[String] = ["f2c9a0", "e0a878", "b97a4e", "8a5534", "f5d7b8", "6b4128"]
const HAIR: Array[String] = ["2c2320", "6b4326", "c98f45", "8c8f94", "a8402a", "17171c"]
const SHIRT: Array[String] = ["d8432f", "2a73c4", "f2b11d", "3a9a5b", "8b5fbf", "f7f5ee", "ff8f5a", "49b0b0", "ff6b9d", "24272e"]
const PANTS: Array[String] = ["2f3e55", "4b4038", "5d6670", "27313c", "c9b48c", "1f2329"]
var game: Main
var who := "Jonas"
var look := {}
var body := {"pos": Vector3.ZERO, "vel": Vector3.ZERO, "on_floor": true, "hit_wall": false, "stepped": 0.0}
var yaw := 0.0
var goal := Vector3.INF
var corner := Vector2i.ZERO
var dir := -1
var job := "gehen"            # gehen, stehen, laden, cop, gang, freund, tanz
var hp := 60.0
var maxhp := 60.0
var gun := ""
var gang := ""
var boss := false
var wut := 0.0                # so lange noch feindselig
var feind: Node3D = null      # wen er gerade angreift
var tot := -1.0
var angst := 0.0
var favour := {}
var mat := Toon.mat()
var netz: MeshInstance3D
var bubble: Label3D
var calling := -1.0
var home := Vector3.ZERO
var stuck := 0.0
var speed := randf_range(1.2, 1.9)
var figur_nr := 0
var _tip := []
var _t := randf() * 9
var _bubble_t := 0.0
var _greet := randf_range(3, 12)
var _smooth := 0.0
var _hop := 0.0
var _schuss := randf_range(.4, 1.2)
var _seite := 1.0
var _seite_t := 0.0
var _sicht := false
var _sicht_t := 0.0
var _flash := 0.0
var _fall := 0.0
var _fest := 0
var raub := false              # will an deinen Tresor
var flieht := false
var steig := 0.0
var hacken := 0.0
var _zielt := 0.0
var mg: MeshInstance3D = null

static func make(g: Main, p: Vector3, n: String, style := {}) -> Person:
	var m := Person.new(); m.game = g; m.body.pos = p; m.who = n; m.home = p; m.corner = Karte.bei(p)
	m.look = {"skin": SKIN.pick_random(), "hair": HAIR.pick_random(), "shirt": SHIRT.pick_random(), "pants": PANTS.pick_random(), "hat": "", "frisur": randi() % 4, "extra": ""}
	m.look.merge(style, true); return m

## Körperteile einer Figur. Glied 1/2 Beine, 3/4 Arme, 8 Kopf
static func teile(l: Dictionary, weapon := "") -> Array:
	var sh: String = l.shirt; var pa: String = l.pants; var sk: String = l.skin; var ha: String = l.hair; var D := "1c1f26"; var dk := Color(sh).darkened(.22).to_html(false)
	var kopf := [["r", Vector3(0, 1.53, 0), Vector3(.27, .31, .28), sk, Vector3.ZERO, false, .11], ["b", Vector3(-.065, 1.55, -.138), Vector3(.045, .055, .012), "ffffff"], ["b", Vector3(.065, 1.55, -.138), Vector3(.045, .055, .012), "ffffff"], ["b", Vector3(-.06, 1.548, -.146), Vector3(.024, .036, .01), D], ["b", Vector3(.06, 1.548, -.146), Vector3(.024, .036, .01), D], ["r", Vector3(0, 1.505, -.15), Vector3(.05, .06, .05), Color(sk).darkened(.06).to_html(false), Vector3.ZERO, false, .02], ["b", Vector3(0, 1.435, -.138), Vector3(.08, .018, .012), "8a3b30"]]
	if l.get("hat", "") != "":
		kopf.append(["r", Vector3(0, 1.66, .01), Vector3(.3, .13, .31), l.hat, Vector3.ZERO, false, .06])
		if l.get("extra", "") != "muetze": kopf.append(["r", Vector3(0, 1.62, -.17), Vector3(.26, .03, .16), Color(l.hat).darkened(.25).to_html(false), Vector3.ZERO, false, .014])
	else:
		match int(l.get("frisur", 0)):
			0: kopf.append_array([["r", Vector3(0, 1.67, .015), Vector3(.3, .11, .31), ha, Vector3.ZERO, false, .05], ["r", Vector3(0, 1.58, .11), Vector3(.3, .22, .11), ha, Vector3.ZERO, false, .05]])
			1: kopf.append_array([["r", Vector3(0, 1.67, .02), Vector3(.31, .12, .32), ha, Vector3.ZERO, false, .055], ["r", Vector3(0, 1.47, .12), Vector3(.33, .42, .12), ha, Vector3.ZERO, false, .055], ["r", Vector3(-.145, 1.5, .03), Vector3(.05, .3, .16), ha, Vector3.ZERO, false, .024], ["r", Vector3(.145, 1.5, .03), Vector3(.05, .3, .16), ha, Vector3.ZERO, false, .024]])
			2: kopf.append(["r", Vector3(0, 1.71, 0), Vector3(.12, .16, .34), ha, Vector3.ZERO, false, .05])
			3: kopf.append_array([["e", Vector3(0, 1.67, .03), Vector3(.4, .3, .4), ha]])
	if l.get("extra", "") in ["brille", "boss"]: kopf.append_array([["b", Vector3(-.068, 1.55, -.152), Vector3(.1, .07, .02), D, Vector3.ZERO, .85], ["b", Vector3(.068, 1.55, -.152), Vector3(.1, .07, .02), D, Vector3.ZERO, .85], ["b", Vector3(0, 1.565, -.15), Vector3(.26, .014, .016), D]])
	if l.get("extra", "") == "bart": kopf.append(["r", Vector3(0, 1.43, -.09), Vector3(.24, .13, .13), ha, Vector3.ZERO, false, .05])
	if l.get("extra", "") == "maske": kopf.append(["r", Vector3(0, 1.46, -.03), Vector3(.285, .15, .25), D, Vector3.ZERO, false, .06])
	var b := [["r", Vector3(0, 1.08, 0), Vector3(.42, .5, .25), sh, Vector3.ZERO, false, .09], ["r", Vector3(0, .83, 0), Vector3(.36, .16, .235), pa, Vector3.ZERO, false, .06], ["c", Vector3(0, 1.36, 0), Vector3(.12, .1, .14), sk], ["b", Vector3(0, .895, 0), Vector3(.365, .035, .24), D], ["g", 8, Vector3(0, 1.38, 0), kopf]]
	if l.get("weste", "") != "": b.append_array([["r", Vector3(0, 1.1, 0), Vector3(.46, .38, .3), l.weste, Vector3.ZERO, false, .06], ["b", Vector3(0, 1.16, .152), Vector3(.28, .07, .01), "f7f5ee"]])
	if l.get("extra", "") == "boss": b.append_array([["t", Vector3(0, 1.17, -.128), Vector3(.13, .28, .012), "f7f5ee", Vector3.ZERO, false, [1.7, 1.0, 0.0]], ["b", Vector3(0, 1.13, -.137), Vector3(.045, .22, .01), "d8a12a"]])
	for s: int in [0, 1]:
		var x := -.1 if s == 0 else .1
		b.append(["g", 1 + s, Vector3(x, .8, 0), [["r", Vector3(x, .46, 0), Vector3(.165, .7, .185), pa, Vector3.ZERO, false, .055], ["r", Vector3(x, .06, -.04), Vector3(.15, .12, .29), l.get("schuh", "f1f1f1"), Vector3.ZERO, false, .045]]])
		var ax := -.265 if s == 0 else .265; var arm := [["r", Vector3(ax, 1.14, 0), Vector3(.135, .36, .15), sh, Vector3.ZERO, false, .055], ["r", Vector3(ax, .9, 0), Vector3(.1, .3, .11), sk if l.get("extra", "") != "boss" else dk, Vector3.ZERO, false, .04], ["r", Vector3(ax, .74, 0), Vector3(.095, .11, .11), sk, Vector3.ZERO, false, .04]]
		if s == 1 and weapon != "":
			for t: Array in Toon.tool_parts(weapon):
				# Waffe zeigt nach unten, wenn der Arm hängt
				var q := t.duplicate(); var r := Basis(Vector3.RIGHT, -PI / 2); q[1] = r * t[1] + Vector3(ax, .72, -.03); var e: Vector3 = (r * Basis.from_euler((t[4] if t.size() > 4 else Vector3.ZERO) * PI / 180.0)).get_euler() * 180.0 / PI
				if q.size() > 4: q[4] = e
				else: q.append(e)
				arm.append(q)
		b.append(["g", 3 + s, Vector3(ax, 1.28, 0), arm])
	return b

func _ready() -> void:
	position = body.pos; netz = Toon.node(teile(look, gun), mat, self)
	if boss: scale = Vector3.ONE * 1.12
func ruesten(k: String) -> void:
	gun = k
	if netz: netz.mesh = Toon.mesh(teile(look, gun))

func sagt(t: String, sec := 2.6, col := UI.PAPER) -> void:
	if tot >= 0: return
	if not bubble:
		bubble = Label3D.new(); bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED; bubble.font = UI.semi; bubble.font_size = 44; bubble.outline_size = 14; bubble.pixel_size = .0052; bubble.position.y = 2.1; bubble.outline_modulate = UI.INK; bubble.width = 620; bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; bubble.offset = Vector2(0, 30); add_child(bubble)
	bubble.visible = true; bubble.text = t; bubble.modulate = col; _bubble_t = sec

func call_police(what: String, sev: int, sec := 7.0) -> void: calling = sec; _tip = [what, sev]; goal = Vector3.INF

func pose(sp: float) -> void:
	var sw := sin(_t * (4.0 + sp * 2.2)) * clampf(sp * .4, 0, .95); var a := Vector4(sw, -sw, -sw * .8, sw * .8); var b := Vector4.ZERO
	if _zielt > 0 and gun != "" and gun != "schlaeger": a.w = 1.5; a.z = 1.32; b.x = -.5
	elif _zielt > 0: a.w = 1.2 + sin(_t * 14) * .9
	elif calling > 0: a.w = 2.5
	elif job == "tanz": a = Vector4(sin(_t * 7) * .3, -sin(_t * 7) * .3, 2.4 + sin(_t * 7) * .6, 2.4 - sin(_t * 7) * .6); b.w = sin(_t * 3.5) * .4
	elif angst > 0 and sp < .3: a.z = 2.9; a.w = 2.9
	elif _bubble_t > 0 and sp < .2: a.w = 1.1 + sin(_t * 7) * .3
	mat.set_shader_parameter("glied", a); mat.set_shader_parameter("glied2", b)

func feindlich() -> bool: return tot < 0 and (job == "gang" and wut > 0 or job == "cop" and game.police.stars > 1)

## Treffer. von = Ort des Schützen, taeter = Spieler oder Person
func treffer(n: float, von: Vector3, taeter: Node = null, stoss := 2.0) -> void:
	if tot >= 0: return
	if boss and game.krieg.bosstreffer(self): return
	hp -= n; _flash = .12; var d := (body.pos - von) as Vector3; d.y = 0; body.vel += d.normalized() * stoss
	if job == "gang": wut = maxf(wut, 25); game.gangs.alarm(gang, body.pos, 26)
	elif job in ["gehen", "stehen", "laden", "tanz"]: angst = 14; goal = Vector3.INF
	if taeter is Person and (job in ["gang", "freund", "cop"]): feind = taeter
	elif taeter is Player: feind = null
	if hp <= 0: _aus(von, taeter)
	elif randf() < .4: sagt(["Au!", "Hey!", "Spinnst du?", "Mein Anzug!"].pick_random(), 1.2)

func _aus(von: Vector3, taeter: Node) -> void:
	tot = 0.0; calling = -1; _zielt = 0
	if bubble: bubble.visible = false
	var d := body.pos - von as Vector3; d.y = 0; body.vel = d.normalized() * 3.5 + Vector3(0, 3, 0); _fall = 1.0 if d.dot(Vector3(-sin(yaw), 0, -cos(yaw))) < 0 else -1.0
	Sfx.at("autsch", body.pos, .8, randf_range(.7, 1.1))
	var geld: int = 1200 if boss else {"gang": randi_range(35, 90), "cop": randi_range(20, 50), "laden": randi_range(40, 80)}.get(job, randi_range(5, 45))
	if get_meta("reich", false): geld *= 6
	if job != "freund": game.fx.geld(body.pos + Vector3(0, .6, 0), geld)
	if gun != "" and gun != "schlaeger" and randf() < .5: game.fx.drop(body.pos + Vector3(0, .8, 0), DB.id("munition" if gun != "schrotflinte" else "schrot"), randi_range(8, 20) if gun != "schrotflinte" else 5)
	if boss: game.fx.drop(body.pos + Vector3(0, .8, 0), DB.id(gun), 1)
	var ich: bool = taeter is Player or (taeter is Vehicle and taeter.rider)
	if ich or taeter is Versteck or taeter is Person and taeter.job == "freund":
		Bus.quest_event.emit("aus_" + (gang if job == "gang" else job), 1)
		if boss: Bus.quest_event.emit("boss_" + gang, 1)
	if ich:
		if job == "cop": game.police.crime("Angriff auf Beamte", 1)
		elif job != "gang": game.police.crime("Angriff auf Passanten", 1)
		else: game.reich.ruhm(8 if not boss else 250, "")
	if job == "gang" and Gangs.WER.has(gang): game.gangs.verlust(self); if ich and not raub: game.krieg.aendern(gang, -2)

# ---------- Takt ----------
var _acc := 0.0
var _slot := randi() % 3
func _process(dt: float) -> void:
	if not game.laeuft(): return
	_acc += dt; var fern := (body.pos as Vector3).distance_squared_to(game.player.pos()) > 26.0 * 26.0
	if fern and (Engine.get_process_frames() + _slot) % 3 != 0: return
	var n := clampi(ceili(_acc / .034), 1, 4); var d := minf(_acc / n, .04); _acc = 0
	for i in n: if not is_queued_for_deletion(): _tick(d)
	_zeige(fern)

func _zeige(_fern: bool) -> void:
	position = body.pos - Vector3(0, _smooth, 0)
	if tot >= 0: var k := minf(1, tot * 3.2); rotation = Vector3(_fall * k * k * PI / 2, yaw, 0); position.y += .12 * k
	else: rotation = Vector3(0, yaw, 0); pose(Vector2(body.vel.x, body.vel.z).length())
	var l := game.world.light_at(position + Vector3(0, 1, 0)); mat.set_shader_parameter("lsky", l.x); mat.set_shader_parameter("lblk", l.y); mat.set_shader_parameter("flash", 1.0 if _flash > 0 else 0.0)

func _dreh(p: Vector3, dt: float, k := 8.0) -> void: yaw = lerp_angle(yaw, atan2(-(p.x - body.pos.x), -(p.z - body.pos.z)), 1 - exp(-k * dt))

## Auf ein Ziel zugehen und um Hindernisse herum
func _geh(ziel: Vector3, tempo: float, dt: float, nah := .5) -> Vector3:
	var to := ziel - body.pos as Vector3; to.y = 0
	if to.length() < nah: return Vector3.ZERO
	var v := to.normalized()
	if body.hit_wall: stuck += dt
	else: stuck = maxf(0, stuck - dt * .7)
	if stuck > .35:
		v = v.rotated(Vector3.UP, 1.35 * (1.0 if int(stuck * .5 + get_instance_id() % 2) % 2 else -1.0))
		if body.on_floor and body.hit_wall and randf() < dt * 3: body.vel.y = 7.4
	if stuck > 5: stuck = 0
	_dreh(body.pos + v, dt); return v * tempo

func _tick(dt: float) -> void:
	_t += dt; _flash -= dt; _hop -= dt; angst -= dt; wut -= dt; _zielt -= dt
	var p: Vector3 = body.pos; var w := game.world
	if not w.is_loaded(floori(p.x), floori(p.z)): return
	if _bubble_t > 0:
		_bubble_t -= dt
		if _bubble_t <= 0 and bubble: bubble.visible = false
	var v: Vector3 = body.vel; v.y = maxf(v.y - 22 * dt, -30)
	if tot >= 0:
		tot += dt; v.x *= exp(-3 * dt); v.z *= exp(-3 * dt); body.vel = v; w.move_body(body, .2, .4, dt, false)
		if tot > 9: queue_free()
		return
	var geh := Vector3.ZERO; var pl := game.player; var pp := pl.pos(); var d := p.distance_to(pp)
	if calling > 0:
		calling -= dt; sagt("Polizei? Kommen Sie schnell! %d" % ceili(calling), .3, Color("ff9d85")); _dreh(pp, dt)
		if calling <= 0: calling = -1; game.police.report(_tip[0], _tip[1]); Bus.toast.emit("%s hat dich gemeldet" % who, "kamera")
	elif job in ["cop", "gang", "freund"]: geh = _kaempfer(dt, d)
	elif angst > 0:
		var weg := p - pp; weg.y = 0; geh = _geh(p + weg.normalized().rotated(Vector3.UP, sin(_t * .4) * .5) * 6, 4.6, dt) if d < 34 else Vector3.ZERO
	elif job == "gehen":
		if d < 3.2 and pl.riding == null and pl.ruhig(): _dreh(pp, dt, 5); _gruss(dt)
		else:
			if goal == Vector3.INF: goal = game.people.next_goal(self)
			geh = _geh(goal, speed, dt, .4)
			if geh == Vector3.ZERO: goal = Vector3.INF
			if stuck > 3:
				stuck = 0; goal = Vector3.INF; _fest += 1
				if _fest > 2 and (not game.people._seen(p) or d > 40): queue_free(); return
				if dir >= 0: corner -= Karte.DV[dir]; dir = dir ^ 1
	elif job != "tanz" and d < 6: _dreh(pp, dt, 5); _gruss(dt)
	# Autos ausweichen
	if _hop < 0 and job != "cop":
		for c: Vehicle in game.traffic.cars():
			if absf(c.speed) < 3 or c.kind == "heli": continue
			var to := p - c.body.pos as Vector3; to.y = 0
			if to.length() < 5.5 and to.normalized().dot(c.fahrt()) > .7 and absf(to.dot(c.fahrt().cross(Vector3.UP))) < 1.6 and randf() < .75: _hop = .8; var s := c.heading().cross(Vector3.UP); goal = p + s * (4.0 if s.dot(to) >= 0 else -4.0); v.y = 4.5; if c.rider: sagt(["Hey!", "Augen auf!", "Führerschein gewonnen?"].pick_random(), 1.5)
	if _hop > 0 and goal != Vector3.INF: var g := goal - p; g.y = 0; geh = g.normalized() * 5
	v.x = lerpf(v.x, geh.x, 1 - exp(-12 * dt)); v.z = lerpf(v.z, geh.z, 1 - exp(-12 * dt))
	if w.gb(floori(p.x), floori(p.y + .5), floori(p.z)) == 50: v.y = lerpf(v.y, 1.2, .2)
	if steig != 0: v.y = steig; steig = 0
	body.vel = v; w.move_body(body, HW, H, dt, true); _smooth = (_smooth + body.stepped) * exp(-10 * dt)
	if body.pos.y < -5: queue_free()

func _gruss(dt: float) -> void:
	_greet -= dt
	if _greet < 0 and _bubble_t <= 0: _greet = randf_range(14, 30); sagt(game.people.spruch(self), 2.6)

## Gemeinsames Verhalten für alle Bewaffneten
func _kaempfer(dt: float, dp: float) -> Vector3:
	var pl := game.player; var p: Vector3 = body.pos; var z: Node3D = null
	if boss: game.krieg.bosstakt(self, dt)
	if feind and (not is_instance_valid(feind) or feind.tot >= 0): feind = null
	if job == "freund":
		if not feind or randf() < dt * .5: feind = game.people.naechster_feind(self, 26)
		z = feind
		if not z:
			var ab := 3.5 + figur_nr * 1.4
			if home != Vector3.ZERO: return _geh(home, 2.0, dt, 1.5)
			return _geh(pl.pos(), 6.4 if dp > 9 else 3.5, dt, ab) if dp > ab else Vector3.ZERO
	elif flieht:
		if dp > 45: queue_free()
		return _geh(p + (p - pl.pos()).normalized() * 9, 5.0, dt)
	elif raub:
		if feind == null and randf() < dt * 2: feind = game.people.naechster_freund(self, 11)
		if feind: z = feind
		elif dp < 13 and pl.hp > 0 and pl.riding == null and game.world.sees(p + Vector3(0, 1.45, 0), pl.pos() + Vector3(0, 1.2, 0)): z = pl
		else: return game.versteck.raeuber(self, dt)
	elif feind: z = feind
	elif job == "gang" and wut > 0: z = pl
	elif job == "cop":
		if game.police.stars > 0: return game.police.walk(self, dt)
		return _geh(home, 1.6, dt, 1.0)
	else:
		# Wache schiebt Dienst, wird aber nervös, wenn du bewaffnet ins Gelände kommst
		if dp < 7: _dreh(pl.pos(), dt, 5)
		return _geh(home, 1.6, dt, 1.2)
	return kampf(z, dt)

func kampf(z: Node3D, dt: float) -> Vector3:
	var p: Vector3 = body.pos; var zp: Vector3 = z.pos() if z is Player else z.body.pos; var d := p.distance_to(zp); var g: Dictionary = DB.items[DB.id(gun)].gun if gun != "" and gun != "schlaeger" else {}
	_sicht_t -= dt
	if _sicht_t <= 0: _sicht_t = .25; _sicht = game.world.sees(p + Vector3(0, 1.45, 0), zp + Vector3(0, 1.2, 0))
	var weit := 1.7 if g.is_empty() else clampf(float(g.range) * .42, 8, 24)
	if has_meta("turm"):
		weit = 36
		if not _sicht or d > weit: return Vector3.ZERO
	if not _sicht or d > weit: _zielt = maxf(_zielt, 0); return _geh(zp, 4.9 if not boss else 4.2, dt, 1.2)
	_dreh(zp, dt, 10); _zielt = .5; _schuss -= dt; _seite_t -= dt
	if _seite_t < 0: _seite_t = randf_range(.8, 2.2); _seite = [-1.0, 0.0, 1.0].pick_random()
	if _schuss < 0:
		if g.is_empty():
			_schuss = .9; Sfx.at("hieb_holz", p, .7)
			if z is Player: z.hurt(14, p)
			else: z.treffer(16, p, self)
		else:
			var salve: bool = g.auto and randf() < .75; _schuss = g.rate * (1.6 if salve else 1.0) if salve else randf_range(.7, 1.5) * (.7 if boss else 1.0)
			var m := p + Vector3(0, 1.32, 0) + Vector3(-sin(yaw), 0, -cos(yaw)) * .7; var q := zp + Vector3(0, .95, 0); var streu := .05 + d * .0012 + (.03 if z is Player and Vector2(z.body.vel.x, z.body.vel.z).length() > 5 else 0.0)
			game.kampf.schuss(m, (q - m).normalized(), g, self, streu, .42 if not boss else .6)
	if g.is_empty() or has_meta("turm"): return Vector3.ZERO
	var s := Vector3(cos(yaw), 0, -sin(yaw)) * _seite * 2.4
	return s if not game.world.box_hits(p + s.normalized() * .6 + Vector3(0, .05, 0), HW, H) else Vector3.ZERO
