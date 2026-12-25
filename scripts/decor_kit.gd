class_name DecorKit extends RefCounted
## Builds one mesh out of small shapes, in the look of the models (tools/web/js/kit.js does the same for those): flat faces, a colour for
## each, windows and awnings as painted rectangles (shaders/panes.gdshaderinc). For what is put up while the game runs, see decor_rome.gd.

const SHUTTERS := 2
const BOARDS := 12
const ROUND := 6                       # sides of what is round, if nothing else is said
const SKIN := ["#e8b48c", "#c98d62", "#8d5a3c", "#f0c4a0"]
const HAIR := ["#3a2a20", "#6b4226", "#c98f3e", "#1f1a1c", "#9a4a2a"]
const LEAF := ["#4f8f3a", "#3f7d34", "#6aa542"]

var at := Transform3D()                # where the next shape goes
var glow := 0.0                        # UV.y in lowpoly.gdshaderinc: below -1 it shines at night, 0.2 to 0.3 always and brightest at night
var sway := 0.0                        # UV.x: metres it moves in the wind, below 0 it is water
var bulbs: Array[Vector3] = []         # where a light needs a glow around it after dark
var rng := RandomNumberGenerator.new()
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()

func _init(from := 7) -> void: rng.seed = from

func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func pick(all: Array) -> Variant: return all[rng.randi() % all.size()]

## Does something in a frame of its own: moved to p, turned by ry, made larger or smaller.
func inside(p: Vector3, ry: float, what: Callable, size := 1.0) -> void:
	var was := at
	at = at * Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * size), p)
	what.call()
	at = was

func lit(much: float, what: Callable) -> void:
	var was := glow
	glow = much
	what.call()
	glow = was

func wave(much: float, what: Callable) -> void:
	var was := sway
	sway = much
	what.call()
	sway = was

## A light with a glow around it after dark (decor_rome.gd hands them to scripts/night.gd)
func mark(p: Vector3) -> void: bulbs.append(at * p)

func _shade(color: String) -> Color:
	var c := Color(color)
	var j := 1.0 + rng.randf_range(-0.035, 0.035)
	return Color(minf(c.r * j, 1), minf(c.g * j, 1), minf(c.b * j, 1))

## A flat face with any number of corners that looks the way of `out`
func face(pts: Array, color: String, out: Vector3) -> void: _face(pts, _shade(color), out)

func _face(pts: Array, c: Color, out: Vector3, tags: Array = []) -> void:
	var p: Array = pts.map(func(q): return at * (q as Vector3))
	var n: Vector3 = ((p[2] - p[0]) as Vector3).cross(p[1] - p[0]).normalized()
	var turned := n.dot(at.basis * out) < 0
	if turned: n = -n
	for i in range(1, p.size() - 1):
		for k: int in ([0, i + 1, i] if turned else [0, i, i + 1]):
			_v.append(p[k])
			_n.append(n)
			_c.append(c)
			_uv.append(Vector2(sway, glow))
			_uv2.append(tags[k] if tags else Vector2.ZERO)

## Both sides of a thin thing
func cloth(pts: Array, color: String) -> void:
	var c := _shade(color)
	var n: Vector3 = (pts[2] - pts[0]).cross(pts[1] - pts[0])
	_face(pts, c, n)
	_face(pts, c, -n)

func box(c: Vector3, size: Vector3, color: String) -> void:
	var s := _shade(color)
	var h := size / 2
	for axis in 3:
		for side: float in [-1, 1]:
			if axis == 1 and side < 0 and c.y - h.y < 0.02: continue      # its bottom stands on something
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var w := Vector3.ZERO
			w[(axis + 2) % 3] = h[(axis + 2) % 3]
			var m := c + n * h
			_face([m - u - w, m + u - w, m + u + w, m - u + w], s, n)

## Standing on y, r below and top above. Its bottom is left out.
func tube(p: Vector3, r: float, top: float, high: float, color: String, sides := ROUND, turned := 0.0) -> void:
	var s := _shade(color)
	var ring := func(i: int, q: float, y: float) -> Vector3: return p + Vector3(cos(TAU * i / sides + turned) * q, y, sin(TAU * i / sides + turned) * q)
	for i in sides:
		var a: Vector3 = ring.call(i, r, 0)
		var b: Vector3 = ring.call(i + 1, r, 0)
		var out := (a + b) / 2 - p
		out.y = (r - top) / maxf(high, 0.01) * out.length()
		if top < 0.001: _face([a, b, p + Vector3.UP * high], s, out)
		else: _face([a, b, ring.call(i + 1, top, high), ring.call(i, top, high)], s, out)
	if top > 0.02: _face(range(sides).map(func(i): return ring.call(i, top, high)), s, Vector3.UP)

