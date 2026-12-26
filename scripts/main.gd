class_name Main
extends Node3D
## Startet die Welt, hält den Spielzustand, Menü und Speichern zusammen.
const SAVE := "user://loothattan.sav"
var world := World.new()
var sky := SkyCycle.new()
var player := Player.new()
var fx := Fx.new()
var kampf := Kampf.new()
var gangs := Gangs.new()
var reich := Reich.new()
var plan := Plan.new()
var story := Story.new()
var versteck := Versteck.new()
var crew := Crew.new()
var coups := Coups.new()
var schmuggel := Schmuggel.new()
var krieg := Krieg.new()
var stadt := Stadt.new()
var leben := Leben.new()
var people := People.new()
var traffic := Traffic.new()
var police := Police.new()
var jobs := Jobs.new()
var lock := Lock.new()
var minimap := MiniMap.new()
var touch := Touch.new()
var marks := Marks.new()
var wegpunkt := Vector3.INF
## Am Handy landet die Anzeige in einem eigenen Bild, das nur jedes dritte Mal neu gezeichnet wird.
## Das spart dort fast die Hälfte aller Zeichenaufrufe
var view := SubViewport.new()
var view_rect := TextureRect.new()
var ui_tick := true
var quality := Quality.new()
var blobs := Blobs.new()
var safe := Rect2(0, 0, 1280, 720)    # Oberfläche ohne Kamera-Aussparung und Rundungen
var _info: Dictionary = {}
const CONF := "user://einstellungen.cfg"
var money := 0
var feed: Array = []          # [Name, Text, Likes, Uhrzeit]
var beam := MeshInstance3D.new()
var beam2 := MeshInstance3D.new()
var intro := 0            # 0 = aus, sonst Tafel 1..3
var hud := Hud.new()
var phone := Phone.new()
var ui := CanvasLayer.new()
var menu: Control
var menu_box: VBoxContainer
var loading: Label
var fade := ColorRect.new()
var zeit := 0.0                 # Spielzeit in Sekunden
var active := false          # Spiel läuft (nicht im Titelbild)
var paused := false
var ready_to_play := false
var saved: Dictionary = {}
var _save_t := 0.0
var _lade_t := 0.0
var _angle := 2.6
var _target := 1
var sens := 1.0
var _hum := 0.0
var _locked := false

## Die Welt läuft weiter, auch wenn du nur ins Handy schaust? Nein: Das Handy hält alles an
func laeuft() -> bool: return active and not paused and intro == 0 and not phone.visible
func playing() -> bool: return active and not paused and not phone.visible and intro == 0 and not lock.visible

func _ready() -> void:
	for n: Variant in [touch, quality, blobs]: n.game = self
	_inputs()
	saved = _read()
	for n: Variant in [player, fx, kampf, gangs, reich, plan, story, versteck, crew, coups, schmuggel, krieg, stadt, leben, people, traffic, police, jobs, hud, phone, lock, minimap, marks]: n.game = self
	player.world = world
	for n: Node in [world, sky, fx, kampf, gangs, reich, plan, versteck, crew, coups, schmuggel, krieg, stadt, leben, people, traffic, police, jobs, story, player, quality, blobs]: add_child(n)
	_make_beam(); add_child(ui)
	fade.color = Color(.05, .08, .12, 0); fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.transparent_bg = true; view.disable_3d = true; view.size_2d_override_stretch = true; view.render_target_update_mode = SubViewport.UPDATE_DISABLED; view.gui_disable_input = true; ui.add_child(view)
	view_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); view_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; view_rect.texture = view.get_texture(); view_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; view_rect.visible = false
	var pm := CanvasItemMaterial.new(); pm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; view_rect.material = pm
	for n: Node in [marks, view_rect, minimap, hud, touch, lock, phone]: ui.add_child(n)
	quality.label = UI.label("", 13, UI.PAPER); quality.label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); quality.label.grow_horizontal = Control.GROW_DIRECTION_BOTH; quality.label.grow_vertical = Control.GROW_DIRECTION_BEGIN; quality.label.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(quality.label)
	_conf_read(); _ask_browser()
	touch.on = _info.get("coarse", false) or "touch" in OS.get_cmdline_user_args(); UI.touch = touch.on
	get_window().size_changed.connect(func() -> void: _relay = 3)
	get_tree().process_frame.connect(_relay_tick)
	ui.add_child(fade); relayout()
	world.setup()
	quality.show = _info.get("werte", false); quality.start()
	_apply_save()
	world.budget_us = 24000
	player.hand.visible = false
	world.update_center(player.pos()); _target = world.pending()
	get_viewport().get_window().focus_exited.connect(func() -> void: if active and not paused: pause())

