"""Einzige Quelle für Blöcke, Items, Rezepte und Texturwerte -> data/game.json"""
import json, os
OUT = os.path.join(os.path.dirname(__file__), "..", "data", "game.json")
# Textur: (Meter je Kachel, Glanz 0..1, Leuchtart, Relief). Leuchtart: 0 keine, 1 Alpha leuchtet immer, 2 Alpha ist Fensterglas (spiegelt, nachts an), 3 Tanzfläche
TEX = {
 "fels":(4,0,0,1),"grund":(4,0,0,1),"erde":(2,0,0,1),"gras":(4,0,0,.6),"gras_seite":(1,0,0,.6),"sand":(4,0,0,.5),
 "asphalt":(4,.06,0,.35),"linie_xa":(1,.06,0,.3),"linie_xb":(1,.06,0,.3),"linie_za":(1,.06,0,.3),"linie_zb":(1,.06,0,.3),"zebra_x":(1,.06,0,.3),"zebra_z":(1,.06,0,.3),
 "gehweg":(2,.05,0,.8),"beton":(4,.05,0,.4),"beton_dunkel":(4,.08,0,.6),"ziegel":(2,0,0,1.2),"ziegel_weiss":(2,.05,0,1.1),"klinker":(2,.05,0,1.2),
 "putz_creme":(4,0,0,.18),"putz_rosa":(4,0,0,.18),"putz_mint":(4,0,0,.18),"putz_weiss":(4,0,0,.18),"putz_gelb":(4,0,0,.18),
 "holz":(2,.05,0,.9),"parkett":(2,.22,0,.4),"marmor":(4,.35,0,.1),"marmor_schwarz":(4,.45,0,.1),"gold":(2,.8,0,.35),"stahl":(2,.35,0,.7),"wellblech":(2,.2,0,1.6),
 "cont_rot":(2,.15,0,1.8),"cont_blau":(2,.15,0,1.8),"cont_gelb":(2,.15,0,1.8),"cont_gruen":(2,.15,0,1.8),
 "fassade_glas":(4,.75,2,.4),"fassade_dunkel":(4,.8,2,.4),"fassade_gold":(4,.8,2,.4),"fassade_stein":(4,.6,2,.5),"fassade_ziegel":(4,.6,2,1.0),"fassade_hotel":(4,.6,2,.35),
 "glas":(2,.6,0,0),"neon_pink":(1,0,1,.4),"neon_cyan":(1,0,1,.4),"neon_gelb":(1,0,1,.4),"lampe":(1,0,1,.2),"laterne":(1,0,1,.2),"mast":(1,.3,0,.2),
 "stamm":(1,0,0,1.2),"palme":(1,0,0,1.2),"stamm_oben":(1,0,0,.6),"laub":(1,0,0,0),"palmblatt":(1,0,0,0),"hecke":(2,0,0,1.0),"wasser":(4,.7,0,.6),"poolfliese":(1,.3,0,.4),
 "teppich":(2,0,0,.4),"tanzflaeche":(2,.4,3,.2),"tresor":(1,.4,0,1.0),"tresor_seite":(1,.4,0,.8),"automat":(1,.2,1,.6),"blech":(2,.3,0,.4),"dunkelblech":(2,.3,0,.4),"kiste":(1,.1,0,1.0),"kiste_oben":(1,.1,0,1.0),
 "werkbank":(1,.1,0,.9),"werkbank_oben":(1,.1,0,.7),"kamera":(1,.2,1,.5),"bunker":(4,.05,0,1.0),"dynamit":(1,.1,1,.8),"dynamit_oben":(1,.1,0,.8),"tresen":(1,.15,0,.9),"tresen_oben":(2,.5,0,.1),
 "dj":(1,.3,1,.5),"dj_oben":(1,.3,1,.5),"kasse":(1,.2,1,.5),"drucker":(1,.2,1,.6),"server":(1,.2,1,.5),"roulette":(1,.3,0,.4),"zaun":(1,.2,0,0),"geruest":(1,.1,0,0),"kran":(1,.1,0,0),
 "blume":(1,0,0,0),"farn":(1,0,0,0),"fahne":(1,0,0,.3),"dachkies":(4,0,0,1.0),"dachziegel":(2,.05,0,1.4),"solar":(2,.7,0,.3),"reklame1":(4,.1,1,.1),"reklame2":(4,.1,1,.1),"reklame3":(4,.1,1,.1),"reklame4":(4,.1,1,.1),
 "aufzug":(1,.4,1,.5),"schild":(1,.1,1,.3),"polster":(1,.1,0,1.2),"rampe":(1,.1,0,.4),"dielen":(2,.05,0,1.0),"kern":(4,.02,0,.6),
 "beutetresor":(1,.5,1,.9),"waffenschrank":(1,.2,1,.7),"bett":(1,.05,0,.6),"bett_oben":(1,.05,0,.5),"plan":(1,.1,1,.3),"geschuetz":(1,.3,1,.6),"geschuetz_oben":(1,.3,1,.5),"stahltuer":(1,.3,0,.8),"tuer_auf":(1,.3,0,0),"stachel":(1,.2,0,0),
 "lager":(1,.1,0,.8),"fabrik":(1,.2,1,.7),"generator":(1,.3,1,.6),"regal":(1,.1,0,.8),"sandsack":(1,0,0,1.6),"ware":(1,.1,0,.8),"rezeption":(1,.3,1,.5),"klingel":(1,.2,1,.5),"vitrine":(1,.6,1,.3)}
