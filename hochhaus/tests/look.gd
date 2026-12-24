extends Node
## Bilder machen: look.tscn -- titel|teile|bau
var g: Spiel
func bild(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/hh_%s.png" % n)
func warte(n: int) -> void: for i in n: await get_tree().process_frame
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var w := "titel"
	for x in a: if not x.begins_with("--") and not "x" in x: w = x
	for x in a: if x.split("x").size() == 2 and x.split("x")[0].is_valid_int(): get_window().size = Vector2i(int(x.split("x")[0]), int(x.split("x")[1]))
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); await warte(5)
	if "--spar" in a: g.stufe = 1; g._fit()
	if w == "titel": g._blick = Vector3(-6, 9, 0); g._hoch = 25; await warte(60); await bild("titel")
	if w == "symbol": g.hud.visible = false; g.set_process(false); g.b.mast.visible = false; g.b.ausleger.visible = false; g.b.katze.visible = false; g.b.haken.visible = false; g.cam.position = Vector3(9, 12.5, 26); g.cam.look_at(Vector3(.3, 11.6, 0)); await warte(5); await bild("symbol")
	if w == "teile":
		for x in g.teile: x.queue_free()
		g.teile.clear(); g.hud.visible = false; g.stand = "zeig"; var i := 0
		for id in Teile.alle(): var y := g._neu(id); y.freeze = true; y.position = Vector3(-10.5 + (i % 4) * 7.2, 2.4 + (i / 4) * 4.6, 0); y.einziehen(); i += 1
		g.b.mast.visible = false; g.b.ausleger.visible = false; g.dreh_soll = .3; g.hoehe = 17; g.set_process(false); g.cam.position = Vector3(12, 11, 52); g.cam.look_at(Vector3(0, 9, 0)); g.b.licht(1.0 if "--nacht" in a else 0.0, 0, 0, g.teile.map(func(x: Teil) -> ShaderMaterial: return x.mat)); await warte(30); await bild("teile")
	get_tree().quit()
