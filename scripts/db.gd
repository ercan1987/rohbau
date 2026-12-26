extends Node
## Lädt data/game.json und legt schnelle Nachschlagetabellen an.
const DIRS: Array[Vector3i] = [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,1,0),Vector3i(0,-1,0),Vector3i(0,0,1),Vector3i(0,0,-1)]
const K_AIR := 0
const K_CUBE := 1
const K_CUT := 2
const K_BLEND := 3
const K_MODEL := 4
const K_CROSS := 5
const K_BLATT := 6
const K_KEIL := 7
const KINDS := {"cube":1,"cut":2,"blend":3,"model":4,"cross":5,"blatt":6,"keil":7}

var blocks: Array = []            # id -> Dictionary
var items: Dictionary = {}        # id -> Dictionary (Blöcke und Items)
var recipes: Array = []
var id_of: Dictionary = {}        # key -> id
var kind := PackedByteArray()
var opaque := PackedByteArray()
var solid := PackedByteArray()
var light := PackedByteArray()
var climb := PackedByteArray()
var tex := PackedByteArray()      # id*6+dir -> Layer
var tex_array: Texture2DArray
var rel_array: Texture2DArray
var lampen := PackedInt32Array()
var par := PackedVector4Array()
var weak := PackedByteArray()
var hard := PackedFloat32Array()
var icons: Dictionary = {}        # id -> AtlasTexture
var _icon_bild: Image
var icons3d: Dictionary = {}      # id -> eigene Textur für 3D-Flächen
var layer_color: PackedColorArray = PackedColorArray()

func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/game.json"))
	hard.resize(256)
	for a: PackedByteArray in [kind, opaque, solid, light, climb, weak]:
		a.resize(256)
	tex.resize(256 * 6)
	blocks.resize(256)
	var names: Array = d.tex
	for b: Dictionary in d.blocks:
		var id := int(b.id)
		b.id = id
		blocks[id] = b
		items[id] = b
		b["stack"] = 99
		b["tool"] = null
		id_of[b.key] = id
		kind[id] = KINDS[b.kind]
		opaque[id] = 1 if b.opaque else 0
		solid[id] = 1 if b.solid else 0
		light[id] = int(b.light)
		if b.light > 0: lampen.append(id)
		climb[id] = 1 if b.climb else 0
		weak[id] = 1 if b.weak else 0; hard[id] = 99.0 if b.hard < 0 else b.hard
		var t: Array = b.tex
		for dir in 6:
			var slot: int = [1, 1, 0, 3, 2, 2][dir]
			tex[id * 6 + dir] = names.find(t[slot])
	for i: Dictionary in d.items:
		i.id = int(i.id)
		items[i.id] = i
		id_of[i.key] = i.id
	recipes = d.recipes
	for i in 128:
		if i < names.size(): var q: Array = d.texp[i]; par.append(Vector4(1.0 / q[0], q[1], q[2], q[3])); var c: Array = d.texc[i]; layer_color.append(Color(c[0], c[1], c[2]))
		else: par.append(Vector4.ZERO)
	_load_textures(names.size())
	_load_icons()

func _sheet(f: String) -> Image:
	var img := Image.new(); img.load_webp_from_buffer(FileAccess.get_file_as_bytes(f)); return img

func _load_textures(n: int) -> void:
	tex_array = _array("res://assets/tex/farbe.bin", n, Image.FORMAT_RGBA8); rel_array = _array("res://assets/tex/relief.bin", n, Image.FORMAT_RGB8)

func _array(f: String, n: int, fmt: Image.Format) -> Texture2DArray:
	var img := _sheet(f); img.convert(fmt); var layers: Array[Image] = []
	for i in n:
		var l := img.get_region(Rect2i((i % 10) * 256, (i / 10) * 256, 256, 256)); l.generate_mipmaps(); layers.append(l)
	var t := Texture2DArray.new(); t.create_from_images(layers); return t

func _load_icons() -> void:
	var bild := _sheet("res://assets/icons/icons.bin"); var sheet := ImageTexture.create_from_image(bild); _icon_bild = bild
	var keys: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	for i in keys.size():
		var a := AtlasTexture.new()
		a.atlas = sheet
		a.region = Rect2((i % 10) * 96, (i / 10) * 96, 96, 96)
		if id_of.has(keys[i]): icons[id_of[keys[i]]] = a

func icon3d(i: int) -> Texture2D:
	if not icons3d.has(i):
		var a: AtlasTexture = icons[i]
		var img := _icon_bild.get_region(Rect2i(a.region))
		icons3d[i] = ImageTexture.create_from_image(img)
	return icons3d[i]

func id(key: String) -> int:
	return id_of.get(key, 0)

func item_name(i: int) -> String:
	return items[i].name if items.has(i) else ""

func is_block(i: int) -> bool:
	return i > 0 and i < 256
