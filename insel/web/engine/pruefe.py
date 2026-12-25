# Benutzt das Spiel eine Godot-Klasse, die in der schlanken Engine fehlt?
import re,json,glob,os,sys
h=os.path.dirname(os.path.abspath(__file__)); s=h+'/../..'
t=''.join(re.sub(r'#.*|"[^"\n]*"','',open(f).read()) for f in glob.glob(s+'/scripts/*.gd'))+''.join(open(f).read() for f in glob.glob(s+'/scenes/*.tscn'))
f=[c for c in json.load(open(h+'/profil.gdbuild'))['disabled_classes'] if re.search(r'\b'+c+r'\b',t)]
if f: print('Fehlt in der schlanken Engine:',f,'- Zweig „engine“ neu bauen, siehe README dort'); sys.exit(1)