NAMES = list(TEX)
B = []
def b(id, key, name, tex, kind="cube", hard=1.0, lvl=0, price=0, light=0, solid=True, opaque=None, snd="stein", info="", climb=False, boxes=None, drop=None, weak=False, cat="", lux=0):
    if isinstance(tex, str): tex = [tex]*4
    if len(tex) == 2: tex = [tex[0], tex[1], tex[1], tex[0]]
    if len(tex) == 3: tex = [tex[0], tex[1], tex[2], tex[0]]
    if opaque is None: opaque = kind == "cube"
    B.append(dict(id=id, key=key, name=name, tex=tex, kind=kind, hard=hard, lvl=lvl, price=price, light=light, solid=solid, opaque=opaque, snd=snd, info=info,
        climb=climb, boxes=boxes or [], drop=key if drop is None else drop, weak=weak, cat=cat, lux=lux))
# tex: [oben, seite(x), front(z), unten]. hard = Sekunden mit bloßen Händen, Sprengkraft reißt alles unter 9
b(1,"fels","Fels","fels",hard=4,price=2,cat="Rohbau"); b(2,"grund","Inselsockel","grund",hard=-1)
b(3,"erde","Erde","erde",hard=.6,snd="erde",price=1,cat="Garten"); b(4,"gras","Rasen",["gras","gras_seite","gras_seite","erde"],hard=.7,snd="erde",price=2,cat="Garten")
b(5,"sand","Sand","sand",hard=.5,snd="erde",price=1,cat="Garten"); b(6,"asphalt","Asphalt","asphalt",hard=1.6,price=2,cat="Rohbau")
for i,k in enumerate(["linie_xa","linie_xb","linie_za","linie_zb","zebra_x","zebra_z"]): b(7+i,k,"Fahrbahn",[k,"asphalt","asphalt","asphalt"],hard=1.6,drop="asphalt")
b(13,"gehweg","Gehwegplatten","gehweg",hard=1.4,price=2,cat="Rohbau"); b(14,"beton","Beton","beton",hard=3,price=3,cat="Rohbau"); b(15,"beton_dunkel","Dunkler Beton","beton_dunkel",hard=3,price=4,cat="Rohbau",lux=1)
b(16,"ziegel","Roter Ziegel","ziegel",hard=2.2,price=4,cat="Rohbau"); b(17,"ziegel_weiss","Weißer Ziegel","ziegel_weiss",hard=2.2,price=5,cat="Rohbau",lux=1); b(18,"klinker","Dunkler Klinker","klinker",hard=2.4,price=5,cat="Rohbau",lux=1)
for i,(k,n) in enumerate([("creme","Cremeputz"),("rosa","Rosa Putz"),("mint","Mintputz"),("weiss","Weißer Putz"),("gelb","Sonnenputz")]): b(19+i,"putz_"+k,n,"putz_"+k,hard=1.6,price=4,cat="Rohbau")
b(24,"holz","Holzbohlen","holz",hard=1,snd="holz",price=3,cat="Rohbau"); b(25,"parkett","Parkett","parkett",hard=1,snd="holz",price=8,cat="Luxus",lux=2)
b(26,"marmor","Weißer Marmor","marmor",hard=2.6,price=20,cat="Luxus",lux=4); b(27,"marmor_schwarz","Schwarzer Marmor","marmor_schwarz",hard=2.6,price=25,cat="Luxus",lux=5)
b(28,"gold","Goldblock","gold",hard=2.5,snd="metall",price=400,cat="Luxus",lux=20,info="Lässt sich im Handy verkaufen"); b(29,"stahl","Stahl","stahl",hard=3.6,snd="metall",price=6,cat="Rohbau")
b(30,"wellblech","Wellblech","wellblech",hard=1.2,snd="metall",price=3,cat="Rohbau")
for i,(k,n) in enumerate([("rot","Roter"),("blau","Blauer"),("gelb","Gelber"),("gruen","Grüner")]): b(31+i,"cont_"+k,n+" Container","cont_"+k,hard=1.6,snd="metall",price=4,cat="Rohbau")
b(35,"fassade_glas","Glasfassade","fassade_glas",hard=1.4,snd="glas",price=9,cat="Fassade",lux=2); b(36,"fassade_dunkel","Dunkle Glasfassade","fassade_dunkel",hard=1.4,snd="glas",price=10,cat="Fassade",lux=3); b(37,"fassade_gold","Goldglas","fassade_gold",hard=1.4,snd="glas",price=30,cat="Fassade",lux=6)
b(38,"fassade_stein","Steinfassade","fassade_stein",hard=2.4,price=8,cat="Fassade",lux=1); b(39,"fassade_ziegel","Ziegelfassade","fassade_ziegel",hard=2.2,price=7,cat="Fassade"); b(40,"fassade_hotel","Hotelfassade","fassade_hotel",hard=1.8,price=9,cat="Fassade",lux=2)
b(41,"glas","Fensterglas","glas",kind="blend",hard=.3,snd="glas",price=4,weak=True,cat="Fassade",info="Zerspringt bei einem Schuss")
b(42,"neon_pink","Neon Pink","neon_pink",hard=.6,light=14,snd="glas",price=15,cat="Licht",lux=3); b(43,"neon_cyan","Neon Cyan","neon_cyan",hard=.6,light=14,snd="glas",price=15,cat="Licht",lux=3); b(44,"neon_gelb","Neon Gold","neon_gelb",hard=.6,light=14,snd="glas",price=15,cat="Licht",lux=3)
b(45,"lampe","Deckenlicht","lampe",hard=.4,light=14,snd="glas",price=6,cat="Licht",lux=1); b(46,"laterne","Laterne",["dunkelblech","laterne","laterne","laterne"],hard=.6,light=14,snd="glas",price=8,weak=True,cat="Licht",boxes=[[3,0,3,13,16,13]],kind="model",opaque=False)
b(47,"mast","Mast","mast",kind="model",hard=.8,snd="metall",price=3,weak=True,cat="Licht",boxes=[[6,0,6,10,16,10]])
b(48,"stamm","Baumstamm",["stamm_oben","stamm"],hard=1.2,snd="holz",price=3,cat="Garten"); b(49,"palme","Palmenstamm","palme",kind="model",hard=1,snd="holz",price=4,cat="Garten",boxes=[[4,0,4,12,16,12]])
b(50,"wasser","Wasser","wasser",kind="blend",hard=-1,solid=False,snd="wasser"); b(51,"laub","Laub","laub",kind="cut",hard=.2,snd="erde",price=1,cat="Garten"); b(52,"palmblatt","Palmwedel","palmblatt",kind="blatt",hard=.2,solid=False,snd="erde",price=2,cat="Garten")
b(53,"hecke","Hecke","hecke",hard=.4,snd="erde",price=2,weak=True,cat="Garten"); b(54,"poolfliese","Poolfliesen","poolfliese",hard=1.4,price=6,cat="Luxus",lux=2)
b(55,"teppich","Roter Teppich","teppich",hard=.5,snd="erde",price=8,cat="Luxus",lux=2); b(56,"tanzflaeche","Tanzfläche","tanzflaeche",hard=1,light=9,snd="glas",price=30,cat="Luxus",lux=6)
b(57,"tresor","Tresor",["tresor_seite","tresor_seite","tresor"],hard=9.5,lvl=2,snd="metall",drop="",info="Knackt nur Sprengstoff oder ein Bohrhammer"); b(58,"automat","Geldautomat",["dunkelblech","dunkelblech","automat"],hard=8.5,lvl=2,snd="metall",light=5,drop="",info="Dynamit davor, zünden, einsammeln")
b(59,"kiste","Beutekiste",["kiste_oben","kiste"],hard=.6,snd="holz",drop="",info="Rechtsklick öffnet sie"); b(60,"werkbank","Werkbank",["werkbank_oben","werkbank"],hard=1,snd="holz",price=60,cat="Technik",info="Hier baust du Waffen, Munition und Sprengstoff")
b(61,"kamera","Überwachungskamera",["dunkelblech","kamera"],hard=.6,snd="metall",price=40,weak=True,cat="Technik",info="Sieht 14 Meter weit. Kaputt sieht sie nichts mehr"); b(62,"bunker","Panzerbeton","bunker",hard=12,lvl=2,price=40,cat="Rohbau",info="Hält selbst Raketen stand")
b(63,"dynamit","Dynamit",["dynamit_oben","dynamit"],hard=.3,snd="holz",price=0,drop="dynamit",info="Hinstellen und mit Rechtsklick zünden, oder einfach draufschießen")
b(64,"tresen","Bartresen",["tresen_oben","tresen"],hard=1,snd="holz",price=300,cat="Geschäft",lux=2,info="Macht aus einem Raum mit Dach eine Bar"); b(65,"dj","DJ-Pult",["dj_oben","dj"],hard=1,snd="metall",light=8,price=2500,cat="Geschäft",lux=4,info="Macht aus einem Raum mit Dach einen Club")
b(66,"kasse","Ladenkasse",["dunkelblech","kasse"],hard=1,snd="metall",price=120,cat="Geschäft",info="Macht aus einem Raum mit Dach einen Laden"); b(67,"drucker","Gelddrucker",["dunkelblech","drucker"],hard=1.4,snd="metall",light=5,price=6000,cat="Geschäft",info="Druckt Scheine. Die Polizei mag das nicht")
b(68,"server","Kryptomine",["dunkelblech","server"],hard=1.4,snd="metall",light=6,price=4000,cat="Geschäft",info="Rechnet dir im Keller Geld aus"); b(69,"roulette","Roulettetisch",["roulette","tresen"],hard=1,snd="holz",price=9000,cat="Geschäft",lux=5,info="Macht aus einem Raum mit Dach ein Casino")
b(70,"zaun","Maschendraht","zaun",kind="cut",hard=.5,snd="metall",price=2,weak=True,cat="Rohbau"); b(71,"geruest","Gerüst","geruest",kind="cut",hard=.4,snd="metall",climb=True,price=2,cat="Rohbau",info="Springen halten: hochklettern"); b(72,"kran","Krangitter","kran",kind="cut",hard=2,snd="metall",climb=True,price=3,cat="Rohbau",info="Springen halten: hochklettern")
b(73,"blume","Blumen","blume",kind="cross",hard=.1,solid=False,snd="erde",price=1,cat="Garten"); b(74,"farn","Farn","farn",kind="cross",hard=.1,solid=False,snd="erde",price=1,cat="Garten")
b(75,"fahnenmast","Fahnenmast","mast",kind="model",hard=-1,snd="metall",boxes=[[6,0,6,10,16,10]]); b(76,"dachkies","Kiesdach","dachkies",hard=1.4,price=2,cat="Rohbau"); b(77,"dachziegel","Dachziegel","dachziegel",hard=1.4,price=4,cat="Rohbau"); b(78,"solar","Solardach",["solar","dunkelblech","dunkelblech","dunkelblech"],hard=1,snd="glas",price=20,cat="Technik")
for i in range(4): b(79+i,"reklame%d"%(i+1),"Leuchtreklame",["dunkelblech","reklame%d"%(i+1),"reklame%d"%(i+1),"dunkelblech"],hard=.8,snd="metall",light=8,price=12,cat="Licht",lux=2,info="Vier mal vier davon ergeben ein Bild")
b(83,"aufzug","Aufzug",["dunkelblech","aufzug"],hard=2,snd="metall",light=6,price=500,cat="Technik",info="Zwei übereinander verbinden sich. Rechtsklick fährt")
b(84,"schild","Schild",["dunkelblech","schild"],hard=.8,snd="metall",light=5,drop=""); b(85,"polster","Loungepolster","polster",hard=.6,snd="erde",price=12,cat="Luxus",lux=3)
b(86,"rampe","Sprungrampe","rampe",kind="keil",hard=.8,snd="holz",price=25,cat="Technik",info="Mit Vollgas drüber"); b(87,"dielen","Strandholz","dielen",hard=1,snd="holz",price=4,cat="Rohbau",lux=1); b(88,"kern","Leerstand","kern",hard=1.2,price=0,drop="beton")

