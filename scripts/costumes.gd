class_name Costumes extends Object
## What the special guests wear (scripts/game/special_guests.gd): clothes of one piece that go with a person of people.gd. The middle of the
## body is at 0, the feet are at -0.42, the head goes from 0.4 to 0.95, they look along z. The body below has colours of its own (WEARS).

const GOLD := Color("#ffc020")
const WHITE := Color("#fbf6ec")
const BLACK := Color("#26242c")
const RED := Color("#c21f36")
## skin, hair, shirt, pants, long hair: see People.dress()
const WEARS := {"king": [0, 6, 6, 10, 1], "tycoon": [5, 6, 14, 10, 0], "star": [1, 3, 0, 11, 1], "astronaut": [2, 6, 1, 4, 0]}

static var made := {}
static func of(kind: String) -> Mesh:
	if not made.has(kind):
		var st := Decor._begin()
		match kind:
			"king": _king(st)
			"tycoon": _tycoon(st)
			"star": _star(st)
			"astronaut": _astronaut(st)
		made[kind] = st.commit()
	return made[kind]

static func _king(st: SurfaceTool) -> void:
	Decor._bar(st, Vector3(0, 0.84, 0), Vector3(0, 0.99, 0), 0.25, 0.29, GOLD, 10)
	for i in 5:
		var a := TAU * i / 5
		var at := Vector3(sin(a) * 0.24, 0.98, cos(a) * 0.24)
		Decor._bar(st, at, at + Vector3(sin(a) * 0.03, 0.18, cos(a) * 0.03), 0.09, 0.0, GOLD, 4)
		Decor._ball(st, at + Vector3(sin(a) * 0.03, 0.19, cos(a) * 0.03), Vector3.ONE * 0.04, RED)
	# the cape, open in front, with ermine
	for i in 6:
		var a := PI * 0.42 + PI * 1.16 * i / 6
		var b := PI * 0.42 + PI * 1.16 * (i + 1) / 6
		for q in [[0.42, 0.2, -0.26, 0.42, RED], [-0.26, 0.42, -0.38, 0.45, WHITE]]:
			var pts: Array[Vector3] = []
			for k in [[a, 0], [b, 0], [b, 2], [a, 2]]: pts.append(Vector3(sin(k[0]) * q[k[1] + 1] * 1.08, q[k[1]], cos(k[0]) * q[k[1] + 1]))
			Decor._tri(st, pts[0], pts[1], pts[2], Vector3.ZERO, q[4])
			Decor._tri(st, pts[0], pts[2], pts[3], Vector3.ZERO, q[4])
	Decor._bar(st, Vector3(0, 0.33, 0), Vector3(0, 0.45, 0), 0.33, 0.24, WHITE, 10)
	Decor._ball(st, Vector3(0, 0.3, 0.3), Vector3(0.06, 0.07, 0.04), GOLD)
	Decor._bar(st, Vector3(0.37, -0.4, 0.14), Vector3(0.37, 0.62, 0.14), 0.028, 0.028, GOLD, 6)      # the sceptre
	Decor._ball(st, Vector3(0.37, 0.68, 0.14), Vector3.ONE * 0.085, RED)

static func _tycoon(st: SurfaceTool) -> void:
	Decor._bar(st, Vector3(0, 0.86, 0), Vector3(0, 0.9, 0), 0.39, 0.39, BLACK, 12)
	Decor._bar(st, Vector3(0, 0.9, 0), Vector3(0, 0.98, 0), 0.265, 0.265, GOLD, 12)
	Decor._bar(st, Vector3(0, 0.98, 0), Vector3(0, 1.32, 0), 0.26, 0.3, BLACK, 12)
	Decor._box(st, Vector3(0, 0.17, 0.2), Vector3(0.2, 0.4, 0.06), WHITE)
	for x: float in [-0.06, 0.06]: Decor._box(st, Vector3(x, 0.33, 0.25), Vector3(0.09, 0.09, 0.05), RED)
	Decor._box(st, Vector3(0, 0.33, 0.26), Vector3(0.04, 0.05, 0.06), Color("#8d1424"))
	for y: float in [0.05, 0.17]: Decor._ball(st, Vector3(0, y, 0.24), Vector3.ONE * 0.025, GOLD)
	for x: float in [-0.11, 0.11]: Decor._box(st, Vector3(x, -0.17, -0.18), Vector3(0.17, 0.34, 0.06), BLACK)      # the tails of the coat
	Decor._bar(st, Vector3(0.37, -0.4, 0.14), Vector3(0.37, 0.06, 0.14), 0.026, 0.026, Color("#6b3a1c"), 6)
	Decor._ball(st, Vector3(0.37, 0.1, 0.14), Vector3.ONE * 0.065, GOLD)

