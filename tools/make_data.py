"""Einzige Quelle für Blöcke, Items und Rezepte -> data/game.json"""
import json, os
OUT = os.path.join(os.path.dirname(__file__), "..", "data", "game.json")
B = []
def b(id, key, name, tex, kind="cube", hard=1.0, lvl=0, cls="", drop=None, n=1, light=0, solid=True, opaque=None, snd="stein", info="", climb=False, boxes=None):
    if isinstance(tex, str): tex = [tex]*4
    if len(tex) == 2: tex = [tex[0], tex[1], tex[1], tex[0]]
    if len(tex) == 3: tex = [tex[0], tex[1], tex[2], tex[0]]
    if opaque is None: opaque = kind == "cube"
    B.append(dict(id=id, key=key, name=name, tex=tex, kind=kind, hard=hard, lvl=lvl, cls=cls,
        drop=key if drop is None else drop, n=n, light=light, solid=solid, opaque=opaque, snd=snd, info=info, climb=climb, boxes=boxes or []))
# tex: [oben, seite(x), front(z), unten]
b(1,"fels","Fels","fels",hard=5,lvl=2,info="Braucht den Presslufthammer")
b(2,"grund","Fundament der Welt","grund",hard=-1,info="Hier hat sogar der Konzern aufgegeben")
b(3,"erde","Erde","erde",hard=.7,snd="erde")
b(4,"gras","Bauerwartungsland",["gras","gras_seite","gras_seite","erde"],hard=.8,drop="erde",snd="erde")
b(5,"kies","Kies","kies",hard=.8,snd="erde",info="Zutat für Beton")
b(6,"sand","Sand","sand",hard=.7,snd="erde",info="Zutat für Beton und Glas")
b(7,"lehm","Lehm","lehm",hard=.9,snd="erde",info="Zutat für Beton und Ziegel")
b(8,"asphalt","Asphalt","asphalt",hard=2.2,lvl=0)
b(9,"linie_x","Fahrbahn",["linie_x","asphalt","asphalt","asphalt"],hard=2.2,drop="asphalt")
b(10,"linie_z","Fahrbahn",["linie_z","asphalt","asphalt","asphalt"],hard=2.2,drop="asphalt")
b(11,"gehweg","Gehwegplatte","gehweg",hard=1.6)
b(12,"beton","Beton","beton",hard=4,lvl=1,cls="hammer",info="Trägt alles. Am schnellsten gegossen")
b(13,"frischbeton","Frischbeton","frischbeton",hard=1,drop="",snd="erde",info="Trocknet noch")
b(14,"schalung","Schalung",["schalung_rand","schalung","schalung","schalung_rand"],hard=.35,snd="holz",info="Form für Frischbeton")
b(15,"ziegel","Ziegelmauer","ziegel",hard=2.6,cls="hammer")
b(16,"porenbeton","Porenbeton","porenbeton",hard=1.6,cls="hammer")
b(17,"stahl","Stahlträger","stahl",hard=4.5,lvl=1,cls="hammer",snd="metall",info="Leitet Strom")
b(18,"kranstahl","Krangitter","kranstahl",kind="cut",hard=2.2,cls="hammer",snd="metall",climb=True,info="Zum Hochklettern: Leertaste halten")
b(19,"geruest","Baugerüst",["geruest_oben","geruest","geruest","geruest_oben"],kind="cut",hard=.5,snd="metall",climb=True,info="Zum Hochklettern: Leertaste halten")
b(20,"glas","Fensterglas","glas",kind="blend",hard=.5,snd="glas",info="Lässt Licht durch")
b(21,"wellblech","Wellblech","wellblech",hard=1.4,snd="metall")
for i,(k,n) in enumerate([("rot","Roter"),("blau","Blauer"),("gelb","Gelber"),("gruen","Grüner")]):
    b(22+i,"cont_"+k,n+" Container",["cont_dach_"+k,"cont_"+k],hard=1.6,snd="metall")