# ---------- Handy und Bildschirm ----------
func _ask_browser() -> void:
	if not OS.has_feature("web"): return
	var j: Variant = JavaScriptBridge.eval("window.lh ? JSON.stringify(window.lh.info()) : ''", true)
	if j is String and j != "":
		var d: Variant = JSON.parse_string(j)
		if d is Dictionary: _info = d

## Nach einer Größenänderung zwei Bilder warten: Beim Drehen kommen mehrere kurz nacheinander
var _relay := 0
var _laid := []
func _relay_tick() -> void:
	if _relay <= 0: return
	_relay -= 1
	if _relay == 0: _ask_browser(); if _laid != [get_window().size, touch.on, _info]: relayout()

## Oberfläche auf Fenster und Eingabeart einstellen. Am Handy zählt eine Einheit etwa einen CSS-Punkt
func relayout() -> void:
	_ask_browser()
	var win := get_window(); var px := Vector2(win.size); var dpr: float = _info.get("dpr", 1.0); var css := px / dpr
	if px.x < 8 or px.y < 8: return
	_laid = [win.size, touch.on, _info.duplicate()]
	if touch.on:
		var h := clampf(css.y * 1.08, 400, 660); var sz := Vector2(h * maxf(px.x / px.y, 1.2), h); if sz.x < 740: sz *= 740 / sz.x
		win.content_scale_size = Vector2i(sz)
	else: win.content_scale_size = Vector2i(1280, 720)
	var full := px / minf(px.x / win.content_scale_size.x, px.y / win.content_scale_size.y); var k := full.x / css.x
	safe = Rect2(Vector2(_info.get("l", 0.0), _info.get("t", 0.0)) * k, Vector2.ZERO); safe.end = full - Vector2(_info.get("r", 0.0), _info.get("b", 0.0) * .5) * k
	if not touch.on: safe = Rect2(Vector2.ZERO, full)
	hud.S = clampf((safe.size.x - 230) / 9 - 4, 40, 50) if touch.on else 54.0
	var home: Node = view if touch.on else ui
	for n: Node in [minimap, hud, touch]:
		if n.get_parent() != home: n.get_parent().remove_child(n); home.add_child(n); if home == ui: ui.move_child(n, view_rect.get_index() + 1)
	if touch.on: view.size = win.size; view.size_2d_override = win.content_scale_size
	view_rect.visible = touch.on
	touch.clear(); phone.build()
	if phone.visible: phone.refresh()
	for m: Control in [menu, pmenu]: if m: ui.remove_child(m); m.queue_free()
	var was := menu_box != null and menu_box.visible
	_menu(); menu.visible = not active; menu_box.visible = was; loading.visible = not was; pmenu.visible = paused; ui.move_child(fade, -1)
	quality.resize()
	# Hochkant ist zu schmal zum Bauen: Das Spiel wartet, bis das Handy quer liegt
	get_tree().paused = touch.on and px.x < px.y