static func _star(st: SurfaceTool) -> void:
	Decor._bar(st, Vector3(0, -0.38, 0), Vector3(0, 0.06, 0), 0.42, 0.21, Color("#e01f3d"), 10)      # a long gown
	Decor._bar(st, Vector3(0, -0.4, 0), Vector3(0, -0.34, 0), 0.44, 0.42, GOLD, 10)
	Decor._bar(st, Vector3(0, 0.05, 0), Vector3(0, 0.11, 0), 0.225, 0.225, GOLD, 10)
	for i in 9:                        # a feather boa
		var a := TAU * i / 9
		Decor._ball(st, Vector3(sin(a) * 0.3, 0.36, cos(a) * 0.22), Vector3(0.11, 0.09, 0.1), WHITE)
	for q: Vector3 in [Vector3(0.2, 0.23, 0.24), Vector3(0.21, 0.1, 0.26), Vector3(-0.2, 0.22, 0.24)]: Decor._ball(st, q, Vector3(0.09, 0.09, 0.08), WHITE)
	for x: float in [-0.12, 0.12]: Decor._box(st, Vector3(x, 0.64, 0.27), Vector3(0.19, 0.14, 0.05), BLACK)      # dark glasses
	Decor._box(st, Vector3(0, 0.67, 0.27), Vector3(0.1, 0.04, 0.04), BLACK)
	Decor._bar(st, Vector3(0, 0.86, 0), Vector3(0, 0.9, 0), 0.52, 0.5, WHITE, 14)      # and a hat as wide as an umbrella
	Decor._bar(st, Vector3(0, 0.89, 0), Vector3(0, 1.13, 0), 0.29, 0.25, WHITE, 12)
	Decor._bar(st, Vector3(0, 0.9, 0), Vector3(0, 0.96, 0), 0.305, 0.3, Color("#e01f3d"), 12)

static func _astronaut(st: SurfaceTool) -> void:
	const SUIT := Color("#f4f6fa")
	const ORANGE := Color("#ff7a1f")
	Decor._ball(st, Vector3(0, 0.68, 0), Vector3(0.46, 0.42, 0.45), SUIT)
	Decor._ball(st, Vector3(0, 0.68, 0.17), Vector3(0.33, 0.27, 0.32), GOLD)      # the visor
	Decor._bar(st, Vector3(0, 0.35, 0), Vector3(0, 0.42, 0), 0.27, 0.27, ORANGE, 10)
	Decor._box(st, Vector3(0, 0.17, -0.27), Vector3(0.37, 0.5, 0.2), Color("#d5dae4"))
	for x: float in [-0.12, 0.12]: Decor._bar(st, Vector3(x, 0.42, -0.27), Vector3(x, 0.5, -0.27), 0.05, 0.05, ORANGE, 6)
	Decor._box(st, Vector3(0, 0.17, 0.22), Vector3(0.24, 0.16, 0.07), Color("#7f8da6"))
	for i in 3: Decor._box(st, Vector3(-0.07 + i * 0.07, 0.18, 0.265), Vector3.ONE * 0.04, [Color("#e8392f"), GOLD, Color("#3d8bea")][i])
	Decor._bar(st, Vector3(0, -0.06, 0), Vector3(0, 0.0, 0), 0.25, 0.25, ORANGE, 10)
