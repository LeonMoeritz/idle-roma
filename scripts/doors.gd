class_name Doors extends RefCounted
## The doors of the station, the airport and the car park. The walking map ends in front of their buildings, so the last
## steps in and the first steps out are laid here. Used by people.gd and tools/routes.gd (so nothing of the game in here).
## All measures are in the frame of the plot, as in tools/web/js/transit.js, parking.js and gastein.js (buildBahnhof).

const SIDE := 0.28   # in on one side of the door, out on the other
const TERMINAL := [12, 17, 22, 27, 32, 35]   # how long the terminal is with its stars (W in buildAirport())
const GABLE := 2.6    # so far beside the end of the building one walks, clear of the roof (the paving of airGable())

## Where the walking ways of a building start: on the forecourt in front of its door.
static func front(d: Dictionary) -> Vector2:
	if d.has("exit"):
		var q := _frame(d) * Vector3(d.exit * (TERMINAL[-1] / 2.0 + GABLE), 0, -7.6)
		return Vector2(q.x, q.z)
	var p := _frame(d) * Vector3(_middle(d, 6), 0, {"parking": 5.4 + _step(d), "plane": -7.6}.get(d.kind, 13.4 if d.has("line") else 10.8))
	return Vector2(p.x, p.z)

## The way in, from the forecourt to where nobody sees them any more; empty when there is no building (look 0) or no door.
static func way_in(d: Dictionary, look: int) -> PackedVector4Array:
	var out := PackedVector4Array()
	if look < 1: return out
	if d.has("exit"): return _gable(d, look, SIDE)
	var x := _middle(d, look)
	var pts := []   # x, height, z
	match d.kind:
		"parking":
			# an open stair at first: they sink into the ground step by step; later a glass house over it
			if _house(d): pts = [[4.6 + _step(d), 0.12], [3.6 + _step(d), 0.12], [1.9 + _step(d), 0.12]]
			elif look == 1: pts = [[4.2, 0.12], [3.45, 0.12], [1.3, -2.45]]
			else: pts = [[4.6, 0.12], [3.7, 0.24], [2.2, 0.24]]
		"plane": pts = [[-6.3, 0.19], [-5.2, 0.19], [-3.2, 0.19]]
		"train":
			if d.has("line"): pts = [[11.6, 0.12], [10.75, 0.24], [10.2, 0.4], [8.4, 0.4]]
			else: pts = [[7.4, 0.12], [6.3, 0.14], [4.2, 0.14]]
	var f := _frame(d)
	var side := SIDE if not d.has("line") else 0.12   # a narrow door
	if d.kind == "plane": side = -side                # its front looks the other way
	for q in pts:
		var p := f * Vector3(x + side, 0, q[0])
		out.append(Vector4(p.x, q[1], p.z, 0))
	return out

## The way out: the same on the other side of the door.
static func way_out(d: Dictionary, look: int) -> PackedVector4Array:
	var out := way_in(d, look)
	if out.is_empty(): return out
	if d.has("exit"): out = _gable(d, look, -SIDE)
	out.reverse()
	if d.has("exit"): return out
	var across := _frame(d).basis.x * 2.0 * (0.12 if d.has("line") else -SIDE if d.kind == "plane" else SIDE)
	for i in out.size(): out[i] -= Vector4(across.x, 0, across.z, 0)
	return out

## An airport whose front the camera cannot see well (Paris, Berlin, Cairo): its door is at one end (`exit`: 1 = at +x, airGable() in transit.js), and from there
## one walks round the corner and along the front to where the walking ways start.
static func _gable(d: Dictionary, look: int, side: float) -> PackedVector4Array:
	var e: float = d.exit
	var x: float = TERMINAL[clampi(look, 1, 6) - 1] / 2.0
	var last: float = TERMINAL[-1] / 2.0 + GABLE
	var out := PackedVector4Array()
	var pts := [Vector3(last, 0.12, -5.6), Vector3(x + GABLE, 0.19, -5.6), Vector3(x + GABLE, 0.19, -0.5), Vector3(x - 0.6, 0.19, -0.5)]
	if look >= 6: pts.remove_at(0)
	for q: Vector3 in pts:
		var p := _frame(d) * Vector3(e * (q.x + side), 0, q.z + side)
		out.append(Vector4(p.x, q.y, p.z, 0))
	return out

## A car park above the ground (GARAGE in gastein.js) has a real door, and its plot is less deep.
static func _house(d: Dictionary) -> bool: return d.get("ramp", {}).has("house")
static func _step(d: Dictionary) -> float: return (float(d.ramp.d) - 8.8) / 2 if _house(d) else 0.0

static func _frame(d: Dictionary) -> Transform3D: return Transform3D(Basis(Vector3.UP, d.ry), Vector3(d.x, 0, d.z))

## The middle of the door. The chalet in Bad Gastein has it beside the middle until it is five windows wide (chalet() in gastein.js).
static func _middle(d: Dictionary, look: int) -> float:
	if d.kind == "parking": return d.get("ramp", {}).get("door", 4.4)
	if d.has("line") and look < 5: return (5.6 + (look - 1) * 0.35) / 8.0
	return 0.0