b(89,"beutetresor","Beutetresor",["tresor_seite","tresor_seite","beutetresor"],hard=9.5,lvl=2,snd="metall",light=5,price=800,cat="Versteck",info="Hier landet die Beute. Gangs wissen das auch"); b(90,"waffenschrank","Waffenschrank",["dunkelblech","waffenschrank"],hard=2,snd="metall",light=4,price=500,cat="Versteck",info="Füllt Munition und Weste auf")
b(91,"bett","Etagenbett",["bett_oben","bett"],hard=.8,snd="holz",price=150,cat="Versteck",info="Schlafplatz für ein Crewmitglied",lux=1); b(92,"planungstisch","Planungstisch",["plan","werkbank"],hard=1,snd="holz",light=6,price=400,cat="Versteck",info="Hier planst du die großen Coups")
b(93,"geschuetz","Geschützturm",["geschuetz_oben","geschuetz"],kind="model",opaque=False,hard=4,snd="metall",light=5,price=1200,cat="Versteck",info="Schießt von selbst auf Angreifer, 18 Meter weit",boxes=[[2,0,2,14,13,14]])
b(94,"stahltuer","Stahltür","stahltuer",hard=5,snd="metall",price=200,cat="Versteck",info="Geht für dich und deine Crew auf, hält andere auf"); b(95,"stahltuer_auf","Offene Stahltür","tuer_auf",kind="cut",hard=5,solid=False,snd="metall",drop="stahltuer")
b(96,"stachel","Stachelfalle","stachel",kind="cross",hard=.4,solid=False,snd="metall",price=60,cat="Versteck",info="Tut Angreifern weh und bremst sie"); b(97,"lager","Warenlager","lager",hard=1.2,snd="holz",price=600,cat="Versteck",info="Platz für 20 Kisten Schmuggelware")
b(98,"fabrik","Käseschmiede",["dunkelblech","fabrik"],hard=1.4,snd="metall",light=6,price=3000,cat="Versteck",info="Macht aus Schwarzkäse teuren Trüffelkäse"); b(99,"tunneltor","Tunneltor",["dunkelblech","stahltuer"],hard=2,snd="metall",price=700,cat="Versteck",info="Zwei Tore, durch einen Gang verbunden: Lieferungen kommen unterirdisch")
b(100,"generator","Schutzgenerator",["dunkelblech","generator"],hard=1.6,snd="metall",light=10,drop="elektronik",info="Hält das Schutzfeld vom Doktor am Laufen"); b(101,"geheimregal","Geheimregal","regal",hard=2.5,snd="holz",price=350,cat="Versteck",info="Sieht aus wie ein Regal, ist aber eine Tür. Angreifer finden sie nicht")
b(102,"geheimregal_auf","Offenes Geheimregal","tuer_auf",kind="cut",hard=1,solid=False,snd="holz",drop="geheimregal"); b(103,"sandsack","Sandsäcke","sandsack",hard=5,snd="erde",price=8,cat="Versteck",info="Billig und zäh")
b(104,"ware","Schmuggelkiste",["kiste_oben","ware"],hard=.6,snd="holz",drop=""); b(105,"rezeption","Rezeption",["tresen_oben","rezeption"],hard=1,snd="holz",light=4,price=1500,cat="Geschäft",lux=4,info="Macht aus einem Raum mit Dach ein Hotel"); b(106,"klingel","Klingelbrett",["dunkelblech","klingel"],hard=1,snd="metall",light=3,price=250,cat="Geschäft",info="Macht aus einem Raum mit Dach ein Mietshaus")
b(107,"vitrine","Vitrine",["vitrine","vitrine","vitrine","dunkelblech"],hard=.4,snd="glas",light=7,weak=True,price=200,cat="Luxus",lux=5,drop="",info="Mit Schmuck gefüllt lohnt sie sich")

