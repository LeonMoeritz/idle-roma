class_name Way extends RefCounted
## A lane between two junctions (from a to b), or a turn inside one (node, from, to). Whoever drives here is in cars.

var i := 0                   # its number in StreetMap.ways
var pts := PackedVector2Array()     # the line it follows ...
var cum := PackedFloat32Array()     # ... and how many metres from its start each point is
var length := 0.0
var cars: Array[Car] = []
var zebras: Array = []       # crossings: [number, metres from the start], in the test city also how far from its middle
var tracks: Array = []       # where it crosses the railway: [from, to, middle]
var circle := -1             # which roundabout it is part of
var pace := 1.0              # how fast it is compared with an ordinary street

# a lane
var a := ""
var b := ""
var street := 0.0            # length of the whole street, from junction to junction
var ring := false            # part of a roundabout
var outer := false           # outside the city
var turns: Array[Way] = []   # where one can go at its end
var fed_by: Way              # the lane the last car came from (zip merging)
var cost := 0.0              # how long it feels, see Routes._cost, not older than a second ...
var goes := 0                # ... and the number of the junction it leads to

# a turn
var node := ""               # the junction, "" for a lane
var from: Way
var to: Way
var bend := 0.0
var left := false            # turns left
var clash := {}              # numbers of the turns that cross this one
var first: Array[Way] = []   # turns that have right of way over this one ...
var signed: Array[Way] = []  # ... and where signs say who goes first

## The place so many metres from the start.
func at(d: float) -> Vector2:
	d = clampf(d, 0, length)
	var k := clampi(cum.bsearch(d, false) - 1, 0, pts.size() - 2)
	var l := cum[k + 1] - cum[k]
	return pts[k].lerp(pts[k + 1], (d - cum[k]) / l if l > 0 else 0.0)

## Is there room for a car of this size (half its length) at this place?
func has_room(d: float, half: float) -> bool:
	for o in cars:
		if absf(o.d - d) <= o.half + half + 1.2: return false
	return true

## The car that stands at the end of the lane, about to turn.
func head() -> Car:
	for o in cars: if length - o.d < o.half + 1.8: return o
	return null

func last_car() -> Car:
	var q: Car = null
	for o in cars: if q == null or o.d < q.d: q = o
	return q