b(26,"daemmung","Dämmplatte","daemmung",hard=.5,snd="erde",info="Hält warm und dämpft Krach")
b(27,"bretter","Schalbretter","bretter",hard=1,snd="holz")
b(28,"stamm","Baumstamm",["stamm_oben","stamm"],hard=1.4,snd="holz",info="Ergibt Schalbretter")
b(29,"laub","Laub","laub",kind="cut",hard=.3,snd="erde")
b(30,"schrott","Altmetall-Nest","schrott",hard=1.8,drop="altmetall",n=2,snd="metall",info="Steckt überall im Boden")
b(31,"kabelsalat","Kabelsalat","kabelsalat",hard=1.6,drop="kupferdraht",n=2,snd="erde",info="Kupfer aus vergessenen Leitungen")
b(32,"quarz","Quarzader","quarz",hard=3.5,lvl=1,cls="hammer",info="Für Solarzellen",drop="quarzsplitter",n=2)
b(33,"rohr","Leitungsrohr","rohr",hard=1.4,snd="metall",drop="altmetall")
b(34,"fliese","Fliesen","fliese",hard=1.4,cls="hammer")
b(35,"absperrung","Absperrbake","absperrung",kind="model",hard=.4,snd="holz",boxes=[[0,9,6,16,15,10],[1,0,6,4,9,10],[12,0,6,15,9,10]])
b(36,"dachziegel","Dachziegel","dachziegel",hard=1.4,cls="hammer")
b(37,"putz","Putz weiß","putz",hard=1.6,cls="hammer")
b(38,"putz_gelb","Putz sonnengelb","putz_gelb",hard=1.6,cls="hammer")
b(39,"putz_blau","Putz himmelblau","putz_blau",hard=1.6,cls="hammer")
b(40,"kuehlschrank","Kühlschrank",["weissblech","weissblech","kuehlschrank"],hard=2.4,cls="schrauber",drop="",snd="metall",info="Zerlegen bringt Motor und Baupläne")
b(41,"waschmaschine","Waschmaschine",["weissblech","weissblech","waschmaschine"],hard=2.4,cls="schrauber",drop="",snd="metall",info="Zerlegen bringt Motor und Baupläne")
b(42,"automat","Kaffeeautomat",["dunkelblech","dunkelblech","automat"],hard=2.4,cls="schrauber",drop="",light=7,snd="metall",info="Zerlegen bringt Platine und Baupläne")
b(43,"schaltschrank","Schaltschrank",["graublech","graublech","schaltschrank"],hard=2.4,cls="schrauber",drop="",snd="metall",info="Zerlegen bringt Platine und Baupläne")
b(44,"kiste","Werkzeugkiste",["kiste_oben","kiste"],hard=1.2,drop="",snd="holz",info="Rechtsklick öffnet sie")
b(45,"generator","Stromgenerator",["generator_oben","generator"],hard=1.2,snd="metall",info="Rechtsklick mit Benzin füllt nach. Versorgt 12 Geräte")
b(46,"solar","Solarpanel",["solar","graublech","graublech","graublech"],hard=1,snd="glas",info="Versorgt tagsüber 4 Geräte, braucht freien Himmel")
b(47,"kabel","Stromkabel","kabel",kind="kabel",hard=.15,solid=False,snd="erde",info="Verbindet sich mit allem, was Strom führt")
b(48,"strahler","Baustrahler",["strahler_oben","strahler"],hard=.5,snd="glas",info="Hält Bodenmaschinen fern, braucht Strom")
b(49,"strahler_an","Baustrahler",["strahler_oben","strahler_an"],hard=.5,drop="strahler",light=15,snd="glas")
b(50,"schalter","Schalter",["graublech","schalter"],hard=.5,snd="metall",info="Rechtsklick oder per Handy")
b(51,"schalter_an","Schalter",["graublech","schalter_an"],hard=.5,drop="schalter",snd="metall")
b(52,"tor","Schiebetor","tor",hard=1.2,snd="metall",info="Öffnet sich mit Strom")
b(53,"tor_auf","Schiebetor","tor",kind="model",hard=1.2,drop="tor",solid=False,snd="metall",boxes=[[0,14,6,16,16,10]])
b(54,"sensor","Bewegungsmelder",["graublech","sensor"],hard=.5,snd="metall",info="Leitet Strom, sobald sich jemand nähert")
b(55,"werkbank","Werkbank",["werkbank_oben","werkbank"],hard=1.2,snd="holz",info="Schaltet große Baupläne frei, wenn du daneben stehst")
b(56,"wasser","Wasser","wasser",kind="blend",hard=-1,solid=False,drop="",snd="wasser")
b(57,"richtkranz","Richtkranz","richtkranz",kind="cut",hard=.4,solid=False,snd="erde",info="Hoch oben aufhängen: Richtfest!")
b(58,"bewehrung","Bewehrungsstahl","bewehrung",kind="cross",hard=.8,solid=False,drop="altmetall",snd="metall")
b(59,"notlicht","Notleuchte","notlicht",hard=.6,light=13,snd="glas",info="Leuchtet seit Jahren ohne Strom. Frag nicht")
b(60,"gleis","Gleis",["gleis","kies","kies","kies"],hard=1.8,snd="metall",drop="altmetall",n=2)
b(61,"bunker","Bunkerbeton","bunker",hard=7,lvl=2,cls="hammer")
b(62,"server","Vergessener Server",["dunkelblech","dunkelblech","server"],hard=2.4,cls="schrauber",drop="",light=6,snd="metall",info="Rechnet immer noch die Bilanz des Konzerns")
b(63,"unkraut","Unkraut","unkraut",kind="cross",hard=.1,solid=False,drop="",snd="erde")
b(64,"blume","Baulückenblume","blume",kind="cross",hard=.1,solid=False,snd="erde",info="War schon vor dem Konzern da")
b(65,"schild","Bauschild",["bretter","bretter","schild"],hard=.8,snd="holz",info="Fertigstellung: demnächst")
b(66,"teppich","Holzdielen","dielen",hard=1.1,snd="holz")