## Umschalten, sobald jemand tippt oder zur Tastatur greift
func use_touch(v: bool) -> void:
	if touch.on == v: return
	touch.on = v; UI.touch = v; UI._tx.clear(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _locked = false
	relayout(); quality.start()

func grab() -> void: if not touch.on: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _conf_read() -> void:
	var c := ConfigFile.new()
	if "--test" in OS.get_cmdline_user_args() or c.load(CONF) != OK: return
	sens = c.get_value("spiel", "sens", 1.0); Sfx.on = c.get_value("spiel", "ton", true); quality.mode = c.get_value("spiel", "grafik", "auto"); if not quality.MODES.has(quality.mode): quality.mode = "auto"
func _conf_write() -> void:
	var c := ConfigFile.new(); c.set_value("spiel", "sens", sens); c.set_value("spiel", "ton", Sfx.on); c.set_value("spiel", "grafik", quality.mode); c.save(CONF)

func _inputs() -> void:
	var keys := {"fwd": [KEY_W], "back": [KEY_S], "left": [KEY_A], "right": [KEY_D], "jump": [KEY_SPACE], "run": [KEY_SHIFT], "crouch": [KEY_C, KEY_CTRL],
		"look_left": [KEY_LEFT], "look_right": [KEY_RIGHT], "look_up": [KEY_UP], "look_down": [KEY_DOWN], "dig": [KEY_Q], "use": [KEY_F], "leave": [KEY_X]}
	for a: String in keys:
		if InputMap.has_action(a): return
		InputMap.add_action(a)
		for k: int in keys[a]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for p: Array in [["dig", MOUSE_BUTTON_LEFT], ["use", MOUSE_BUTTON_RIGHT]]:
		var e := InputEventMouseButton.new(); e.button_index = p[1]; InputMap.action_add_event(p[0], e)

## Im Titelbild je Bild ein Netz bauen, damit im Spiel nichts mehr stockt
var _warm := 0
func _vorwaermen() -> void:
	var k := Vehicle.KINDS.keys(); var i := _warm; _warm += 1
	if i < k.size() * 2: Toon.mesh(Vehicle.teile(k[i / 2]), i % 2 == 0)
	elif i < k.size() * 2 + 48: var p := Person.make(self, Vector3.ZERO, ""); Toon.mesh(Figur.teile(p.look), i % 2 == 0); p.free()

func _process(dt: float) -> void:
	zeit += dt
	ui_tick = not touch.on or Engine.get_process_frames() % (2 if touch.looking == 0 or touch.vec != Vector2.ZERO else 3) == 0
	if touch.on and ui_tick: view_rect.visible = not phone.visible; view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not active:
		# Kameraflug um die Türme
		_angle += dt * .05; var c := Vector3(-40, 62, -70); player.cam.global_position = c + Vector3(cos(_angle) * 150, 26 + sin(_angle * .7) * 12, sin(_angle) * 150); player.cam.look_at(c); sky.dome.position = player.cam.global_position
		RenderingServer.global_shader_parameter_set("g_far", 520.0)
		_vorwaermen()
		if not ready_to_play:
			var pc := clampf(1.0 - float(world.pending()) / maxi(1, _target), 0, 1); loading.text = "Die Stadt wird aufgeschlossen: %d %%" % int(pc * 100); _lade_t += dt
			if world.pending() < _target * .3 or _lade_t > 12: ready_to_play = true; loading.visible = false; menu_box.visible = true; world.budget_us = 9000
		else: world.budget_us = 5000
		return
	if intro > 0: _intro_cam(dt); return
	# Nur eilen, wenn in der Nähe etwas fehlt; der Rand der Sicht darf gemütlich nachkommen
	var eil := world.eile()
	world.budget_us = int(lerpf(1800, 8000, eil) if touch.on else lerpf(2200, 8000, eil))
	_place_beam(); world.update_center(player.pos() + (player.riding.body.vel * .8 if player.riding else Vector3.ZERO)); RenderingServer.global_shader_parameter_set("g_far", 480.0 * (1.0 - sky.nebel * .78))
	if laeuft(): sky.advance(dt)
	sky.dome.position = player.pos(); sky.meer.position = Vector3(player.pos().x, 22.5, player.pos().z)
	if wegpunkt != Vector3.INF and Vector2(wegpunkt.x - player.pos().x, wegpunkt.z - player.pos().z).length() < 9: wegpunkt = Vector3.INF; Sfx.play("plopp")
	_save_t += dt
	if _save_t > 25: _save_t = 0; save()
	# Im Browser gibt Esc nur den Mauszeiger frei: dann Pause zeigen
	if playing():
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _locked = true
		elif _locked: pause()
	else: _locked = false

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed: use_touch(true)
	elif touch.on and e is InputEventKey and e.pressed and e.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_E]: use_touch(false)
	if not active: return
	if touch.on and intro == 0 and (e is InputEventScreenTouch or e is InputEventScreenDrag):
		if playing(): touch.handle(e); get_viewport().set_input_as_handled()
		return
	if intro > 0:
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E]): next_card()
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and playing(): player.turn(e.screen_relative * sens)
	elif e is InputEventMouseButton and e.pressed and playing() and not touch.on:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: player.select(player.sel - 1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: player.select(player.sel + 1)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode
		if k == KEY_E or k == KEY_TAB:
			if phone.visible: close_phone()
			elif playing(): open_phone(phone.tab)
			get_viewport().set_input_as_handled()
		elif k == KEY_ESCAPE or k == KEY_P:
			if phone.visible: close_phone()
			elif paused: resume()
			else: pause()
		elif playing():
			if k >= KEY_1 and k <= KEY_9: player.select(k - KEY_1)
			elif k == KEY_M: open_phone("karte")
			elif k == KEY_B: open_phone("bauen")
			elif k == KEY_V: player.third = not player.third; Bus.toast.emit("Verfolgerkamera" if player.third else "Ich-Perspektive", "kamera")
			elif k == KEY_R:
				if plan.aktiv(): plan.drehe()
				elif player.riding and not player.riding.fliegt() and player.waffe().is_empty(): hud.station(Sfx.next_station())
				else: player.nachladen()
			elif k == KEY_X and plan.aktiv(): plan.abbrechen()

func open_phone(t: String) -> void:
	phone.open(t); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Sfx.play("klick")

func close_phone() -> void:
	phone.close(); grab()

func near_bench() -> bool:
	var p := Vector3i(player.pos().floor())
	for x in range(-4, 5):
		for y in range(-2, 4):
			for z in range(-4, 5):
				if world.gb(p.x + x, p.y + y, p.z + z) == 60: return true
	return false

const BEUTE: Array[Array] = [["munition", 24], ["schrot", 10], ["schwarzpulver", 3], ["schrott", 6], ["elektronik", 2], ["tuch", 4], ["doener", 2], ["verband", 1], ["dietrich", 2], ["granate", 2], ["dynamit", 2], ["schmuck", 1], ["spraydose", 2], ["weste", 1]]
func loot(p: Vector3i) -> void:
	var c := Vector3(p) + Vector3(.5, .8, .5); Bus.quest_event.emit("kiste", 1); fx.geld(c, randi_range(40, 220), 3); var a := BEUTE.duplicate(); a.shuffle()
	for i in 3: fx.drop(c, DB.id(a[i][0]), maxi(1, int(a[i][1] * randf_range(.6, 1.2))))

func schwarz(sek: float) -> void: fade.color.a = 1; create_tween().tween_property(fade, "color:a", 0.0, sek)
var _stirbt := false
func respawn() -> void:
	if _stirbt: return
	if crew.rettet(): player.hp = 70; player._hurt_t = 2; schwarz(.5); return
	_stirbt = true
	if player.riding: player.dismount()
	Sfx.play("autsch"); Engine.time_scale = .35; await get_tree().create_timer(1.1, true, false, true).timeout; Engine.time_scale = 1
	var k := int(minf(money * .08, 5000)); money -= k; police._reset(); jobs.cancel(); coups.verloren(); player.hp = 100; schwarz(1.6); player.versetzen(Karte.KLINIK, PI); player._hurt_t = 1; hud.kapitel("Erwischt!", "Behandlung in der Klinik: %s $" % Hud.tsd(k)); _stirbt = false
	for m: Person in people.all(): if m.job == "gang": m.wut = 0

## Gleiche Säule, anderes Stockwerk
func fahrstuhl(p: Vector3i, n: Vector3i) -> void:
	var a: Array[int] = []
	for y in range(1, 96): if world.gb(p.x, y, p.z) == 83: a.append(y)
	if a.size() < 2: Bus.toast.emit("Der Aufzug braucht oben oder unten ein Gegenstück", "aufzug"); return
	var z: int = a[-1] if p.y != a[-1] else a[0]
	if Input.is_action_pressed("crouch") and a.find(p.y) >= 0: z = a[(a.find(p.y) + 1) % a.size()]
	if n.y != 0: n = Vector3i(0, 0, -1)
	for d: Vector3i in [n, Vector3i(0, 0, -1), Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)]:
		var q := Vector3(p.x + d.x + .5, z + .02, p.z + d.z + .5)
		if not world.box_hits(q, Player.HW, Player.HEIGHT) and world.solid(floori(q.x), z - 1, floori(q.z)): schwarz(.7); Sfx.play("fertig"); player.versetzen(q, atan2(-float(d.x), -float(d.z))); return
	Bus.toast.emit("Der Ausgang oben ist versperrt", "aufzug")

