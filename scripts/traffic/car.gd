class_name Car extends RefCounted
## Whatever drives in the streets: cars, Vespas, buses, the three cyclists. What it knows, but not how it decides (traffic.gd).

enum {FREE, WAIT, CLASH, ROOM, YIELD}   # WAIT ends by itself: lights, people, barriers. YIELD: somebody has right of way

# what it is
var kind := ""
var i := 0                    # its number among those of its kind
var half := 1.0               # half its length (more while it keeps room to pull out) ...
var size := 1.0               # ... and always that of its model
var top := 5.0                # metres a second at most
var tint := Color.WHITE
var mesh: Node3D              # Vespas and the bus are models of their own
var racers: Racers            # three cyclists who ride as one
var loop := false             # a bus goes round and round
var errand := false           # sent on a way of its own by parking.gd, otherwise a car like any other
var on := true                # in the streets at all

# its trip
var segs: Array[Way] = []     # all lanes and turns, one after the other; empty = waits for its next trip
var si := 0                   # which of them it is on ...
var d := 0.0                  # ... and how many metres from its start
var v := 0.0                  # metres a second
var total := 0.0              # length of the trip, and how much of it is done
var done := 0.0
var wait := 0.0               # seconds to the next trip
var stop := 0.0               # an errand ends here, on the last lane
var arrived := false
var detours := 0
var served: Buses.Stop        # the stop a bus is at, or has just left
var dwell := 0.0              # how much longer it stays

# who is in the way
var lead: Car                 # the car in front
var held: Array[String] = []  # junctions it has a place in
var why := FREE               # why it may not enter the junction ahead
var by: Car                   # ... and who is in the way
var asked := 0.0              # since when it has been waiting there
var push := false             # may enter although the street behind is full, because everybody in it is about to move up
var still := 0.0              # seconds it has not moved
var blocked := 0.0            # seconds it has waited for people
var rests := false            # stands in a queue: nothing to work out until the car in front moves
var idle := false             # stands still or is out of the picture: every second turn will do
var last := -1.0              # when it had its last turn

# how it looks
var pos := Vector2.INF        # INF = not to be seen
var ry := INF                 # which way it points
var shown := 0.0              # 0 to 1: it has just come
var gone := 0.0               # 0 to 1: it is about to vanish
var room := 1.0               # how big it is drawn: cars grow and shrink where they come and go
var msg := Transform3D()      # what the graphics card knows: from where to where, see glide.gd
var told := false             # does it know anything yet?
var own := randf() * 0.99

## The n-th lane or turn after this one, null if the trip ends before.
func next(n := 1) -> Way:
	if loop: return segs[posmod(si + n, segs.size())]
	return segs[si + n] if si + n >= 0 and si + n < segs.size() else null

## The place so many metres in front of it, along its way.
func ahead(f: float) -> Vector2:
	var k := si
	var x := d + f
	while x > segs[k].length and (loop or k < segs.size() - 1):
		x -= segs[k].length
		k = (k + 1) % segs.size()
	return segs[k].at(x)

func behind(f: float) -> Vector2:
	var k := si
	var x := d - f
	while x < 0 and (loop or k > 0):
		k = posmod(k - 1, segs.size())
		x += segs[k].length
	return segs[k].at(x) if x >= 0 else segs[k].at(0) + (segs[k].at(0) - segs[k].at(0.4)).normalized() * -x
