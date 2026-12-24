class_name Main
extends Node3D
## Startet die Welt, hält den Spielzustand, Menü und Speichern zusammen.
const SAVE := "user://rohbau.sav"
const HOME := Vector3(17, 41.02, 11.5)
var world := World.new()
var sky := SkyCycle.new()
var player := Player.new()
var power := Power.new()
var concrete := Concrete.new()
var machines := Machines.new()
var fx := Fx.new()
var quests := Quests.new()
var ghost := ModuleTool.new()
var sites := Sites.new()
var people := People.new()
var traffic := Traffic.new()
var police := Police.new()
var jobs := Jobs.new()
var lock := Lock.new()
var minimap := MiniMap.new()
var touch := Touch.new()
var marks := Marks.new()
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
var power_cut := false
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
var active := false          # Spiel läuft (nicht im Titelbild)
var paused := false
var ready_to_play := false
var saved: Dictionary = {}
var _save_t := 0.0
var _angle := 2.6
var _target := 1
var sens := 1.0
var _hum := 0.0
var _locked := false

func playing() -> bool: return active and not paused and not phone.visible and intro == 0 and not lock.visible

func _ready() -> void:
	for n: Variant in [touch, quality, blobs]: n.game = self
	_inputs()
	saved = _read()
	for n: Node in [world, sky, player, power, concrete, machines, fx, quests, ghost, sites, people, traffic, police, jobs, quality, blobs]: add_child(n)
	_make_beam()
	add_child(ui)
	player.world = world; player.game = self; player.ghost = ghost; ghost.world = world; ghost.game = self
	power.world = world; power.sky = sky; concrete.world = world; machines.game = self; fx.game = self; quests.game = self; hud.game = self; phone.game = self; sites.game = self; people.game = self; traffic.game = self; police.game = self; jobs.game = self; lock.game = self; minimap.game = self
	fade.color = Color(.05, .08, .12, 0); fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.game = self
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
	world.setup(int(saved.get("seed", randi() % 1000000 if not OS.has_feature("editor") and not "--test" in OS.get_cmdline_user_args() else 4711)))
	quality.show = _info.get("werte", false); quality.start()
	_apply_save()
	world.budget_us = 24000
	player.hand.visible = false
	world.update_center(HOME); _target = world.pending()
	get_viewport().get_window().focus_exited.connect(func() -> void: if active and not paused: pause())

# ---------- Handy und Bildschirm ----------
func _ask_browser() -> void:
	if not OS.has_feature("web"): return
	var j: Variant = JavaScriptBridge.eval("window.rohbau ? JSON.stringify(window.rohbau.info()) : ''", true)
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

func _process(dt: float) -> void:
	ui_tick = not touch.on or Engine.get_process_frames() % (2 if touch.looking == 0 or touch.vec != Vector2.ZERO else 3) == 0
	if touch.on and ui_tick: view_rect.visible = not phone.visible; view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not active:
		# Kameraflug um das Startgrundstück
		_angle += dt * .06
		if not ready_to_play:
			var pc := clampf(1.0 - float(world.pending()) / _target, 0, 1)
			loading.text = "Baustelle wird eingerichtet: %d %%" % int(pc * 100)
			if world.pending() < _target * .32: ready_to_play = true; loading.visible = false; menu_box.visible = true; world.budget_us = 12000
		var c := Vector3(22, 46, 16)
		player.cam.global_position = c + Vector3(cos(_angle) * 27, 11, sin(_angle) * 27)
		player.cam.look_at(c)
		sky.dome.position = c
		return
	if intro > 0: _intro_cam(dt); return
	if touch.on: world.budget_us = 9000 if world.pending() > 120 else 5000 if player.riding else 3500
	else: world.budget_us = 12000 if world.pending() > 60 else 10000 if player.riding else 6000
	_place_beam()
	world.update_center(player.pos())
	RenderingServer.global_shader_parameter_set("g_far", world.radius * 16.0 + 4)
	if not paused and not phone.visible or active: sky.advance(dt if not paused else 0.0)
	sky.dome.position = player.pos()
	power.watch = [player.pos()] + machines.all().map(func(m: Machine) -> Vector3: return m.body.pos)
	_save_t += dt
	if _save_t > 25: _save_t = 0; save()
	_ambient(dt)
	# Im Browser gibt Esc nur den Mauszeiger frei: dann Pause zeigen
	if playing():
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _locked = true
		elif _locked: pause()
	else: _locked = false