## Was gerade läuft, für die blaue Zeile oben
func zeile() -> String:
	for t: String in [versteck.zeile(), coups.zeile(), schmuggel.zeile(), krieg.zeile()]: if t != "": return t
	return "%s: %s" % [Jobs.LIST[jobs.cur].title, jobs.line] if jobs.cur != "" else ""
## Alle Wegweiser: [Ort, Farbe]
func marken() -> Array:
	var o: Array = [[story.mark, UI.YELLOW], [jobs.mark, Color("4fb8ff")], [wegpunkt, Color("d06bff")]] + coups.marken() + schmuggel.marken() + krieg.marken() + leben.marken()
	if reich.unter_angriff.y > 0: o.append([Vector3(reich.unter_angriff) + Vector3(.5, 3, .5), Color("ff3020")])
	if versteck.raub.size(): o.append([versteck.mitte() + Vector3(0, 1.5, 0) if player.pos().y < 23 else Vector3(28.5, 27.5, 22), Color("ff3020")])
	return o.filter(func(e: Array) -> bool: return e[0] != Vector3.INF)
func krieg_freund(v: String) -> bool: return krieg.verbuendet(v)
func schmuggel_aktiv() -> bool: return schmuggel.aktiv()
func krieg_risiko(v: String) -> float: return krieg.risiko(v)
func krieg_neid() -> void: for v: String in krieg.bezug: krieg.aendern(v, -4)

