class_name Karte
extends RefCounted
## Stadtplan von Loothattan: 12x12 Grundstücke zu 32 m, ringsum Meer. Hier stehen Viertel, feste Orte und Straßenmaße.
const S := 32
const G := 24                # Straßenhöhe, Füße stehen auf 25
const W := 10                # Straße: 0 und 9 Gehweg, 1 bis 8 Fahrbahn
const Y := 25.02
const PLAN: Array[String] = [
	"VVVPOSSOSOLK",
	"VvVPSSBSSOLK",
	"VVPRSOTSOSLH",
	"WWRDOSOSODHH",
	"WWRRJOYORDLH",
	"WPRDRDDRRDhK",
	"WWDRRDXxDRLH",
	"PWRGDRMRDDLK",
	"WRDRFRDRQRLH",
	"ARRDNNCNNDDb",
	"ANNnNNNNNNNb",
	"bbbbbbbbbbbb"]
const VIERTEL := {"kiez": "Kiez", "hafen": "Zahnradkai", "neon": "Neonmeile", "villen": "Speckgürtel", "bank": "Krawattenviertel"}
const FARBE := {"kiez": Color("ffb02e"), "hafen": Color("e8552d"), "neon": Color("ff2f92"), "villen": Color("7fd857"), "bank": Color("12c8ff"), "": Color("8b949c")}
## Feste Orte in Weltkoordinaten
const HEIM := Vector3(19, 25.02, 14)
const WERKSTATT := Vector3(16.5, 25.02, 45.5)
const TRESOR := Vector3(17, 12, -145)
const WACHE := Vector3(83.5, 25.02, 75)
const KLINIK := Vector3(20, 25.02, -52)
const FLUGPLATZ := Vector3(-174, 25.02, 114)

static func ch(k: Vector2i) -> String:
	if k.x < -6 or k.y < -6 or k.x > 5 or k.y > 5: return "~"
	return PLAN[k.y + 6][k.x + 6]
static func stadt(k: Vector2i) -> bool: return k.x >= -6 and k.y >= -6 and k.x <= 5 and k.y <= 5
## Hier fährt Verkehr. Die Strandstraße ganz im Süden bleibt frei: Rennstrecke mit Rampen
static func fahrbar(k: Vector2i) -> bool: return stadt(k) and k.y < 5
## Straße an der West- und Nordkante eines Grundstücks. Kreuzungen k liegen an dessen Nordwestecke
static func kreuz(k: Vector2i) -> bool: return stadt(k)
static func strasse(a: Vector2i, d: int) -> bool: return stadt(a) and stadt(a + DV[d])
const DV: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
static func viertel(k: Vector2i) -> String:
	if not stadt(k): return ""
	if k.x >= 4 and k.y < 3: return "hafen"
	if k.y >= 3: return "neon"
	if k.x <= -4: return "villen"
	if k.y <= -3: return "bank"
	return "kiez"
static func bei(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / 32), floori(p.z / 32))
static func viertel_bei(p: Vector3) -> String: return viertel(bei(p))
static func finde(c: String) -> Vector2i:
	for z in 12:
		var x := PLAN[z].find(c)
		if x >= 0: return Vector2i(x - 6, z - 6)
	return Vector2i.ZERO
static func finde_alle(c: String) -> Array[Vector2i]:
	var o: Array[Vector2i] = []
	for z in 12: for x in 12: if c.contains(PLAN[z][x]): o.append(Vector2i(x - 6, z - 6))
	return o
## Nummer fürs Fernmodell, mit einem Ring Meer drumherum
static func nr(k: Vector2i) -> int: return (k.x + 7) + (k.y + 7) * 14 if k.x >= -7 and k.y >= -7 and k.x <= 6 and k.y <= 6 else -1