func _ambient(dt: float) -> void:
	# Brummen naher Generatoren und Maschinen
	_hum -= dt
	if _hum > 0: return
	_hum = .9
	for p: Vector3i in power.fuel:
		if power.fuel[p] > 0 and Vector3(p).distance_to(player.pos()) < 14: Sfx.at("brumm", Vector3(p), .45); break
	for m: Machine in machines.all():
		if not m.asleep and m.body.pos.distance_to(player.pos()) < 22: Sfx.at("drohne" if m.kind == "drohne" else "brumm", m.body.pos, .5)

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
			elif playing(): open_phone(1)
			get_viewport().set_input_as_handled()
		elif k == KEY_ESCAPE or k == KEY_P:
			if phone.visible: close_phone()
			elif paused: resume()
			else: pause()
		elif playing():
			if k >= KEY_1 and k <= KEY_9: player.select(k - KEY_1)
			elif k == KEY_L: player.lamp = not player.lamp; Sfx.play("klick")
			elif k == KEY_V: player.third = not player.third; Bus.toast.emit("Verfolgerkamera" if player.third else "Ich-Perspektive", "kamera")
			elif k == KEY_R:
				if player.riding is Vehicle: hud.station(Sfx.next_station())
				else: ghost.rotate_module()
			elif k == KEY_X and ghost.active(): ghost.clear()

func open_phone(t: int) -> void:
	phone.open(t); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Sfx.play("klick")

func close_phone() -> void:
	phone.close(); grab()

func near_bench() -> bool:
	var p := Vector3i(player.pos().floor())
	for x in range(-4, 5):
		for y in range(-2, 4):
			for z in range(-4, 5):
				if world.gb(p.x + x, p.y + y, p.z + z) == 55: return true
	return false

func learn(key: String) -> void:
	if player.inv.known.has(key): return
	player.inv.known[key] = true
	var names: Array = DB.recipes.filter(func(r: Dictionary) -> bool: return r.unlock == key).map(func(r: Dictionary) -> String: return DB.item_name(DB.id(r.out)))
	if names.size(): Bus.toast.emit("Neue Baupläne: " + ", ".join(names), key); Sfx.play("auftrag", .7)

func loot(p: Vector3i) -> void:
	var c := Vector3(p) + Vector3.ONE * .5
	Bus.quest_event.emit("kiste", 1)
	if p == Vector3i(20, 41, 18):
		for e: Array in [["schluessel_rot", 1], ["bretter", 6], ["schrauben", 8], ["altmetall", 4], ["sand", 2], ["generator", 1], ["strahler", 2], ["kabel", 12], ["benzin", 1], ["ravioli", 2]]: fx.drop(c, DB.id(e[0]), e[1])
		return
	var pool := [["bretter", 6], ["schrauben", 8], ["kupferdraht", 5], ["altmetall", 5], ["blech", 4], ["glas", 4], ["benzin", 1], ["benzin", 2], ["ravioli", 2], ["kaffee", 2], ["betonsack", 3], ["kabel", 8], ["motor", 1], ["platine", 1], ["schalung", 10], ["strahler", 1], ["hackmodul", 1], ["schluessel_blau", 1], ["schluessel_gruen", 1], ["schluessel_gelb", 1]]
	if p.y < 20: pool = [["platine", 3], ["hackmodul", 2], ["motor", 2], ["quarzsplitter", 6]]
	pool.shuffle()
	for i in 3: fx.drop(c, DB.id(pool[i][0]), pool[i][1])

func check_richtfest(p: Vector3i) -> void:
	if p.y >= 52: fx.confetti(Vector3(p)); Sfx.play("fanfare"); Bus.quest_event.emit("richtfest", 1); Bus.toast.emit("Richtfest! Der Bau steht", "richtkranz")
	else: Bus.toast.emit("Für ein Richtfest noch %d Meter höher" % (52 - p.y), "richtkranz")