func zahle(n: int, _was: String) -> bool:
	if money < n: Bus.toast.emit("Dafür fehlen dir %s $" % Hud.tsd(n - money), "bargeld"); Sfx.play("knack"); return false
	money -= n; Sfx.play("kasse"); return true

func leibwaechter(_frei := false) -> void:
	for i in 12:
		var a := randf() * TAU; var q := player.pos() + Vector3(cos(a) * 3, .05, sin(a) * 3)
		if world.box_hits(q, Person.HW, Person.H): continue
		var m := Person.make(self, q, People.NAMES.pick_random(), {"shirt": "f2b01e", "pants": "1f2329", "extra": "brille", "schuh": "15171c"}); m.job = "freund"; m.home = Vector3.ZERO; m.gun = "mp"; m.hp = 160; m.maxhp = 160; m.figur_nr = randi() % 3; people.add_child(m); m.sagt("Wohin, Boss?"); return

# ---------- Führung ----------
var skip_intro := false
var save_test := false
var _intro_t := 0.0
func next_card() -> void:
	if _intro_t < .4: return
	_intro_t = 0; intro += 1; Sfx.play("klick")
	if intro > 3: intro = 0; player.hand.visible = true; hud.kapitel("Kapitel 1", Story.KAPITEL[0]); story.beginne()

func _intro_cam(dt: float) -> void:
	_intro_t += dt; var a: Array = {1: [Vector3(70, 78, 60), Vector3(-40, 48, -90), 2.0], 2: [Vector3(-60, 40, 190), Vector3(-30, 34, 110), 1.6], 3: [Vector3(-50, 92, -30), Vector3(-26, 84, -110), 1.4]}[intro]
	var o: Vector3 = Vector3(sin(_intro_t * .25) * 2.5, _intro_t * .12, cos(_intro_t * .25) * 2.5) * a[2]
	player.position = Vector3.ZERO; player.cam.global_position = a[0] + o; player.cam.look_at(a[1]); sky.dome.position = player.cam.global_position
	RenderingServer.global_shader_parameter_set("g_far", 520.0)

