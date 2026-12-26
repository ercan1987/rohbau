class_name Person
extends Node3D
## Ein Mensch: Passant, Polizist, Gangster, Freund oder Boss. Ein einziges Netz, Arme und Beine bewegt der Shader.
const HW := .32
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
var fest_ort := Vector3.INF
var fest_t := 0.0
var _zielt := 0.0
var mg: MeshInstance3D = null

static func make(g: Main, p: Vector3, n: String, style := {}) -> Person:
	var m := Person.new(); m.game = g; m.body.pos = p; m.who = n; m.home = p; m.corner = Karte.bei(p)
	m.look = {"skin": SKIN.pick_random(), "hair": HAIR.pick_random(), "shirt": SHIRT.pick_random(), "pants": PANTS.pick_random(), "hat": "", "frisur": randi() % 4, "extra": ""}
	if style.is_empty():
		# Passanten: Mützen, Kappen, Brillen und Bärte bunt gemischt
		var r := randf()
		if r < .16: m.look.hat = SHIRT.pick_random(); m.look.extra = "muetze" if randf() < .5 else ""
		elif r < .3: m.look.extra = "brille"
		elif r < .42: m.look.extra = "bart"
	m.look.merge(style, true); return m

## Körperteile einer Figur. Glied 1/2 Beine, 3/4 Arme, 8 Kopf
static func teile(l: Dictionary, weapon := "") -> Array: return Figur.teile(l, weapon)
var fig := Figur.new()

func _ready() -> void:
	if job == "gang" or job == "cop": look["brau"] = 1
	position = body.pos; netz = Toon.node(teile(look, gun), mat, self)
	if boss: scale = Vector3.ONE * 1.12
func ruesten(k: String) -> void:
	gun = k
	if netz: netz.mesh = Toon.mesh(teile(look, gun), _fein)

func sagt(t: String, sec := 2.6, col := UI.PAPER) -> void:
	if tot >= 0: return
	if not bubble:
		bubble = Label3D.new(); bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED; bubble.font = UI.semi; bubble.font_size = 44; bubble.outline_size = 14; bubble.pixel_size = .0052; bubble.position.y = 2.15; bubble.outline_modulate = UI.INK; bubble.width = 620; bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; bubble.offset = Vector2(0, 30); add_child(bubble)
	bubble.visible = true; bubble.text = t; bubble.modulate = col; _bubble_t = sec

func call_police(what: String, sev: int, sec := 7.0) -> void: calling = sec; _tip = [what, sev]; goal = Vector3.INF

func pose(sp: float, dt: float, mehr := {}) -> void:
	var e := {"tempo": sp, "boden": body.on_floor or tot >= 0, "vy": body.vel.y, "waffe": gun, "zielt": _zielt > 0, "ruf": calling > 0, "tanz": job == "tanz", "haende": angst > 0 and sp < .3 and gun == "", "redet": _bubble_t > 0, "faellt": tot >= 0, "nick": _nick, "dreh": _kopf_dreh}
	if sp > .3: e["winkel"] = atan2(-body.vel.x, -body.vel.z) - yaw
	e.merge(mehr, true); fig.takt(dt, e, mat)
var _fein := true
var _nick := 0.0
var _kopf_dreh := 0.0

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
	# Die Spielfigur steuert allein player.gd. Godot schaltet _process beim Einhängen wieder ein, deshalb hier doppelt gesichert
	if job == "spieler": set_process(false); return
	if not game.laeuft(): return
	_acc += dt; var d2 := (body.pos as Vector3).distance_squared_to(game.player.pos()); var nahe := 16.0 if game.touch.on else 26.0; var fern := d2 > nahe * nahe
	if fern and (Engine.get_process_frames() + _slot) % (3 if d2 < 45.0 * 45.0 else 5) != 0: return
	# In der Ferne reicht ein einfaches Netz aus glatten Kästen
	if _fein != (d2 < (nahe * (1.1 if _fein else .95)) ** 2): _fein = not _fein; netz.mesh = Toon.mesh(teile(look, gun), _fein)
	var n := clampi(ceili(_acc / .034), 1, 4); var d := minf(_acc / n, .04); _acc = 0
	for i in n: if not is_queued_for_deletion(): _tick(d)
	_zeige(fern, d * n)