b(67,"laterne","Straßenlaterne",["dunkelblech","laterne"],hard=1.2,drop="strahler",snd="glas",info="Wartet auf das Umspannwerk")
b(68,"laterne_an","Straßenlaterne",["dunkelblech","laterne_an"],hard=1.2,drop="strahler",light=14,snd="glas")
b(69,"pfosten","Laternenmast","mast",kind="model",hard=1,drop="altmetall",snd="metall",boxes=[[6,0,6,10,16,10]])
b(70,"bett","Feldbett",["bett_oben","bett"],hard=.8,snd="holz",info="Nachts per Rechtsklick bis zum Morgen schlafen")

b(71,"kamera","Überwachungskamera",["graublech","kamera"],hard=.8,drop="platine",snd="metall",info="Sieht 14 Meter weit. Kaputt sieht sie nichts mehr")
b(72,"geldkoffer","Geldkoffer",["koffer_oben","koffer"],hard=1.0,drop="beute",n=1,snd="metall",info="Der Lohn, den der Konzern nie ausgezahlt hat")
b(73,"spind","Kleiderspind",["dunkelblech","spind"],hard=1.2,snd="metall",info="Rechtsklick: umziehen")
b(74,"marmor","Marmor","marmor",hard=3,cls="hammer")
b(75,"tresen","Tresen",["dielen","tresen"],hard=1.2,snd="holz")

I = []
def it(key, name, info="", stack=99, tool=None, speed=1.0, lvl=0):
    I.append(dict(id=256+len(I), key=key, name=name, info=info, stack=stack, tool=tool, speed=speed, lvl=lvl))
it("hammer","Hammer","Schlägt Beton, Stahl und Ziegel ab",1,"hammer",3.2,1)
it("schrauber","Akkuschrauber","Zerlegt Geräte blitzschnell und ohne Verlust",1,"schrauber",4.5,1)
it("presslufthammer","Presslufthammer","Frisst sich durch Fels und Bunker",1,"hammer",9.0,2)
it("scanner","Fertigteil-Scanner","Zwei Ecken markieren, dann den Bau als Modul setzen",1,"scanner")
it("betonsack","Fertigbeton","Rechtsklick in eine Schalung: gießt bis zu 8 Blöcke")
it("hackmodul","Hackmodul","Rechtsklick auf eine Baumaschine: arbeitet dann für dich")
it("altmetall","Altmetall","Rohstoff für alles aus Metall")
it("schrauben","Schrauben","Hält die Welt zusammen")
it("kupferdraht","Kupferdraht","Für Kabel und Elektrik")
it("blech","Blech","Für Gehäuse und Maschinen")
it("quarzsplitter","Quarzsplitter","Für Solarzellen")
it("motor","Elektromotor","Aus Kühlschrank, Waschmaschine oder Bagger")
it("platine","Platine","Aus Automaten, Schaltschränken und Drohnen")
it("benzin","Benzinkanister","Drei Minuten Generatorstrom")
it("ravioli","Dosenravioli","Heilt 4 Helme. Kalt am besten")
it("kaffee","Baustellenkaffee","Heilt 2 Helme und macht 30 Sekunden schnell")

it("schluessel_rot","Roter Autoschlüssel","Öffnet und startet jeden roten Wagen",1)
it("schluessel_blau","Blauer Autoschlüssel","Öffnet und startet jeden blauen Wagen",1)
it("schluessel_gelb","Gelber Autoschlüssel","Öffnet und startet jeden gelben Wagen",1)
it("schluessel_gruen","Grüner Autoschlüssel","Öffnet und startet jeden grünen Wagen",1)

it("dietrich","Dietrich","Rechtsklick auf ein abgeschlossenes Auto. Hält, bis er abbricht")
it("beute","Lohngelder","Gehört den Leuten hier. Bring es zu Rita")

R = []
def r(out, n, inp, bench=False, unlock="", cat="Bauen"):
    R.append(dict(out=out, n=n, inp=inp, bench=bench, unlock=unlock, cat=cat))
