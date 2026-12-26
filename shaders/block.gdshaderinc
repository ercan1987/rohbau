#include "common.gdshaderinc"
// Gemeinsamer Kern aller Blockflächen: Textur in Weltmaßen, Relief, Spiegelung, Nachtfenster
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray rel : filter_linear_mipmap, repeat_enable;
uniform vec4 par[128];      // 1/Meter, Glanz, Leuchtart, Relief
uniform float fein = 1.0;   // 0 = ohne Relief und Spiegelung (Sparstufe)
varying vec3 wp;
varying vec3 wn;
varying flat float layer;
varying vec3 vc;
vec2 flaeche(vec3 p, vec3 n) { vec3 a = abs(n); return a.y > 0.5 ? p.xz : (a.x > 0.5 ? vec2(-p.z * sign(n.x), -p.y) : vec2(p.x * sign(n.z), -p.y)); }