func beam(a: Vector3, b: Vector3, r: float, color: String, end := -1.0, sides := 4) -> void:
	var s := _shade(color)
	var way := (b - a).normalized()
	var u := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP).normalized()
	var w := way.cross(u)
	var to := r if end < 0 else end
	var dir := func(i: int) -> Vector3: return u * cos(TAU * (i + 0.5) / sides) + w * sin(TAU * (i + 0.5) / sides)
	for i in sides: _face([a + dir.call(i) * r, a + dir.call(i + 1) * r, b + dir.call(i + 1) * to, b + dir.call(i) * to], s, dir.call(i) + dir.call(i + 1))
	for q: Array in [[a, r, -way], [b, to, way]]: if q[1] > 0.02: _face(range(sides).map(func(i): return q[0] + dir.call(i) * q[1]), s, q[2])

const _T := 0.5257311
const _K := 0.8506508
const CORNERS := [Vector3(-_T, _K, 0), Vector3(_T, _K, 0), Vector3(-_T, -_K, 0), Vector3(_T, -_K, 0), Vector3(0, -_T, _K), Vector3(0, _T, _K),
	Vector3(0, -_T, -_K), Vector3(0, _T, -_K), Vector3(_K, 0, -_T), Vector3(_K, 0, _T), Vector3(-_K, 0, -_T), Vector3(-_K, 0, _T)]
const SIDES := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
	[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]

## A ball of twenty faces, turned at random
func ball(p: Vector3, r: Vector3, color: String, still := false) -> void:
	var s := _shade(color)
	var b := Basis() if still else Basis(Vector3.UP, rng.randf() * TAU)
	for q: Array in SIDES:
		var pts := q.map(func(i): return p + b * (CORNERS[i] as Vector3) * r)
		_face(pts, s, (pts[0] + pts[1] + pts[2]) / 3 - p)

## A small light, eight faces
func bulb(p: Vector3, r: float, color := "#ffe2a0", much := 0.29) -> void:
	lit(much, func():
		var s := Color(color)
		for x: float in [-1, 1]: for y: float in [-1, 1]: for z: float in [-1, 1]:
			_face([p + Vector3(x * r, 0, 0), p + Vector3(0, y * r * 1.25, 0), p + Vector3(0, 0, z * r)], s, Vector3(x, y, z)))

## A rectangle the shader paints: u and w = half of it to the right and upwards
func pane(kind: int, m: Vector3, u: Vector3, w: Vector3, color: String, out: Vector3) -> void:
	var a := (at.basis * u).length()
	var b := (at.basis * w).length()
	var t := 32.0 * kind
	_face([m - u - w, m + u - w, m + u + w, m - u + w], _shade(color), out, [Vector2(-a, t - b), Vector2(a, t - b), Vector2(a, t + b), Vector2(-a, t + b)])

## Thin iron bars from a to b with a rail on top
func railing(a: Vector3, b: Vector3, high: float, color: String) -> void:
	var n := maxi(2, roundi(a.distance_to(b) / 0.24))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		beam(p, p + Vector3.UP * high, 0.016, "#33413f", -1, 3)
	beam(a + Vector3.UP * 0.07, b + Vector3.UP * 0.07, 0.018, "#33413f", -1, 3)
	beam(a + Vector3.UP * high, b + Vector3.UP * high, 0.05, color)

## Bulbs on a wire that sags; every so many of them glow after dark
func string(a: Vector3, b: Vector3, n: int, sag: float, colors := ["#ffe2a0"], r := 0.065, marks := 3) -> void:
	var p := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3.UP * sag * 4 * t * (1 - t)
	for i in n: beam(p.call(float(i) / n), p.call(float(i + 1) / n), 0.014, "#3b3630", -1, 3)
	for i in range(1, n):
		var q: Vector3 = p.call(float(i) / n) - Vector3.UP * (r + 0.02)
		bulb(q, r, colors[i % colors.size()])
		if marks and i % marks == marks / 2 + 1: mark(q)

# ---- what stands about ----
func table(p: Vector3, r := 0.34, high := 0.52, top := "#f7efe0") -> void:
	tube(p, 0.16, 0.05, 0.05, "#3f4252")
	tube(p, 0.035, 0.035, high, "#3f4252", 4)
	tube(p + Vector3.UP * high, r, r, 0.05, top, 8)