func _make_beam() -> void:
	var c := CylinderMesh.new(); c.top_radius = .55; c.bottom_radius = .55; c.height = 60; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 16; c.rings = 1
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/beam.gdshader"); 
	for b: MeshInstance3D in [beam, beam2]: b.mesh = c; b.material_override = m if b == beam else m.duplicate(); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.visible = false; add_child(b)
	(beam2.material_override as ShaderMaterial).set_shader_parameter("col", Vector3(.2, .6, 1.0))

func _place_beam() -> void:
	beam.visible = story.mark != Vector3.INF
	if beam.visible: beam.position = story.mark + Vector3(0, 29.5, 0)
	beam2.visible = jobs.mark != Vector3.INF
	if beam2.visible: beam2.position = jobs.mark + Vector3(0, 29.5, 0)

func earn(n: int, why: String) -> void:
	money += n; Sfx.play("kasse"); hud.plus("+%s $  %s" % [Hud.tsd(n), why], Color("8fe0a4"))

func post(who: String, text: String) -> void:
	feed.append([who, text, randi_range(12, 900), "Tag %d, %s" % [sky.day, sky.clock()]])
	if feed.size() > 25: feed.pop_front()

## Gegenstand direkt ins Inventar, was nicht passt fällt vor die Füße
func give(id: int, n: int) -> void:
	hud.gained(id, n)
	var rest := player.inv.add(id, n)
	if rest > 0: fx.drop(player.pos() + Vector3(0, 1.2, 0), id, rest)

# ---------- Menü ----------
func _menu() -> void:
	menu = Control.new(); menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.add_child(menu)
	var g := Gradient.new(); g.set_color(0, Color(.06, .1, .15, .82)); g.set_color(1, Color(.06, .1, .15, 0))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_to = Vector2(1, 0)
	var bg := TextureRect.new(); bg.texture = gt; bg.set_anchors_preset(Control.PRESET_LEFT_WIDE); bg.anchor_right = .62; bg.stretch_mode = TextureRect.STRETCH_SCALE; bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; menu.add_child(bg)
	var tc := touch.on; var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_CENTER_LEFT); v.offset_left = 72 if not tc else 34 + safe.position.x; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.add_theme_constant_override("separation", 8 if not tc else 2); menu.add_child(v)
	var t := UI.label("LOOTHATTAN", 118 if not tc else 72, UI.PAPER, UI.bold); t.add_theme_constant_override("line_spacing", -20); v.add_child(t)
	var s := UI.label("Geld, Macht, Ruhm. Und eine ganze Stadt\naus Blöcken, die dir noch nicht gehört.", 21 if not tc else 16); v.add_child(s)
	loading = UI.label("", 20, UI.YELLOW, UI.semi); v.add_child(loading)
	menu_box = VBoxContainer.new(); menu_box.add_theme_constant_override("separation", 10); menu_box.visible = false; v.add_child(menu_box)
	var sp := Control.new(); sp.custom_minimum_size.y = 14 if not tc else 2; menu_box.add_child(sp)
	var b := UI.button("Weiterspielen" if not saved.is_empty() else "Neues Spiel", UI.ORANGE, 30 if not tc else 26); b.name = "Start"; b.pressed.connect(begin); menu_box.add_child(b)
	if not saved.is_empty():
		var n := UI.button("Von vorn anfangen", Color("3a4753"), 22 if not tc else 17); n.pressed.connect(func() -> void:
			if n.text == "Von vorn anfangen": n.text = "Wirklich? Der alte Stand geht verloren"; return
			DirAccess.remove_absolute(SAVE); saved = {}; get_tree().reload_current_scene())
		menu_box.add_child(n)
	var h := GridContainer.new(); h.columns = 2; h.add_theme_constant_override("h_separation", 18); h.add_theme_constant_override("v_separation", 2); menu_box.add_child(h)
	for e: Array in [["Linker Daumen", "Laufen und lenken"], ["Rechter Daumen", "Umsehen und zielen"], ["Oranger Knopf", "Schießen, zuschlagen, abreißen"], ["Grüner Knopf", "Einsteigen, sprechen, bauen"]] if tc else [["WASD, Leertaste, Umschalt", "Laufen, springen, rennen"], ["Linke Maustaste", "Schießen, zuschlagen, abreißen"], ["Rechte Maustaste", "Zielen, Blöcke setzen"], ["F", "Einsteigen, sprechen, benutzen"], ["R", "Nachladen, im Auto Radio"], ["E, B, M", "Handy, Bauen, Karte"], ["1 bis 9, V", "Schnellleiste, Kamera"]]:
		h.add_child(UI.label(e[0], 17 if not tc else 15, UI.YELLOW, UI.semi)); h.add_child(UI.label(e[1], 16 if not tc else 14))
	if _info.get("tipp", false): menu_box.add_child(UI.label("iPhone: Teilen, dann „Zum Home-Bildschirm“. Von dort läuft es ohne Leisten.", 13, Color("cfd9e2")))
	_pause_menu()