I = []
def it(key, name, info="", stack=99, tool=None, speed=1.0, lvl=0, price=0, gun=None, n=1):
    I.append(dict(id=256+len(I), key=key, name=name, info=info, stack=stack, tool=tool, speed=speed, lvl=lvl, price=price, gun=gun, n=n))
G = lambda dmg,rate,spread,rng,ammo,mag,rel,pel=1,auto=False,kick=.012,boom=0: dict(dmg=dmg,rate=rate,spread=spread,range=rng,ammo=ammo,mag=mag,reload=rel,pellets=pel,auto=auto,kick=kick,boom=boom)
it("vorschlag","Vorschlaghammer","Reißt Wände ein",1,"hammer",4.5,1); it("bohrhammer","Bohrhammer","Geht durch alles, auch durch Tresore",1,"hammer",11,2,1800)
it("schlaeger","Baseballschläger","Leise und billig",1,"schlag",1.4,0,60)
it("pistole","Pistole","Zuverlässig",1,gun=G(18,.24,.012,60,"munition",12,1.1),price=300); it("mp","Maschinenpistole","Viele Kugeln, wenig Geduld",1,gun=G(12,.085,.035,50,"munition",30,1.5,auto=True,kick=.008),price=1400)
it("schrotflinte","Schrotflinte","Aus der Nähe unschlagbar",1,gun=G(11,.8,.075,22,"schrot",6,1.8,pel=8,kick=.045),price=1100); it("sturmgewehr","Sturmgewehr","Für ernste Gespräche",1,gun=G(20,.11,.02,80,"munition",30,1.7,auto=True,kick=.011),price=4200)
it("scharfschuetze","Präzisionsgewehr","Ein Schuss reicht",1,gun=G(95,1.1,.001,160,"munition",5,2.0,kick=.06),price=5200); it("raketenwerfer","Raketenwerfer","Türen gehen auch anders auf",1,gun=G(120,1.2,.004,120,"rakete",1,2.2,kick=.07,boom=3.4),price=9000)
it("munition","Munition","Für Pistole, MP und Gewehre",999,price=60,n=60); it("schrot","Schrotpatronen","Für die Schrotflinte",999,price=60,n=24); it("rakete","Rakete","Für den Raketenwerfer",20,price=350,n=1)
it("granate","Granate","Rechtsklick wirft sie",20,price=120,n=2); it("weste","Schutzweste","Rechtsklick zieht sie an",5,price=250); it("verband","Verbandskasten","Rechtsklick heilt dich",10,price=80); it("doener","Döner","Heilt ein bisschen, schmeckt sehr",10,price=8)
it("dietrich","Dietrich","Öffnet abgeschlossene Autos",20,price=20,n=3); it("spraydose","Spraydose","Rechtsklick auf eine Wand: dein Zeichen, neue Follower",20,price=25,n=5)
it("schrott","Schrott","Aus zerlegten Autos und Maschinen"); it("elektronik","Elektronik","Aus Kameras und Automaten"); it("schwarzpulver","Schwarzpulver","Für Dynamit und Munition"); it("tuch","Stoff","Für Westen und Verbände")
it("bargeld","Bargeld"); it("schmuck","Schmuck","Mannis Hehler zahlt gut"); it("goldbarren","Goldbarren","Vier Barren ergeben einen Goldblock"); it("fahne","Deine Fahne","Hiss sie am Mast eines eroberten Hauptquartiers",5)
it("schluessel","Autoschlüssel"); it("beutesack","Beutesack","Bring ihn in deinen Beutetresor",8); it("kaese","Schwarzkäse","Ohne Zollmarke. Gehört ins Warenlager",20); it("trueffel","Trüffelkäse","Edel gereift und sehr verboten",20); it("koffer","Koffer","Gehört jemandem",5)