r("bretter",4,{"stamm":1}); r("schrauben",4,{"altmetall":1},cat="Teile")
r("werkbank",1,{"bretter":4,"schrauben":4},cat="Werkzeug")
r("hammer",1,{"bretter":2,"altmetall":2},cat="Werkzeug")
r("schalung",6,{"bretter":3,"schrauben":1}); r("geruest",8,{"altmetall":1,"bretter":1})
r("dietrich",3,{"altmetall":1},cat="Werkzeug")
r("spind",1,{"blech":3},True)
r("kabel",6,{"kupferdraht":1},cat="Strom"); r("absperrung",2,{"bretter":1})
r("betonsack",2,{"kies":3,"sand":2,"lehm":1},True); r("blech",3,{"altmetall":2},True,cat="Teile")
r("glas",3,{"sand":3},True); r("ziegel",6,{"lehm":3},True); r("porenbeton",6,{"kies":1,"sand":2,"lehm":1},True)
r("dachziegel",6,{"lehm":3},True); r("putz",4,{"sand":2,"lehm":1},True); r("putz_gelb",4,{"putz":4,"blume":1},True); r("putz_blau",4,{"putz":4,"quarzsplitter":1},True)
r("fliese",6,{"lehm":2,"sand":1},True); r("teppich",4,{"bretter":3},True); r("daemmung",4,{"laub":3},True)
r("stahl",2,{"altmetall":3},True); r("wellblech",6,{"blech":2},True)
r("strahler",2,{"glas":1,"blech":1,"kupferdraht":2},True,cat="Strom"); r("schalter",1,{"blech":1,"kupferdraht":1},True,cat="Strom")
r("generator",1,{"motor":1,"blech":4,"kupferdraht":4},True,"waschmaschine","Strom")
r("solar",1,{"quarzsplitter":3,"platine":1,"blech":2},True,"automat","Strom")
r("sensor",1,{"platine":1,"blech":1},True,"schaltschrank","Strom")
r("tor",2,{"blech":3,"motor":1},True,"kuehlschrank","Strom")
r("schrauber",1,{"motor":1,"blech":2,"schrauben":4},True,cat="Werkzeug")
r("presslufthammer",1,{"motor":2,"blech":5,"schrauben":8},True,"waschmaschine","Werkzeug")
r("scanner",1,{"platine":2,"glas":1,"blech":2},True,"schaltschrank","Werkzeug")
r("hackmodul",2,{"platine":1,"kupferdraht":2},True,"automat","Werkzeug")
r("richtkranz",1,{"laub":6,"bretter":2,"blume":2},cat="Bauen")
DEV = {
 "kuehlschrank":{"motor":1,"blech":2,"ravioli":2},"waschmaschine":{"motor":1,"blech":3,"schrauben":4},
 "automat":{"platine":1,"glas":2,"kaffee":3},"schaltschrank":{"platine":2,"kupferdraht":5},"server":{"platine":4,"kupferdraht":6,"blech":2}}
tex = []
for x in B:
    for t in x["tex"]:
        if t not in tex: tex.append(t)
SRC = {"stamm":"Bäume abbauen","bretter":"Aus Baumstämmen","altmetall":"Metallnester im Boden, Rohre unter der Straße","schrauben":"Aus Altmetall","kupferdraht":"Kabelsalat im Boden","blech":"An der Werkbank aus Altmetall",
 "sand":"Heller Haufen neben deinem Container","kies":"Grauer Haufen neben deinem Container","lehm":"Rotbrauner Haufen hinter deinem Container","glas":"An der Werkbank aus Sand","beton":"Fertigbeton mischen, ein Sack zählt wie 8 Beton",
 "betonsack":"An der Werkbank aus Kies, Sand und Lehm","stahl":"An der Werkbank aus Altmetall oder mit dem Hammer aus Hallen","motor":"Kühlschrank oder Waschmaschine zerlegen","platine":"Kaffeeautomat oder Schaltschrank zerlegen",
 "strahler":"An der Werkbank aus Glas, Blech und Draht","richtkranz":"Aus Laub, Brettern und Blumen","laub":"Baumkronen abbauen","blume":"Wächst auf den Wiesen","hackmodul":"An der Werkbank aus Platine und Draht","quarzsplitter":"Quarzadern tief im Fels","benzin":"In Werkzeugkisten oder bei Manni","dietrich":"Aus Altmetall oder bei Manni","beute":"Im Tresor der Konzernbank","schluessel_rot":"In deiner Werkzeugkiste","schluessel_blau":"Leute helfen","schluessel_gelb":"Leute helfen","schluessel_gruen":"Leute helfen"}
for x in B+I: x["src"]=SRC.get(x["key"],"")
json.dump(dict(blocks=B,items=I,recipes=R,devices=DEV,tex=tex), open(OUT,"w"), ensure_ascii=False, indent=1)
print(len(B),"Blöcke",len(I),"Items",len(R),"Rezepte",len(tex),"Texturen")