var pmenu: Control
func _pause_menu() -> void:
	pmenu = Control.new(); pmenu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pmenu.visible = false; ui.add_child(pmenu)
	var d := ColorRect.new(); d.color = Color(.05, .08, .12, .62); d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pmenu.add_child(d)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.custom_minimum_size.x = 360; v.add_theme_constant_override("separation", 10); pmenu.add_child(v)
	var tc := touch.on
	var t := UI.label("Pause", 54 if not tc else 40, UI.PAPER, UI.bold); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	var b := UI.button("Weiter", UI.ORANGE, 28 if not tc else 24); b.pressed.connect(resume); v.add_child(b)
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); v.add_child(g)
	_opt(g, func() -> String: return "Grafik: " + quality.MODES[quality.mode], func() -> void: quality.next_mode())
	_opt(g, func() -> String: return "Ton: an" if Sfx.on else "Ton: aus", func() -> void: Sfx.on = not Sfx.on; Sfx._tune())
	_opt(g, func() -> String: return ("Umsehen: " if tc else "Maus: ") + ("schnell" if sens > 1.2 else "langsam" if sens < .8 else "normal"), func() -> void: sens = .6 if sens > 1.2 else 1.0 if sens < .8 else 1.5)
	_opt(g, func() -> String: return "Kamera: hinter dir" if player.third else "Kamera: eigene Augen", func() -> void: player.third = not player.third)
	if tc: _opt(g, func() -> String: return "Vollbild", func() -> void: if OS.has_feature("web"): JavaScriptBridge.eval("window.lh && window.lh.full(true)"))
	else: _opt(g, func() -> String: return "Sichtweite: %d m" % (world.radius * 16), func() -> void: quality.mode = "hoch"; world.radius = 4 if world.radius >= 8 else world.radius + 1; world.center = Vector2i(99999, 0))
	_opt(g, func() -> String: return "Messwerte: an" if quality.show else "Messwerte: aus", func() -> void: quality.show = not quality.show)

func _opt(g: Container, txt: Callable, f: Callable) -> void:
	var b := UI.button(txt.call(), Color("3a4753"), 20 if not touch.on else 17); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.x = 210
	b.pressed.connect(func() -> void:
		f.call(); _conf_write()
		for c: Node in g.get_children(): (c as Button).text = c.get_meta("txt").call())
	b.set_meta("txt", txt); g.add_child(b)

func begin() -> void:
	leben.sofort(_info.get("wetter", ""))
	menu.visible = false; active = true; player.active = true; player.hand.visible = true; world.budget_us = 6000; player.dress(player.outfit); grab(); quality.start()
	if saved.is_empty():
		player.body.pos = Karte.HEIM; player.yaw = 0; player.pitch = -.12; for e: Array in [["schlaeger", 1], ["vorschlag", 1], ["dietrich", 3], ["doener", 2]]: player.inv.add(DB.id(e[0]), e[1])
		if skip_intro: story.beginne()
		else: intro = 1; _intro_t = 0; player.hand.visible = false
	else:
		world.center = Vector2i(99999, 0); story.beginne(false)
		# Umgebautes auch aus der Ferne zeigen
		for k: Vector2i in world.edits: if world.edits[k].size() > 20 or world.leer.has(k): var p := Plot.new(); p.key = k; world._fill_plot(p); world._fern_auf.append(p)