R = []
def r(out, n, inp, cat="Waffen", bench=True): R.append(dict(out=out, n=n, inp=inp, bench=bench, unlock="", cat=cat))
r("dynamit",3,{"schwarzpulver":2,"holz":1},bench=False); r("munition",40,{"schwarzpulver":1,"schrott":1}); r("schrot",16,{"schwarzpulver":1,"schrott":1}); r("granate",2,{"schwarzpulver":1,"schrott":2}); r("rakete",1,{"schwarzpulver":3,"schrott":2,"elektronik":1})
r("schlaeger",1,{"holz":3},bench=False); r("pistole",1,{"schrott":6}); r("mp",1,{"schrott":14,"elektronik":1}); r("schrotflinte",1,{"schrott":12,"holz":4}); r("sturmgewehr",1,{"schrott":24,"elektronik":3}); r("raketenwerfer",1,{"schrott":30,"elektronik":6})
r("dietrich",3,{"schrott":1},"Ausrüstung",False); r("weste",1,{"tuch":4,"schrott":2},"Ausrüstung"); r("verband",2,{"tuch":2},"Ausrüstung",False); r("spraydose",3,{"schrott":1,"blume":2},"Ausrüstung"); r("vorschlag",1,{"holz":2,"schrott":3},"Ausrüstung",False); r("bohrhammer",1,{"schrott":16,"elektronik":4},"Ausrüstung")
r("werkbank",1,{"holz":6},"Bauen",False); r("holz",4,{"stamm":1},"Bauen",False); r("glas",4,{"sand":3},"Bauen"); r("ziegel",6,{"erde":4},"Bauen"); r("beton",6,{"fels":2,"sand":2},"Bauen",False); r("rampe",1,{"holz":6,"schrott":1},"Bauen",False); r("geruest",8,{"schrott":1},"Bauen",False)
r("neon_pink",2,{"glas":2,"elektronik":1},"Bauen"); r("neon_cyan",2,{"glas":2,"elektronik":1},"Bauen"); r("neon_gelb",2,{"glas":2,"elektronik":1},"Bauen"); r("gold",1,{"goldbarren":4},"Bauen"); r("bunker",4,{"beton":8,"stahl":2},"Bauen"); r("stahl",2,{"schrott":2},"Bauen")
for x in B:
    for t in x["tex"]: assert t in TEX, t
for x in R:
    for k in [x["out"]]+list(x["inp"]): assert any(k==y["key"] for y in B+I), k
json.dump(dict(blocks=B,items=I,recipes=R,tex=NAMES,texp=[TEX[n] for n in NAMES]), open(OUT,"w"), ensure_ascii=False, indent=1)
print(len(B),"Blöcke",len(I),"Items",len(R),"Rezepte",len(NAMES),"Texturen")