func respawn() -> void:
	fade.color.a = 1
	if player.riding: player.dismount()
	if police.stars > 0: police.clear("Die Polizei hält dich für erledigt")
	player.body.pos = HOME; player.body.vel = Vector3.ZERO; player.hp = 10; player._hurt = 2; player._fall_from = 41
	Bus.health_changed.emit(10)
	Bus.toast.emit("Arbeitsunfall! Der Betriebsarzt hat dich heimgebracht", "ravioli")
	create_tween().tween_property(fade, "color:a", 0.0, 1.2)

# ---------- Führung ----------
var skip_intro := false
var _intro_t := 0.0
func next_card() -> void:
	if _intro_t < .4: return
	_intro_t = 0; intro += 1; Sfx.play("klick")
	if intro > 3:
		intro = 0; player.hand.visible = true; hud.chapter("Etappe 1 von 5", Quests.CHAPTERS[0]); quests.begin()

func _intro_cam(dt: float) -> void:
	_intro_t += dt; world.update_center(player.pos())
	var a: Array = {1: [Vector3(36, 52, 30), Vector3(18, 43, 16), 1.2], 2: [Vector3(29, 54, 12), Vector3(51.5, 62, -12.5), 1.0], 3: [Vector3(24, 45.5, 4), Vector3(19, 42.5, 14), .5]}[intro]
	var o: Vector3 = Vector3(sin(_intro_t * .25) * 2.5, _intro_t * .12, cos(_intro_t * .25) * 2.5) * a[2]
	player.position = Vector3.ZERO; player.cam.global_position = a[0] + o; player.cam.look_at(a[1]); sky.dome.position = player.cam.global_position
	RenderingServer.global_shader_parameter_set("g_far", world.radius * 16.0 + 4)

func _make_beam() -> void:
	var c := CylinderMesh.new(); c.top_radius = .55; c.bottom_radius = .55; c.height = 60; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 16; c.rings = 1
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/beam.gdshader"); 
	for b: MeshInstance3D in [beam, beam2]: b.mesh = c; b.material_override = m if b == beam else m.duplicate(); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.visible = false; add_child(b)
	(beam2.material_override as ShaderMaterial).set_shader_parameter("col", Vector3(.2, .6, 1.0))

func _place_beam() -> void:
	beam.visible = quests.mark != Vector3.INF
	if beam.visible: beam.position = quests.mark + Vector3(0, 29.5, 0)
	beam2.visible = jobs.mark != Vector3.INF
	if beam2.visible: beam2.position = jobs.mark + Vector3(0, 29.5, 0)

func earn(n: int, why: String) -> void:
	money += n; Sfx.play("kasse"); Bus.toast.emit("+%d €: %s" % [n, why], "beute")

func post(who: String, text: String) -> void:
	feed.append([who, text, randi_range(12, 900), "Tag %d, %s" % [sky.day, sky.clock()]])
	if feed.size() > 25: feed.pop_front()

## Erster Koffer angefasst: der stille Alarm läuft
func vault_touched() -> void:
	if police.alarm > 0 or police.alarm_done: return
	police.alarm = 45.0 if power_cut else 18.0; police.alarm_done = true

func refill_vault() -> void:
	police.alarm_done = false; police.filmed = false
	for k: String in ["ab_beute", "coup_frei", "tresor_da"]: quests.count[k] = 0
	var v := PlotGen.VAULT + Vector3i(32, 0, 32); var id := DB.id("geldkoffer")
	for i in range(1, 8, 2):
		for y in 2: world.set_block(v + Vector3i(i, 1 + y, 7), id, false); world.set_block(v + Vector3i(i, 1 + y, 1), id, false)

## Gegenstand direkt ins Inventar, was nicht passt fällt vor die Füße
func give(id: int, n: int) -> void:
	hud.gained(id, n)
	var rest := player.inv.add(id, n)
	if rest > 0: fx.drop(player.pos() + Vector3(0, 1.2, 0), id, rest)