func stool(p: Vector3, high := 0.5, color := "#8a5a34") -> void:
	for i in 3: beam(p + Vector3(cos(TAU * i / 3) * 0.14, 0, sin(TAU * i / 3) * 0.14), p + Vector3(cos(TAU * i / 3) * 0.06, high, sin(TAU * i / 3) * 0.06), 0.02, "#3f4252", -1, 3)
	tube(p + Vector3.UP * high, 0.15, 0.15, 0.06, color)

func chair(p: Vector3, ry: float, color := "#8a5a34") -> void:
	inside(p, ry, func():
		for x: float in [-0.15, 0.15]:
			beam(Vector3(x, 0, 0.15), Vector3(x, 0.32, 0.13), 0.022, color)
			beam(Vector3(x, 0, -0.19), Vector3(x, 0.72, -0.17), 0.022, color)
		box(Vector3(0, 0.34, 0), Vector3(0.38, 0.05, 0.36), color)
		box(Vector3(0, 0.62, -0.17), Vector3(0.36, 0.16, 0.035), color))

## Orange with ice in it, as everybody drinks it here
func spritz(p: Vector3) -> void:
	tube(p, 0.03, 0.045, 0.1, "#ff8a2a", 5)
	beam(p + Vector3(0, 0.08, 0), p + Vector3(0.04, 0.17, 0), 0.008, "#f4f1ea", -1, 3)

func bottles(from: Vector3, to: Vector3, n: int) -> void:
	for i in n:
		var p := from.lerp(to, (i + 0.5) / n)
		var c: String = pick(["#2f7a4a", "#c8452f", "#e0a83a", "#3a6fae", "#f4f1ea", "#8a3a5a", "#ff8a2a"])
		var h := rng.randf_range(0.15, 0.21)
		tube(p, 0.04, 0.04, h, c, 5)
		tube(p + Vector3.UP * h, 0.035, 0.016, 0.08, c, 4)

## An umbrella with stripes and a border that hangs down
func parasol(p: Vector3, r: float, high: float, one: String, two: String, sides := 8) -> void:
	beam(p, p + Vector3.UP * (high + 0.05), 0.028, "#f4efe4")
	canopy(p + Vector3.UP * high, r, r * 0.36, one, two, sides)

## Only its cover; p = the tip
func canopy(p: Vector3, r: float, deep: float, one: String, two: String, sides := 8, border := 0.12) -> void:
	var ring := func(i: int, q: float, y: float) -> Vector3: return p + Vector3(cos(TAU * i / sides) * q, y, sin(TAU * i / sides) * q)
	for i in sides:
		var c := one if i % 2 == 0 else two
		var out: Vector3 = ring.call(i, 1, 0) + ring.call(i + 1, 1, 0) - p * 2 + Vector3.UP * 3
		var a: Vector3 = ring.call(i, r * 0.55, -deep * 0.45)
		var b: Vector3 = ring.call(i + 1, r * 0.55, -deep * 0.45)
		var e: Vector3 = ring.call(i, r, -deep)
		var f: Vector3 = ring.call(i + 1, r, -deep)
		face([p, a, b], c, out)
		face([a, b, f, e], c, out)
		face([p - Vector3.UP * 0.03, e, f], two, Vector3.DOWN)
		if border > 0: cloth([e, f, f - Vector3.UP * border, (e + f) / 2 - Vector3.UP * border * 1.6, e - Vector3.UP * border], c)

## Leaves, and flowers in them
func bush(p: Vector3, r: float, flowers: Array = [], n := 4) -> void:
	wave(0.008, func():
		ball(p, Vector3(r, r * 0.85, r), pick(LEAF))
		for i in n if flowers else 0:
			var a := TAU * i / n + rng.randf()
			ball(p + Vector3(cos(a) * r * 0.7, r * rng.randf_range(0.2, 0.75), sin(a) * r * 0.7), Vector3.ONE * r * rng.randf_range(0.28, 0.42), pick(flowers)))

func pot(p: Vector3, size: float, flowers: Array = [], clay := "#c9673f") -> void:
	tube(p, 0.13 * size, 0.18 * size, 0.28 * size, clay)
	bush(p + Vector3.UP * 0.44 * size, 0.27 * size, flowers)

