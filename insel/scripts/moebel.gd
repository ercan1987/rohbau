class_name Moebel
extends RefCounted
## Runde Möbel. Farbteile (Alpha .7) nehmen die Farbe des gewählten Materials an
const ARTEN := [["bett", "Bett"], ["tisch", "Tisch"], ["hocker", "Hocker"], ["lampe", "Lampe"], ["blume", "Topfpflanze"], ["regal", "Regal"], ["teppich", "Teppich"], ["tuer", "Runde Tür"], ["fahne", "Fahne"], ["tor", "Renntor"]]
static var netz := {}
static func bau(art: String) -> ArrayMesh:
	if netz.has(art): return netz[art]
	var k := Bau.new(); var F := Color(1, 1, 1, .7); var F2 := Color(.82, .82, .82, .7); var H := Color("b5805a"); var W := Color("fdf6ea"); var T := Color("2b2640")
	match art:
		"bett": k.box(Vector3(0, .28, 0), Vector3(1.25, .3, 2.1), H, .14, 2); k.box(Vector3(0, .48, .1), Vector3(1.15, .28, 1.85), F, .13, 2); k.ball(Vector3(0, .66, -.68), Vector3(.42, .13, .24), W, 12); k.ball(Vector3(0, .62, -1.0), Vector3(.7, .6, .14), H, 14)
		"tisch": k.lathe(Vector3.ZERO, [[0, 0], [.34, 0], [.3, .07], [.09, .16], [.08, .6], [.2, .68]], H, 14); k.lathe(Vector3(0, .66, 0), [[0, 0], [.6, 0], [.66, .05], [.6, .1], [0, .1]], F, 22); k.lathe(Vector3(.2, .76, .1), [[0, 0], [.07, 0], [.09, .13], [.07, .13], [0, .04]], W, 10); k.ball(Vector3(-.2, .82, -.08), Vector3.ONE * .08, Color("ff5f8f"), 9)
		"hocker": k.lathe(Vector3.ZERO, [[0, 0], [.2, 0], [.13, .1], [.14, .28], [.24, .34]], H, 12); k.ball(Vector3(0, .4, 0), Vector3(.33, .14, .33), F, 14)
		"lampe": k.lathe(Vector3.ZERO, [[0, 0], [.22, 0], [.2, .06], [.04, .1], [.035, 1.25]], T, 12); k.lathe(Vector3(0, 1.2, 0), [[.3, 0], [.34, .05], [.2, .36], [.1, .4]], F, 16); k.ball(Vector3(0, 1.24, 0), Vector3.ONE * .14, Bau.lampe("fff0b8"), 12)
		"blume":
			k.lathe(Vector3.ZERO, [[0, 0], [.18, 0], [.27, .3], [.24, .36], [.2, .3], [0, .3]], F, 14)
			for i in 6: var a := i * TAU / 6; k.ball(Vector3(cos(a) * .2, .58 + (i % 2) * .16, sin(a) * .2), Vector3(.09, .26, .09), Color("5fb58a"), 8, Basis(Vector3(sin(a), 0, -cos(a)), .5))
			k.ball(Vector3(0, .92, 0), Vector3.ONE * .12, Color("ffc53d"), 10)
		"regal":
			k.box(Vector3(0, .85, -.05), Vector3(1.1, 1.7, .34), F, .16, 2)
			for y in [.45, .95, 1.4]: k.box(Vector3(0, y - .16, .1), Vector3(.92, .05, .2), H, .02); for i in 5: k.box(Vector3(-.34 + i * .17, y, .13), Vector3(.1, .24 + fposmod(i * .37 + y, .1), .14), [Color("ff7a5c"), Color("2fa9a0"), Color("ffc53d"), Color("8f7fe0"), W][(i + int(y * 5)) % 5], .03)
		"teppich": k.lathe(Vector3.ZERO, [[0, .03], [.45, .035]], F2, 26); k.lathe(Vector3.ZERO, [[.45, .035], [.8, .035]], W, 26); k.lathe(Vector3.ZERO, [[.8, .035], [1.1, .03], [1.15, 0]], F, 26)
		"tuer": k.lathe(Vector3(0, 1.02, 0), [[.98, -.1], [1.12, -.1], [1.15, 0], [1.12, .1], [.98, .1]], H, 28, Basis(Vector3.RIGHT, PI / 2)); k.lathe(Vector3(0, 1.02, 0), [[0, -.05], [.98, -.05], [.98, .05], [0, .05]], F, 28, Basis(Vector3.RIGHT, PI / 2)); k.ball(Vector3(.6, 1.0, .1), Vector3.ONE * .07, Color("ffc53d"), 9); k.lathe(Vector3(0, 1.35, 0), [[0, -.07], [.26, -.07], [.26, .07], [0, .07]], Color("a8e6ea"), 18, Basis(Vector3.RIGHT, PI / 2))
		"fahne": k.lathe(Vector3.ZERO, [[.05, -.3], [.04, 2.9]], W, 8); k.ball(Vector3(0, 2.95, 0), Vector3.ONE * .09, Color("ffc53d"), 9); for i in 6: k.ball(Vector3(.16 + i * .17, 2.55 + sin(i * 1.1) * .05, 0), Vector3(.14, .3 - i * .02, .035), F if i % 2 else F2, 10)
		"tor": k.lathe(Vector3(0, 1.5, 0), [[2.35, -.16], [2.68, -.16], [2.76, 0], [2.68, .16], [2.35, .16], [2.28, 0], [2.35, -.16]], F, 30, Basis(Vector3.RIGHT, PI / 2)); for i in 9: var a := i * PI / 8; k.ball(Vector3(cos(a) * 2.52, 1.5 + sin(a) * 2.52, 0), Vector3(.17, .17, .25), W, 8)
	netz[art] = k.mesh(); return netz[art]