func sleep() -> void:
	if not sky.is_night and sky.t < .62: Bus.toast.emit("Noch nicht müde. Ab dem Abend kannst du hier schlafen", "bett"); return
	fade.color.a = 1; sky.t = .975; sky.advance(.01); player.heal(10); player.body.pos = HOME + Vector3(-1, 0, 5)
	for m: Machine in machines.all(): if not m.hacked and m.body.pos.distance_to(HOME) < 20: m.queue_free()
	Bus.toast.emit("Guten Morgen! Die Maschinen schlafen jetzt", "kaffee")
	create_tween().tween_property(fade, "color:a", 0.0, 1.5)

func site_done(n: String) -> void:
	var at := Vector3(Sites.SIGNS[Sites.SIGN_OF[n]]) + Vector3(.5, 2, .5)
	fx.confetti(at); Sfx.play("fanfare"); earn(150, "Baustelle abgenommen")
	post(People.NAMES.pick_random(), {"haus": "Rita hat ein Dach! Und kein Regen mehr im Wohnzimmer.", "werk": "LICHT! In der ganzen Straße!", "schaft": "Der Turm wächst. Ich hab es von Anfang an gesagt.", "kanzel": "Oben im Turm soll ein Café rein. Wer ist dabei?", "antenne": "Der Turm sendet. Gänsehaut."}[n])
	Bus.toast.emit("%s ist fertig!" % Sites.NAMES[n], "richtkranz")
	if n == "werk": _lanterns()
	for p: Person in people.all(): if p.body.pos.distance_to(player.pos()) < 30: p.shout(["Super!", "Wow!", "Endlich!", "Klasse Arbeit!"].pick_random(), 4)

## Laternen gehen nacheinander an
func _lanterns() -> void:
	for d in 3:
		for x in range(-2, 3):
			for z in range(-2, 3):
				if maxi(absi(x), absi(z)) != d or world.gen.biome(Vector2i(x, z)) == "wild": continue
				for lz: int in [12, 27]:
					var p := Vector3i(x * 32 + 8, 44, z * 32 + lz)
					if world.at_any(p) == 67 or not world.plots.has(Vector2i(x, z)): world.set_block(p, 68, false)
					await get_tree().create_timer(.18).timeout

func finale() -> void:
	sites.show_site(""); hud.chapter("Geschafft!", "Die Stadt gehört dir")
	for i in 6:
		fx.confetti(Vector3(Sites.TOWER) + Vector3(randf_range(-9, 9), 6 + i * 3, randf_range(-9, 9))); Sfx.play("fanfare" if i % 3 == 0 else "auftrag")
		await get_tree().create_timer(.7).timeout
	Bus.say.emit("Rita", "Der Turm sendet! Der alte Schichtplan ist gelöscht, die Maschinen bleiben ab jetzt ruhig. Du bist die Bauleitung. Bau die Stadt weiter, wie du willst!", People.RITA_LOOK)