func pause() -> void:
	hud.visible = false; _locked = false; paused = true; pmenu.visible = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; save()
	for n: Node in [player, people, traffic, police, jobs, kampf, gangs, reich, plan, story, fx, versteck, crew, coups, schmuggel, krieg, stadt, leben]: n.process_mode = Node.PROCESS_MODE_DISABLED

func resume() -> void:
	hud.visible = true; paused = false; pmenu.visible = false; grab()
	for n: Node in [player, people, traffic, police, jobs, kampf, gangs, reich, plan, story, fx, versteck, crew, coups, schmuggel, krieg, stadt, leben]: n.process_mode = Node.PROCESS_MODE_INHERIT

# ---------- Speichern ----------
func save() -> void:
	if not active or _stirbt: return
	var d := {"v": 1, "money": money, "feed": feed, "outfit": player.outfit, "owned": player.owned, "spray": jobs.free_spray, "jobs": jobs.fertig, "third": player.third, "edits": world.edits, "placed": world.placed.keys(), "pos": player.pos(), "yaw": player.yaw, "hp": player.hp, "pz": player.panzer, "inv": player.inv.slots, "mag": player.mag,
		"t": sky.t, "day": sky.day, "q": story.idx, "qt": story.jetzt().get("t", "ENDE"), "vs": versteck.save(), "cr": crew.save(), "co": coups.save(), "sm": schmuggel.save(), "kr": krieg.save(), "st": stadt.save(), "le": leben.save(), "qe": story.erledigt, "qn": story.n, "cars": traffic.save(), "reich": reich.save(), "frei": gangs.frei, "tote": gangs.tote, "tuerme": plan.tuerme, "bau": plan.bau, "fertig": plan._fertig, "hoch": player._hoch}
	var f := FileAccess.open_compressed(SAVE, FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	if f: f.store_var(d); f.close()

func _read() -> Dictionary:
	if "--test" in OS.get_cmdline_user_args() and not save_test or not FileAccess.file_exists(SAVE): return {}
	var f := FileAccess.open_compressed(SAVE, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE)
	if not f: return {}
	var d: Variant = f.get_var()
	return d if d is Dictionary and d.get("v") == 1 else {}

func _apply_save() -> void:
	if saved.is_empty(): return
	var s := saved; world.edits = s.edits
	for p: Vector3i in s.placed: world.placed[p] = true
	for k: Vector2i in s.edits: world._um[k] = true
	player.body.pos = s.pos + Vector3(0, .1, 0); player.yaw = s.yaw; player.hp = s.hp; player.panzer = s.pz; player.inv.slots = s.inv; player.mag = s.mag; player._fall_from = s.pos.y; player._hoch = s.hoch
	sky.t = s.t; sky.day = s.day; sky.is_night = sky.t > SkyCycle.NIGHT_START and sky.t < SkyCycle.NIGHT_END; sky.apply()
	story.laden(s); if s.has("vs"): versteck.laden(s.vs); crew.laden(s.cr); coups.laden(s.co)
	if s.has("sm"): schmuggel.laden(s.sm)
	if s.has("kr"): krieg.laden(s.kr)
	if s.has("st"): stadt.laden(s.st)
	if s.has("le"): leben.laden(s.le)
	if not s.cars.has("heiss"): traffic.recs.erase("heiss")
	traffic.recs.merge(s.cars, true); reich.laden(s.reich); gangs.frei = s.frei; gangs.tote = s.tote; plan.tuerme = s.tuerme; plan.bau = s.bau; plan._fertig = s.fertig; money = s.money; feed = s.feed; player.outfit = s.outfit; player.owned = s.owned; player.third = s.third; jobs.free_spray = s.spray; jobs.fertig = s.jobs
