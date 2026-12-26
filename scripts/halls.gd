class_name Halls extends Node3D
## The town hall (game/town_hall.gd) and the house of the specialist (game/specialist.gd) on the map. Where they stand: data/halls.json,
## what they look like at every level: models/<city>/hall_1..5 and lab_0..5 (0 = the empty building site), both from tools/halls.py.

const DUST := ["#d8cbb4", "#c4b59a", "#e8dfcf"]
const CONFETTI := ["#ffc629", "#e84a5f", "#3d8bea", "#5fae4a", "#ffffff"]

class House:
	var name := ""             # hall or lab
	var tr: Transform3D
	var inv: Transform3D
	var body := MeshInstance3D.new()
	var look := -1
	var pop := 1.0
	var tall := 3.0

var main: Main
var houses := {}               # name -> House

static var _all_halls: Dictionary = {}

func setup(mat: Material) -> void:
	if _all_halls.is_empty(): _all_halls = Game.read_json("res://data/halls.json")
	var all: Dictionary = _all_halls.get(Game.city, {})
	for n: String in all:
		var h := House.new()
		h.name = n
		h.tr = Transform3D(Basis(Vector3.UP, all[n].ry), Relief.up(Vector3(all[n].x, 0, all[n].z)))
		h.inv = h.tr.affine_inverse()
		h.body.transform = h.tr
		h.body.material_override = mat
		Plate.still(h.body)
		add_child(h.body)
		houses[n] = h
	refresh()

func level(n: String) -> int:
	if main.preview: return clampi(main.preview - 1, 1, 5)
	return TownHall.level() if n == "hall" else Specialist.level()

## A new level, or another look for checking.
func refresh() -> void:
	for h: House in houses.values():
		var l := level(h.name)
		if h.look == l: continue
		if h.look >= 0: h.pop = -0.6
		h.look = l
		h.body.mesh = Game.res("%s_%d" % [h.name, l])
		h.tall = h.body.mesh.get_aabb().end.y
		if h.body.is_visible_in_tree(): main.sunlight.stale = true

func update(dt: float) -> void:
	for h: House in houses.values():
		if h.pop >= 1: continue
		if h.body.is_visible_in_tree() and not main.sunlight.stale: main.sunlight.stale = true
		h.pop = minf(1, h.pop + dt * 2.2)
		var p := maxf(0, h.pop)
		var w := sin(p * PI * 3) * (1 - p) * 0.12
		h.body.transform = h.tr * Transform3D(Basis.from_scale(Vector3(1 - w * 0.5, (1 + w) * (0.05 + (h.pop + 0.6) / 0.6 * 0.95 if h.pop < 0 else 1.0), 1 - w * 0.5)), Vector3.ZERO)

## Which of them is in this direction, and how far away: [name, distance], ["", INF] if none.
func place_at(from: Vector3, dir: Vector3) -> Array:
	var best := ["", INF]
	for h: House in houses.values():
		var a := h.inv * (from - Vector3.UP * Ground.at(h.tr.origin.x, h.tr.origin.z))
		var hit = AABB(Vector3(-3.9, 0, -2.9), Vector3(7.8, minf(h.tall, 6.0), 5.4)).intersects_ray(a, h.inv.basis * dir)
		if hit != null and a.distance_to(hit) < best[1]: best = [h.name, a.distance_to(hit)]
	return best

## Where its sign hangs.
func top(n: String) -> Vector3:
	var h: House = houses[n]
	return Vector3(h.tr.origin.x, h.tall + 0.4, h.tr.origin.z)

func look_at_house(n: String) -> void:
	var at: Vector3 = houses[n].tr.origin
	main.camera.look(at.x, at.z, 60.0 if main.camera.tall() else 46.0)

## It has a new level: dust and confetti.
func grown(n: String) -> void:
	refresh()
	if not houses.has(n): return
	look_at_house(n)
	var at: Vector3 = houses[n].tr.origin
	main.fx.burst(at + Vector3(0, 0.3, 0), 90, DUST, {"w": 9.0, "d": 7.0, "speed": 2.4, "life": 1.0, "size": 0.45, "g": 0.4, "puff": true, "up": 0.6})
	cheer(n, 90)

func cheer(n: String, many := 50) -> void:
	main.fx.burst(houses[n].tr.origin + Vector3(0, houses[n].tall * 0.6, 0), many, CONFETTI, {"w": 7.0, "d": 5.0, "speed": 8.0, "spread": 0.45, "life": 2.6, "size": 0.28, "drag": 1.1, "g": 8.0})