# ---------- Menü ----------
func _menu() -> void:
	menu = Control.new(); menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.add_child(menu)
	var g := Gradient.new(); g.set_color(0, Color(.06, .1, .15, .82)); g.set_color(1, Color(.06, .1, .15, 0))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_to = Vector2(1, 0)
	var bg := TextureRect.new(); bg.texture = gt; bg.set_anchors_preset(Control.PRESET_LEFT_WIDE); bg.anchor_right = .62; bg.stretch_mode = TextureRect.STRETCH_SCALE; bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; menu.add_child(bg)
	var tc := touch.on; var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_CENTER_LEFT); v.offset_left = 72 if not tc else 34 + safe.position.x; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.add_theme_constant_override("separation", 8 if not tc else 2); menu.add_child(v)
	var t := UI.label("ROHBAU", 128 if not tc else 82, UI.PAPER, UI.bold); t.add_theme_constant_override("line_spacing", -20); v.add_child(t)
	var s := UI.label("Der Konzern ist pleite, die Welt halb fertig.\nBau sie so zu Ende, wie du willst.", 21 if not tc else 16); v.add_child(s)
	loading = UI.label("", 20, UI.YELLOW, UI.semi); v.add_child(loading)
	menu_box = VBoxContainer.new(); menu_box.add_theme_constant_override("separation", 10); menu_box.visible = false; v.add_child(menu_box)
	var sp := Control.new(); sp.custom_minimum_size.y = 14 if not tc else 2; menu_box.add_child(sp)
	var b := UI.button("Weiterbauen" if not saved.is_empty() else "Schicht beginnen", UI.ORANGE, 30 if not tc else 26); b.name = "Start"; b.pressed.connect(begin); menu_box.add_child(b)
	if not saved.is_empty():
		var n := UI.button("Neue Welt", Color("3a4753"), 22 if not tc else 17); n.pressed.connect(func() -> void:
			if n.text == "Neue Welt": n.text = "Wirklich? Der alte Stand geht verloren"; return
			DirAccess.remove_absolute(SAVE); saved = {}; get_tree().reload_current_scene())
		menu_box.add_child(n)
	var h := GridContainer.new(); h.columns = 2; h.add_theme_constant_override("h_separation", 18); h.add_theme_constant_override("v_separation", 2); menu_box.add_child(h)
	for e: Array in [["Linker Daumen", "Laufen, weit durchziehen zum Rennen"], ["Rechter Daumen", "Wischen zum Umsehen"], ["Oranger Knopf", "Halten: abbauen und zuschlagen"], ["Grüner Knopf", "Setzen, öffnen, sprechen, einsteigen"]] if tc else [["WASD, Leertaste, Umschalt", "Laufen, springen, rennen"], ["Linke Maustaste", "Abbauen und zuschlagen"], ["Rechte Maustaste", "Setzen, öffnen, benutzen"], ["E", "Material und Handy"], ["1 bis 9, Mausrad", "Schnellleiste"], ["L, V, R", "Helmlampe, Kamera, Radio"], ["Pfeiltasten, Q, F", "Umsehen, abbauen, setzen ohne Maus"]]:
		h.add_child(UI.label(e[0], 17 if not tc else 15, UI.YELLOW, UI.semi)); h.add_child(UI.label(e[1], 16 if not tc else 14))
	if _info.get("tipp", false): menu_box.add_child(UI.label("iPhone: Teilen, dann „Zum Home-Bildschirm“. Von dort läuft es ohne Leisten.", 13, Color("cfd9e2")))
	_pause_menu()

var pmenu: Control
func _pause_menu() -> void:
	pmenu = Control.new(); pmenu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pmenu.visible = false; ui.add_child(pmenu)
	var d := ColorRect.new(); d.color = Color(.05, .08, .12, .62); d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pmenu.add_child(d)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.custom_minimum_size.x = 360; v.add_theme_constant_override("separation", 10); pmenu.add_child(v)
	var tc := touch.on
	var t := UI.label("Mittagspause", 54 if not tc else 40, UI.PAPER, UI.bold); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	var b := UI.button("Weiterbauen", UI.ORANGE, 28 if not tc else 24); b.pressed.connect(resume); v.add_child(b)
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); v.add_child(g)
	_opt(g, func() -> String: return "Grafik: " + quality.MODES[quality.mode], func() -> void: quality.next_mode())
	_opt(g, func() -> String: return "Ton: an" if Sfx.on else "Ton: aus", func() -> void: Sfx.on = not Sfx.on; Sfx._tune())
	_opt(g, func() -> String: return ("Umsehen: " if tc else "Maus: ") + ("schnell" if sens > 1.2 else "langsam" if sens < .8 else "normal"), func() -> void: sens = .6 if sens > 1.2 else 1.0 if sens < .8 else 1.5)
	_opt(g, func() -> String: return "Kamera: hinter dir" if player.third else "Kamera: eigene Augen", func() -> void: player.third = not player.third)
	if tc: _opt(g, func() -> String: return "Vollbild", func() -> void: if OS.has_feature("web"): JavaScriptBridge.eval("window.rohbau && window.rohbau.full(true)"))
	else: _opt(g, func() -> String: return "Sichtweite: %d m" % (world.radius * 16), func() -> void: quality.mode = "hoch"; world.radius = 4 if world.radius >= 8 else world.radius + 1; world.center = Vector2i(99999, 0))
	_opt(g, func() -> String: return "Messwerte: an" if quality.show else "Messwerte: aus", func() -> void: quality.show = not quality.show)

