class_name Plot
extends RefCounted
## Ein Grundstück: 32x32 Säulen, 96 hoch. Index = (x*32+z)*96+y
const S := 32
const H := 96
var key: Vector2i
var blocks := PackedByteArray()
var sky := PackedByteArray()
var blk := PackedByteArray()
var top := PackedByteArray()   # höchster lichtdichter Block je Säule
var ht := PackedByteArray()    # höchster Block überhaupt je Säule
var low := 40                  # tiefste nicht volle Stelle
var lamps := PackedInt32Array()
