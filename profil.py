# Erzeugt ein Bauprofil: Klassen, die das Spiel nicht benutzt, werden nicht eingebaut
import re,glob,json,sys,xml.etree.ElementTree as ET
src,spiel,ziel=sys.argv[1:4]
erbt={}
for f in glob.glob(src+'/doc/classes/*.xml')+glob.glob(src+'/modules/*/doc_classes/*.xml'):
    r=ET.parse(f).getroot(); erbt[r.get('name')]=r.get('inherits')
def ahnen(c):
    o=[]
    while c: o.append(c); c=erbt.get(c)
    return o
text=''.join(open(f,errors='ignore').read() for e in ('gd','tscn','gdshader','import','tres') for f in glob.glob(spiel+'/scripts/*.'+e)+glob.glob(spiel+'/scenes/*.'+e)+glob.glob(spiel+'/assets/**/*.'+e,recursive=True))
text+=open(spiel+'/project.godot').read()
extra=set('Tween Tweener PropertyTweener CallbackTweener IntervalTweener MethodTweener TextMesh ImmediateMesh MultiMesh MultiMeshInstance3D Texture2DArray ImageTexture AtlasTexture GradientTexture2D CylinderMesh SphereMesh PlaneMesh QuadMesh BoxMesh ScrollBar HScrollBar VScrollBar Label3D StandardMaterial3D'.split())
genutzt=extra|{c for c in erbt if re.search(r'\b'+re.escape(c)+r'\b',text)}
fest=re.compile(r'^(Font|StyleBox|Theme|SystemFont|Image|Texture|CompressedTexture|PlaceholderTexture2D|Shader|Material|Mesh|World|Environment|Sky$|CameraAttributes|PackedScene|SceneState|InputEvent|Viewport|Window|Canvas|Audio(Stream(WAV|OggVorbis|Player|Playback|)|Server|BusLayout|Listener)|OggPacket|GDScript|Script|Resource|Node$|Node2D|Node3D|Control|Container$|Label$|Popup|Gradient|Curve|JSON|VisualInstance|GeometryInstance|Light|Shortcut|LabelSettings|InstancePlaceholder|MissingNode|MissingResource|Translation|Occluder3D|MainLoop|Timer)')
halte=set()
for c in genutzt|{c for c in erbt if fest.match(c)}: halte|=set(ahnen(c))
weg=sorted(c for c in erbt if c not in halte and ({'Node','Resource'}&set(ahnen(c)[1:])) and not c.startswith('Editor'))
json.dump({'disabled_build_options':{},'disabled_classes':weg,'type':'build_profile'},open(ziel,'w'),indent=0)
print(len(erbt),'Klassen, genutzt',len(genutzt),'weg',len(weg)); print(sorted(genutzt)); print(' '.join(weg)[:3000])