func _opt(g: Container, txt: Callable, f: Callable) -> void:
	var b := UI.button(txt.call(), Color("3a4753"), 20 if not touch.on else 17); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.x = 210
	b.pressed.connect(func() -> void:
		f.call(); _conf_write()
		for c: Node in g.get_children(): (c as Button).text = c.get_meta("txt").call())
	b.set_meta("txt", txt); g.add_child(b)

func begin() -> void:
	menu.visible = false; active = true; player.active = true; player.hand.visible = true; world.budget_us = 6000
	player.dress(player.outfit); concrete.game_ready(); grab()
	if saved.is_empty():
		player.body.pos = HOME; player.yaw = PI
		sites.show_site("schaft")
		if skip_intro: quests.begin()
		else: intro = 1; _intro_t = 0; player.hand.visible = false
	else: quests.begin()

func pause() -> void:
	hud.visible = false; _locked = false; paused = true; pmenu.visible = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; save()
	for n: Node in [player, machines, concrete, power, ghost, quests, sites, people, traffic, police, jobs]: n.process_mode = Node.PROCESS_MODE_DISABLED

func resume() -> void:
	hud.visible = true; paused = false; pmenu.visible = false; grab()
	for n: Node in [player, machines, concrete, power, ghost, quests, sites, people, traffic, police, jobs]: n.process_mode = Node.PROCESS_MODE_INHERIT

# ---------- Speichern ----------
func save() -> void:
	if not active: return
	var d := {"v": 3, "money": money, "feed": feed, "outfit": player.outfit, "owned": player.owned, "alarm_done": police.alarm_done, "spray": jobs.free_spray, "third": player.third, "seed": world.world_seed, "edits": world.edits, "placed": world.placed.keys(), "pos": player.pos(), "yaw": player.yaw, "hp": player.hp, "inv": player.inv.slots, "known": player.inv.known,
		"t": sky.t, "day": sky.day, "fuel": power.fuel, "q": quests.idx, "qc": quests.count, "sites": sites.done, "cars": traffic.save(), "bots": machines.save(), "night": machines.night_no, "mod": ghost.data, "msize": ghost.size}
	var f := FileAccess.open_compressed(SAVE, FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	if f: f.store_var(d); f.close()

func _read() -> Dictionary:
	if "--test" in OS.get_cmdline_user_args() or not FileAccess.file_exists(SAVE): return {}
	var f := FileAccess.open_compressed(SAVE, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE)
	if not f: return {}
	var d: Variant = f.get_var()
	return upgrade(d) if d is Dictionary else {}

func upgrade(d: Dictionary) -> Dictionary:
	if d.get("v") == 2:      # alte Stände übernehmen, zwei Aufträge sind neu dazugekommen
		d.v = 3; d.q = d.q + (0 if d.q < 6 else 1 if d.q < 10 else 2)
		d.merge({"money": 0, "feed": [], "outfit": 0, "owned": [0, 1], "alarm_done": false, "spray": true, "third": true})
	return d if d.get("v") == 3 else {}

func _apply_save() -> void:
	if saved.is_empty(): return
	var s := saved
	world.edits = s.edits
	for p: Vector3i in s.placed: world.placed[p] = true
	player.body.pos = s.pos; player.yaw = s.yaw; player.hp = s.hp; hud._hp = s.hp; player.inv.slots = s.inv; player.inv.known = s.known; player._fall_from = s.pos.y
	sky.t = s.t; sky.day = s.day; sky.is_night = sky.t > SkyCycle.NIGHT_START and sky.t < SkyCycle.NIGHT_END; sky.apply()
	power.rebuild(); power.fuel = s.fuel; quests.idx = s.q; quests.count = s.qc; sites.done = s.sites; traffic.recs.merge(s.cars, true); machines.night_no = s.night; machines.restore(s.bots)
	money = s.money; feed = s.feed; player.outfit = s.outfit; player.owned = s.owned; player.third = s.third; police.alarm_done = s.alarm_done; jobs.free_spray = s.spray
	ghost.data = s.mod; ghost.size = s.msize
	if not ghost.data.is_empty(): ghost._build()
