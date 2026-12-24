extends Node
## Bilder: look.tscn -- titel | sicht
var g: Spiel
func bild(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/in_%s.png" % n)
func warte(n: int) -> void: for i in n: await get_tree().process_frame
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); for x in a: if x.split("x").size() == 2 and x.split("x")[0].is_valid_int(): get_window().size = Vector2i(int(x.split("x")[0]), int(x.split("x")[1]))
	g = load("res://scenes/main.tscn").instantiate(); add_child(g); await warte(8)
	if "titel" in a: await bild("titel")
	if "sicht" in a: g.los(); await warte(20); g.sp.dreh = -.1; await warte(5); await bild("sicht"); g.sp.position = Vector3(-3, 9.5, -1); g.sp.dreh = .9; g.sp.neig = -.15; await warte(30); await bild("sicht2")
	if "symbol" in a:
		g.hud.visible = false; g.stand = "bild"; g.set_process(false); g.sp.geraet.visible = false; g.tcam.make_current(); g.tcam.fov = 34; g.rita.rotation.y = .5; g.tcam.position = g.rita.position + Vector3(2.0, 1.6, 4.2); g.tcam.look_at(g.rita.position + Vector3(0, .95, 0)); g.himmel.position = g.tcam.position; await warte(4); await bild("symbol")
	get_tree().quit()