func _zeige(_fern: bool, dt := .016) -> void:
	position = body.pos - Vector3(0, _smooth, 0)
	if tot >= 0: var k := minf(1, tot * 3.2); rotation = Vector3(_fall * k * k * PI / 2, yaw, 0); position.y += .12 * k
	else: rotation = Vector3(0, yaw, 0)
	if not _fern or tot < 0: _blick(); pose(Vector2(body.vel.x, body.vel.z).length() if tot < 0 else 0.0, dt)
	var l := game.world.light_at(position + Vector3(0, 1, 0)); mat.set_shader_parameter("lsky", l.x); mat.set_shader_parameter("lblk", l.y); mat.set_shader_parameter("flash", 1.0 if _flash > 0 else 0.0)

## Kopf folgt dem Spieler, wenn er nah ist, beim Zielen dem Gegner
func _blick() -> void:
	var o := game.player.pos() + Vector3(0, 1.4, 0) - body.pos - Vector3(0, 1.4, 0) as Vector3; var d := o.length(); _nick = 0; _kopf_dreh = 0
	if tot >= 0 or d > 9 or d < .3 or job == "tanz" or _zielt > 0 and feind != null: return
	var w := wrapf(atan2(-o.x, -o.z) - yaw, -PI, PI)
	if absf(w) < 1.5: _kopf_dreh = w; _nick = clampf(atan2(o.y, Vector2(o.x, o.z).length()), -.5, .5)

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

## Wer in einem Spalt klemmt und nicht zu sehen ist, kommt von einer freien Stelle mit Blick aufs Ziel wieder
var _klemm := 0.0
func _frei(zp: Vector3) -> bool:
	if game.people._seen(body.pos) and game.world.sees(game.player.eye(), body.pos + Vector3(0, 1.2, 0)): return false
	var w := game.world; var y := floorf(zp.y + .1)
	for i in 24:
		var a := randf() * TAU; var at := Vector3(zp.x, y + .02, zp.z) + Vector3(cos(a), 0, sin(a)) * randf_range(8, 16)
		if not w.is_loaded(floori(at.x), floori(at.z)) or not w.solid(floori(at.x), int(y) - 1, floori(at.z)) or w.box_hits(at, HW, H) or game.people._seen(at): continue
		if w.sees(at + Vector3(0, 1.45, 0), zp + Vector3(0, 1.2, 0)): body.pos = at; body.vel = Vector3.ZERO; return true
	return false

func kampf(z: Node3D, dt: float) -> Vector3:
	var p: Vector3 = body.pos; var zp: Vector3 = z.pos() if z is Player else z.body.pos; var d := p.distance_to(zp); var g: Dictionary = DB.items[DB.id(gun)].gun if gun != "" and gun != "schlaeger" else {}
	_sicht_t -= dt
	if _sicht_t <= 0: _sicht_t = .25; _sicht = game.world.sees(p + Vector3(0, 1.45, 0), zp + Vector3(0, 1.2, 0))
	var weit := 1.7 if g.is_empty() else clampf(float(g.range) * .42, 8, 24)
	if has_meta("turm"):
		weit = 36
		if not _sicht or d > weit: return Vector3.ZERO
	if not _sicht and stuck > 2 and not boss: _klemm += dt
	elif _sicht: _klemm = 0
	if _klemm > 4 and _frei(zp): _klemm = 0; stuck = 0; return Vector3.ZERO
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
			var m := p + Vector3(0, 1.2, 0) + Vector3(-sin(yaw), 0, -cos(yaw)) * .7; var q := zp + Vector3(0, .95, 0); var streu := .05 + d * .0012 + (.03 if z is Player and Vector2(z.body.vel.x, z.body.vel.z).length() > 5 else 0.0)
			game.kampf.schuss(m, (q - m).normalized(), g, self, streu, .42 if not boss else .6)
	if g.is_empty() or has_meta("turm"): return Vector3.ZERO
	var s := Vector3(cos(yaw), 0, -sin(yaw)) * _seite * 2.4
	return s if not game.world.box_hits(p + s.normalized() * .6 + Vector3(0, .05, 0), HW, H) else Vector3.ZERO