func palm(p: Vector3, high: float) -> void:
	tube(p, 0.2, 0.26, 0.34, "#f4efe4", 6)
	var top := p + Vector3(0.1, high, 0.04)
	var mid := p + Vector3(0.0, high * 0.55, 0)
	beam(p + Vector3.UP * 0.3, mid, 0.075, "#8f6a43", 0.06, 5)
	beam(mid, top, 0.06, "#9a7349", 0.05, 5)
	wave(0.02, func():
		for i in 8:
			var a := TAU * i / 8 + 0.3
			var way := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-way.z, 0, way.x) * 0.13
			var l := rng.randf_range(0.6, 0.78)
			var knee := top + way * l * 0.55 + Vector3.UP * 0.2
			var tip := top + way * l * 1.15 - Vector3.UP * 0.22
			var c: String = LEAF[i % 3]
			cloth([top, knee + side, knee - side], c)
			cloth([knee + side, tip, knee - side], c))
	for i in 3: ball(top + Vector3(cos(i * 2.1) * 0.08, -0.06, sin(i * 2.1) * 0.08), Vector3.ONE * 0.06, "#c98f3e")

## A trough of earthenware or wood with flowers spilling over it, from a to b
func trough(a: Vector3, b: Vector3, flowers: Array, color := "#b0603e", wide := 0.24) -> void:
	var l := a.distance_to(b)
	inside((a + b) / 2, atan2(-(b - a).z, (b - a).x), func():
		box(Vector3(0, 0.1, 0), Vector3(l, 0.2, wide), color)
		var n := maxi(2, roundi(l / 0.34))
		for i in n: bush(Vector3((float(i) + 0.5) / n * l - l / 2, 0.26, rng.randf_range(-0.03, 0.03)), wide * rng.randf_range(0.72, 0.92), flowers, 3))

## Somebody who enjoys it. do: "stand", "sit" (on a seat 0.36 high) or "lie" (on a lounger); drink: a glass in the hand
func person(p: Vector3, ry: float, do := "stand", drink := false, shirt := "", high := 0.36) -> void:
	if shirt == "": shirt = pick(["#e0527a", "#f4f1ea", "#2f8fae", "#ffb01f", "#4f9a6a", "#c8452f", "#7a5aa8", "#46566e"])
	var skin: String = pick(SKIN)
	var hair: String = pick(HAIR)
	var legs: String = pick(["#46566e", "#e9dcc0", "#6b4a35", "#2f3a52"])
	inside(p, ry, func():
		if do == "lie":
			at = at * Transform3D(Basis(), Vector3(0, 0.27, 0))
			for x: float in [-0.08, 0.08]: beam(Vector3(x, 0.05, 0.05), Vector3(x, 0.03, 0.62), 0.065, skin, 0.05)
			box(Vector3(0, 0.06, 0.0), Vector3(0.32, 0.16, 0.22), shirt)
			beam(Vector3(0, 0.06, -0.08), Vector3(0, 0.26, -0.4), 0.17, skin, 0.16)
			_head(Vector3(0, 0.42, -0.52), skin, hair)
			return
		var hip := 0.44 if do == "stand" else high + 0.06
		for x: float in [-0.09, 0.09]:
			if do == "stand": beam(Vector3(x, 0, 0), Vector3(x, 0.46, 0), 0.085, legs)
			else:
				beam(Vector3(x, hip, 0), Vector3(x, hip, 0.28), 0.085, legs)
				beam(Vector3(x, hip, 0.27), Vector3(x, hip - high, 0.3), 0.07, legs, 0.06)
		beam(Vector3(0, hip - 0.04, 0), Vector3(0, hip + 0.42, 0), 0.24, shirt, 0.19, 6)
		for x: float in [-1, 1]:
			var shoulder := Vector3(x * 0.2, hip + 0.36, 0)
			var hand := Vector3(x * 0.2, hip + 0.3, 0.32) if drink and x > 0 else Vector3(x * 0.27, hip + 0.02, 0.08)
			beam(shoulder, hand, 0.06, shirt, 0.05)
			ball(hand, Vector3.ONE * 0.055, skin)
			if drink and x > 0: spritz(hand + Vector3(0, 0.02, 0.03))
		_head(Vector3(0, hip + 0.61, 0), skin, hair))

func _head(p: Vector3, skin: String, hair: String) -> void:
	ball(p, Vector3(0.19, 0.2, 0.19), skin, true)
	match rng.randi() % 3:
		0:                      # a straw hat
			tube(p + Vector3.UP * 0.09, 0.33, 0.31, 0.03, "#f0d9a0", 8)
			tube(p + Vector3.UP * 0.12, 0.19, 0.15, 0.13, "#f0d9a0", 8)
		1:                      # long hair
			ball(p + Vector3(0, 0.06, -0.05), Vector3(0.215, 0.19, 0.2), hair, true)
			ball(p + Vector3(0, -0.1, -0.12), Vector3(0.17, 0.2, 0.1), hair, true)
		2: ball(p + Vector3(0, 0.07, -0.035), Vector3(0.21, 0.17, 0.2), hair, true)
