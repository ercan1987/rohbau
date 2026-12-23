extends Node
## Lädt data/game.json und legt schnelle Nachschlagetabellen an.
const DIRS: Array[Vector3i] = [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,1,0),Vector3i(0,-1,0),Vector3i(0,0,1),Vector3i(0,0,-1)]
const K_AIR := 0
const K_CUBE := 1
const K_CUT := 2
const K_BLEND := 3
const K_MODEL := 4
const K_CROSS := 5
const K_KABEL := 6
const KINDS := {"cube":1,"cut":2,"blend":3,"model":4,"cross":5,"kabel":6}

var blocks: Array = []            # id -> Dictionary
var items: Dictionary = {}        # id -> Dictionary (Blöcke und Items)
var recipes: Array = []
var devices: Dictionary = {}
var id_of: Dictionary = {}        # key -> id
var kind := PackedByteArray()
var opaque := PackedByteArray()
var solid := PackedByteArray()
var light := PackedByteArray()
var climb := PackedByteArray()
var tex := PackedByteArray()      # id*6+dir -> Layer
var tex_array: Texture2DArray
var icons: Dictionary = {}        # id -> AtlasTexture
var icons3d: Dictionary = {}      # id -> eigene Textur für 3D-Flächen
var layer_color: PackedColorArray = PackedColorArray()

func _ready() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/game.json"))
	for a: PackedByteArray in [kind, opaque, solid, light, climb]:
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
		climb[id] = 1 if b.climb else 0
		var t: Array = b.tex
		for dir in 6:
			var slot: int = [1, 1, 0, 3, 2, 2][dir]
			tex[id * 6 + dir] = names.find(t[slot])
	for i: Dictionary in d.items:
		i.id = int(i.id)
		items[i.id] = i
		id_of[i.key] = i.id
	recipes = d.recipes
	devices = d.devices
	_load_textures(names.size())
	_load_icons()

func _load_textures(n: int) -> void:
	var img: Image = (load("res://assets/tex/blocks.png") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var layers: Array[Image] = []
	for i in n:
		var l := img.get_region(Rect2i((i % 10) * 128, (i / 10) * 128, 128, 128))
		var s := l.duplicate() as Image
		s.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
		layer_color.append(Color(s.get_pixel(0, 0), 1.0))
		l.generate_mipmaps()
		layers.append(l)
	tex_array = Texture2DArray.new()
	tex_array.create_from_images(layers)

func _load_icons() -> void:
	var sheet: Texture2D = load("res://assets/icons/icons.png")
	var keys: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	for i in keys.size():
		var a := AtlasTexture.new()
		a.atlas = sheet
		a.region = Rect2((i % 10) * 96, (i / 10) * 96, 96, 96)
		icons[id_of[keys[i]]] = a

func icon3d(i: int) -> Texture2D:
	if not icons3d.has(i):
		var a: AtlasTexture = icons[i]
		var img := a.atlas.get_image().get_region(Rect2i(a.region)); img.clear_mipmaps()
		icons3d[i] = ImageTexture.create_from_image(img)
	return icons3d[i]

func id(key: String) -> int:
	return id_of.get(key, 0)

func item_name(i: int) -> String:
	return items[i].name if items.has(i) else ""

func is_block(i: int) -> bool:
	return i > 0 and i < 256
