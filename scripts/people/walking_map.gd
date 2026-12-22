class_name WalkingMap extends RefCounted
## Where people may walk, and the ways from place to place. Both come from tools/routes.gd.

# squares of a quarter of a metre: 0 no, 1 tight, 2 comfortable, 3 crossing; and the number of the crossing
var ok: PackedByteArray
var zeb: PackedByteArray
var gw := 0            # how many squares across and down
var gh := 0
var gs := 0.25         # metres each
var gx := 0.0          # the corner of the first one
var gz := 0.0

func load_city() -> void:
	var g: Dictionary = Game.data.grid
	gw = int(g.W); gh = int(g.H); gs = g.S; gx = g.X0; gz = g.Z0
	var raw := FileAccess.get_file_as_bytes("res://data/%s_walk.bin" % Game.files())
	ok = raw.slice(0, gw * gh)
	zeb = raw.slice(gw * gh)
	var gone: Array = Game.data.get("cells", [])      # crossings the test city does without
	for i in range(0, gone.size(), 2):
		for k in int(gone[i + 1]):
			ok[int(gone[i]) + k] = 0
			zeb[int(gone[i]) + k] = 0

## The number of the square at this spot, -1 outside the map.
func cell(x: float, z: float) -> int:
	var i := floori((x - gx) / gs)
	var j := floori((z - gz) / gs)
	return -1 if i < 0 or j < 0 or i >= gw or j >= gh else j * gw + i

## The number of the crossing at this spot, 0 if there is none.
func zebra(x: float, z: float) -> int:
	var c := cell(x, z)
	return 0 if c < 0 else zeb[c]

## Pavement with some room around it?
func stands(x: float, z: float) -> bool:
	for v in [Vector2.ZERO, Vector2(gs, 0), Vector2(-gs, 0), Vector2(0, gs), Vector2(0, -gs)]:
		var c := cell(x + v.x, z + v.y)
		if c < 0 or ok[c] < 1 or ok[c] > 2: return false
	return true

## Can one walk straight from a to b?
func clear(a: Vector2, b: Vector2) -> bool:
	if cell(a.x, a.y) < 0 or cell(b.x, b.y) < 0: return false
	var n := maxi(1, ceili(a.distance_to(b) / 0.1))
	var x := (a.x - gx) / gs
	var z := (a.y - gz) / gs
	var dx := (b.x - a.x) / gs / n
	var dz := (b.y - a.y) / gs / n
	for i in n + 1:
		if ok[int(z + dz * i) * gw + int(x + dx * i)] < 1: return false
	return true

## A way as it is in the data, ready to walk on.
func points(a: Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for p in a: out.append(Vector4(p[0], p[1], p[2], p[3] if p.size() > 3 else 0.0))
	return out

## The way from one place to another, by their names in the list of ways; empty when there is none.
func way(a: String, b: String) -> PackedVector4Array:
	var ways: Dictionary = Game.data.ways
	if ways.has(a + ">" + b): return line(ways[a + ">" + b].pick_random())
	if ways.has(b + ">" + a): return reversed(line(ways[b + ">" + a].pick_random()))
	return PackedVector4Array()

func line(a: Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for i in range(0, a.size(), 2): out.append(Vector4(a[i], 0.12, a[i + 1], 0))
	return out

func reversed(a: PackedVector4Array) -> PackedVector4Array:
	var b := a.duplicate()
	b.reverse()
	return b
