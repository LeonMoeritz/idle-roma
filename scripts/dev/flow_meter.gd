class_name FlowMeter extends RefCounted
## Does the traffic flow? Looks at every car in every step of a simulation (flow=1) and measures what a person who watches the
## street would notice: who stands although nothing is in the way, how far in front of a crossing cars stop, how long they
## take to go on when the last person has left it, how a queue sets off at green, and who drives at yellow and at red.

const EDGE := 1.0            # half the width of a crossing, as in tools/crossings.py
var main: Main
var t: Traffic
var needless := {}           # what they wanted to do -> [seconds they stood in front, seconds of it without anybody in the way, how often longer than a second]
var reasons := {}            # ... -> why they stood needlessly -> seconds
var good := {}               # ... -> what was in the way -> seconds
var stood := {}              # car -> seconds it has been standing needlessly
var stops: Array[float] = []       # metres between the car and the crossing it stopped at
var onward: Array[float] = []      # seconds until a car moves on once its lane is free of people
var empty := {}              # why a car stopped in front of a crossing with nobody on it or waiting -> how often
var passing := {}
var passed := [0, 0]         # cars that drove over a crossing; those without stopping, nobody being there
var freed := {}              # car -> when its lane became free
var starts := []             # n-th car of a queue -> seconds after green
var greens := {}             # lane -> [when it turned green, the queue]
var lit := {"green": 0, "yellow": 0, "yellow, could have stopped": 0, "red": 0}
var nose := {}               # car -> what its light showed when its front passed the line
var was := {}                # car -> [v, way]
var ambers := {}             # lane -> when it turned yellow
var fast := {}               # car -> metres to the line and speed when its light turned yellow
var reds := {}                # crossing -> when the light of its cars turned red
var lag: Array[float] = []   # seconds until its people have green
var rights := {}             # car that turns right -> [the turn, slowest so far, was somebody in the way?]
var slowest: Array[float] = []     # how fast those with a clear way were at their slowest
var halts := 0
var metres := 0.0
var seconds := 0.0
var gas := {}                # car -> [did it speed up last?, since when]
var on_crossing := 0.0       # seconds that cars stood on a crossing, or in the middle of a junction behind somebody else
var in_junction := 0.0
var into_town := {}          # gate -> [cars that came in, seconds that cars stood in front of it]
var under := {}              # "where and why" -> seconds on a crossing
var told := {}
var jolts := 0               # speeds up, and brakes again within half a second
var hard := 0                # brakes as in an emergency
var brief := 0               # stops of less than 1.5 seconds: stop and go
var since := {}              # car -> when it stopped
var stepped := [0, 0]        # people who set foot on a crossing without lights; those in front of a car that was still coming
var foot := {}
var line := {}               # car at the line in front of a junction -> [seconds it has stood there, reason -> seconds, street]
var waits := []              # ... those that have gone on
var button := {}             # person at a red light -> when they came
var patience: Array[float] = []    # seconds until they could go

func _init(m: Main) -> void:
	main = m
	t = m.traffic
	for i in 6: starts.append([] as Array[float])

var touching := {}           # pairs of cars whose outlines overlap right now -> seconds
var touched := {}            # what they were doing -> [how often, seconds]

## Do the outlines of two cars overlap, whichever way they go? (what the simulation counts are only cars one behind the other)
func _overlap(a: Traffic.Car, b: Traffic.Car) -> bool:
	var d := b.pos - a.pos
	if d.length() > a.half + b.half + 1: return false
	if absf(t.high(a.segs[a.si], a.d) - t.high(b.segs[b.si], b.d)) > 1.2: return false      # one on the road on pillars, the other below it
	var wide := func(c: Traffic.Car) -> float: return {"bus": 0.8, "vespa": 0.25, "ape": 0.6, "van": 0.75}.get(c.kind, 0.7)      # (without the mirrors)
	var ax := [Vector2(sin(a.ry), cos(a.ry)), Vector2(sin(b.ry), cos(b.ry))]
	for i in 4:
		var n: Vector2 = ax[i / 2] if i % 2 == 0 else ax[i / 2].orthogonal()
		var far: float = 0.0
		for q in [[a, ax[0]], [b, ax[1]]]: far += (q[0].half - 0.08) * absf(n.dot(q[1])) + wide.call(q[0]) * absf(n.dot(q[1].orthogonal()))
		if absf(n.dot(d)) >= far: return false
	return true

func _look_at_touching(dt: float) -> void:
	var on := t.cars.filter(func(c): return not c.segs.is_empty() and c.gone == 0 and c.pos != Vector2.INF and c.on and not c.errand and not c.racers and c.shown >= 1 and c.ry != INF)
	var still := {}
	for i in on.size():
		for j in range(i + 1, on.size()):
			var a: Traffic.Car = on[i]
			var b: Traffic.Car = on[j]
			if a.pos.distance_squared_to(b.pos) > 36 or not _overlap(a, b): continue
			var k := str(a.get_instance_id(), " ", b.get_instance_id())
			var turn := cos(a.ry - b.ry)
			var what := "one behind the other" if turn > 0.8 else "oncoming" if turn < -0.8 else "crossing"
			var q: Array = touched.get_or_add(what, [0, 0.0])
			if not touching.has(k):
				q[0] += 1
				if main.shot.has("where"): print("touching (%s) at %.1f: %s | %s" % [what, main.clock, _tell(a), _tell(b)])
			q[1] = q[1] + dt
			still[k] = true
	touching = still

var ring := {"into it": 0, "in front of somebody in it": 0, "of them standing": 0, "seconds in front of an exit with room to move up": 0.0}
var ring_in := {}            # cars that have just been let into a roundabout

## Roundabouts: does anybody drive in although a car in it wants to pass (§ 8, 1a), and does anybody who leaves it stand far back?
func _look_at_rings(dt: float) -> void:
	var still := {}
	for node in t.in_ring:
		for q in t.holds.get(node, []):
			var c: Traffic.Car = q[0]
			var w: Traffic.Way = q[1]
			if w.from.ring or c.segs[c.si] != w.from: continue
			still[c] = true
			if ring_in.has(c): continue
			ring["into it"] += 1
			for u: Traffic.Way in t.in_ring[node]:
				for o in u.from.cars:
					if t.next(o) != u or node in o.held or u.from.length - o.d > 3.6 or o.d > u.from.length: continue
					ring["in front of somebody in it"] += 1
					if o.v < 0.3: ring["of them standing"] += 1
					if main.shot.has("where"): print("cuts in at %.1f: %s | %s" % [main.clock, _tell(c), _tell(o)])
					break
		for u: Traffic.Way in t.in_ring[node]:
			var o := t._head(u.from)
			if o == null or o.v > 0.3: continue
			var out := t.next(o)
			if out == null or out.to.ring or t.gap_ahead(o) < 2.5 or out.zebras.any(func(k): return t.zebras[int(k[0])].busy or t.zebras[int(k[0])].ask): continue
			ring["seconds in front of an exit with room to move up"] += dt
	ring_in = still

func step(dt: float) -> void:
	var now := main.clock
	_look_at_touching(dt)
	_look_at_rings(dt)
	if t.signals.on:
		_look_at_lights(now)
		for c in t.cars:
			if c.segs.is_empty() or c.segs[c.si].node != "": continue
			var s := c.segs[c.si]
			var x := t.next(c)
			if x == null or not t.signals.spots.has(x.node) or minf(s.halt, s.length) - c.d - c.half > -0.25: nose.erase(c)      # (whoever waits stands right at the line)
			# (in a street shorter than itself a car always stands with its front over the line: there it counts when it sets off)
			elif not nose.has(c) or s.length < c.half * 2 and c.v < 0.05: nose[c] = t.signals.state(x.node, t.signals.spots[x.node].from.get(s.a, 0))
	_look_at_people(dt)
	for c in t.cars:
		if c.segs.is_empty() or c.gone > 0 or c.pos == Vector2.INF or c.errand or not c.on or c.racers:
			was.erase(c); since.erase(c); freed.erase(c); stood.erase(c)
			continue
		var s := c.segs[c.si]
		var old: Array = was.get(c, [c.v, s])
		if old[1] != s and s.node != "" and t.signals.on and t.signals.spots.has(s.node): _enters(c, s)
		var way: Traffic.Way = old[1]
		if way.a.begins_with("gate") and way.node == "":
			var g: Array = into_town.get_or_add(way.a, [0, 0.0])
			if s != way: g[0] += 1
			elif c.v < 0.1: g[1] += dt
		was[c] = [c.v, s]
		metres += c.v * dt
		seconds += dt
		var pull: float = c.v - old[0]
		if absf(pull) > 0.03:
			var g: Array = gas.get_or_add(c, [pull > 0, now])
			if g[0] != (pull > 0):
				if g[0] and pull < -0.1 and now - g[1] < 0.5: jolts += 1
				g[0] = pull > 0
				g[1] = now
			if pull < -0.7 and c.v > 0: hard += 1
		if c.v < 0.1 and not since.has(c):
			since[c] = now
			halts += 1
		elif c.v > 0.4 and since.has(c):
			if now - since[c] < 1.5: brief += 1
			since.erase(c)
		if since.has(c) and now - since[c] > 2: _look_under(c, dt)
		_look_at_crossing(c, now, old[0])
		_look_at_junction(c, dt)
		_look_at_line(c, dt)
		_look_at_green(c, now)
		_look_at_right(c)

var at_green := {}           # car at the line -> [since when it stands there although it has green, why, the turn]
var greens_wasted := {}      # why -> [how often longer than half a second, seconds]
## Who stands at the line although the light is green, and what for?
func _look_at_green(c: Traffic.Car, now: float) -> void:
	var s := c.segs[c.si]
	var nx := t.next(c)
	var there := s.node == "" and nx != null and nx.node != "" and t.signals.on and t.signals.spots.has(nx.node) and minf(s.halt, s.length) - c.d - c.half < 0.6 and c.v < 0.1 and t.signals.state(nx.node, t.signals.spots[nx.node].from.get(s.a, 0)) == 2
	if there:
		if not at_green.has(c): at_green[c] = [now, "", nx]
		at_green[c][1] = "%s%s" % [["free", "wait", "clash", "room", "right of way"][c.why], "" if c.why != Traffic.WAIT else " people" if nx.z_items.any(func(q): return q.z.busy) else " asked" if nx.z_items.any(func(q): return q.z.ask) else " other"]
	elif at_green.has(c):
		var q: Array = at_green[c]
		at_green.erase(c)
		if now - q[0] < 0.5: return
		var g: Array = greens_wasted.get_or_add(q[1], [0, 0.0])
		g[0] += 1; g[1] += now - q[0]
		if main.shot.has("where"): print("stood at green %.1f s (%s) at %s %s: %s>%s, by %s" % [now - q[0], q[1], q[2].node, c.pos.snappedf(0.1), q[2].from.a, q[2].to.b, "" if c.by == null else _tell(c.by)])

## How long does the first one in line wait, whatever for?
func _look_at_line(c: Traffic.Car, dt: float) -> void:
	var s := c.segs[c.si]
	var nx := t.next(c)
	if s.node != "" or nx == null or nx.node == "" or c.dwell > 0 or s.length - c.d - c.half > 2.2:
		if line.has(c): waits.append(line[c])
		line.erase(c)
		return
	if c.v > 0.3 or s.cars.any(func(o): return o.d > c.d): return      # (behind a short vespa one is close to the line, too, but not the first)
	var a: Array = line.get_or_add(c, [0.0, {}, s.a + ">" + s.b, 0.0, ""])
	var why: String = ("red, and the street behind full" if c.why == Traffic.ROOM else "red") if t.signals.on and not t.signals.open(nx.node, s.a) else ["free", "people", "clash", "room", "right of way"][c.why]
	a[0] += dt
	a[1][why] = snappedf(a[1].get(why, 0.0) + dt, 0.01)
	if why != a[4]:
		a[3] = 0.0
		a[4] = why
	if why in ["clash", "free"]:
		a[3] += dt
		if main.shot.has("where") and (a[3] >= 12 and fmod(a[3], 12.0) < dt or why == "free" and a[3] >= 4 and a[3] - dt < 4): _blocked_by(c, a[3])

## Somebody has been in the way for long: who, where, and why do they stand there?
func _blocked_by(c: Traffic.Car, sec: float) -> void:
	var text := "blocked for %.0f s at %.0f: %s" % [sec, main.clock, _tell(c)]
	for q in t.holds.get(t.next(c).node, []):
		text += "\n   in the junction: %s, for %s>%s" % [_tell(q[0]), q[1].from.a, q[1].to.b]
		var z := _crossing(q[0])
		if not z.is_empty(): text += ", crossing %d in %.1f m: %s" % [z[3], z[1], "people in the way" if t._in_way(z[0], z[2], q[0], z[1]) else "people who wait" if t._asked(z[0]) else _why_there(q[0], z)]
	var gap := c.lead
	var g := t.gap_ahead(c)      # (sets the car in front anew)
	c.lead = gap
	text += "\n   room ahead %.2f, moves off since %.2f" % [g, c.wakes]
	var z := _crossing(c)
	if not z.is_empty(): text += ", crossing %d %.1f m ahead: on it %s, asked %s, a gap for cars %.1f, in the way %s" % [z[3], z[1], z[0].busy, t._asked(z[0]), z[0].turn, t._in_way(z[0], z[2], c, z[1])]
	print(text)

## Everybody in a jam waits for the one in front: who is the first of them all, and why do they stand?
func root(c: Traffic.Car) -> String:
	var seen := {}
	var o := c
	while o and not seen.has(o):
		seen[o] = true
		var x := t._waits_for(o)
		if x == null or x == o: break
		o = x
	if o == null: return ""
	var text := "%d further on: %s" % [seen.size() - 1, _tell(o)]
	if o != c and t._waits_for(o): text = "in a ring: " + text
	var z := _crossing(o)
	if not z.is_empty(): text += ", crossing %d in %.1f m: %s" % [z[3], z[1], "people in the way" if t._in_way(z[0], z[2], o, z[1]) else "people who wait" if t._asked(z[0]) else _why_there(o, z)]
	var nx := t.next(o)
	if nx and nx.node != "":
		text += ", to %s" % nx.to.b
		if t.signals.on and not t.signals.open(nx.node, nx.from.a): text += ", red"
		if nx.to.cars.size(): text += ", there: %s" % ", ".join(nx.to.cars.map(func(k): return "%s at %.1f v %.1f" % [k.kind, k.d, k.v]))
	return text

func _tell(c: Traffic.Car) -> String:
	if c.segs.is_empty(): return "%s nowhere" % c.kind
	var s := c.segs[c.si]
	var ahead := ""
	if c.lead and not c.lead.segs.is_empty():
		var l := c.lead.segs[c.lead.si]
		ahead = ", behind a %s v %.1f in %s>%s%s" % [c.lead.kind, c.lead.v, l.a if l.node == "" else l.from.a, l.b if l.node == "" else l.to.b, "" if l.node == "" else " over " + l.node]
	return "%s in %s>%s%s at %.1f of %.1f v %.1f still %.0f %s held %s%s" % [c.kind, s.a if s.node == "" else s.from.a, s.b if s.node == "" else s.to.b, "" if s.node == "" else " over " + s.node, c.d, s.length, c.v, c.still, ["free", "people", "clash", "room", "yield"][c.why], c.held, ahead]

func _look_at_right(c: Traffic.Car) -> void:
	var s := c.segs[c.si]
	var w := s if s.node != "" else t.next(c)
	if rights.has(c) and rights[c][0] != w:
		if s == rights[c][0].to and not rights[c][2]: slowest.append(rights[c][1])
		rights.erase(c)
	if w == null or w.says != 2 or s != w and s.length - c.d > 5: return
	if not rights.has(c) and c.v < 1: return      # it only sets off
	var r: Array = rights.get_or_add(c, [w, 9.0, false])
	r[1] = minf(r[1], c.v)
	if r[2]: return
	if c.why != Traffic.FREE and s != w or _gap(c) < 5 or c.dwell > 0 or t.signals.on and s != w and not t.signals.open(w.node, s.a): r[2] = true
	for k in w.zebras: if _people_at(int(k[0])): r[2] = true

## Does it stand on a crossing, or in a junction where it is in the way?
func _look_under(c: Traffic.Car, dt: float) -> void:
	var base := -c.d
	for n in [0, -1]:
		var q := t.next(c, n)
		if q == null: break
		if n < 0: base -= q.length
		for k in q.zebras:
			var near: float = base + k[1]
			if near - c.half < EDGE - 0.15 and near + c.half > 0.15 - EDGE:
				on_crossing += dt
				var ahead := []      # crossings in front of it with somebody on them
				for z in q.zebras: if z[1] > k[1] and _people_at(int(z[0])): ahead.append(int(z[0]))
				var place := "%s>%s>%s %s%s%s" % [q.from.a if q.from else q.a, q.node, q.to.b if q.to else q.b, "" if n == 0 else "(left it) ", "people at the next one " if ahead else "", "somebody %.0f m ahead" % _gap(c) if _gap(c) < 3 else ""]
				under[place] = under.get(place, 0.0) + dt
				if main.shot.has("where") and not told.has(c): print("on a crossing: ", c.kind, " ", q.a, ">", q.b, q.node, " from ", q.from.a if q.from else "", " to ", q.to.b if q.to else "", " at %.1f of %.1f, crossing at %.1f, lead %.1f" % [c.d, c.segs[c.si].length, k[1], _gap(c)])
				told[c] = true
				return
	told.erase(c)
	if c.segs[c.si].node != "" and c.lead: in_junction += dt

## The next crossing in front of this car: [crossing, metres from its bumper to the stripes, k], or [].
func _crossing(c: Traffic.Car) -> Array:
	var base := -c.d
	for n in 3:
		var q := t.next(c, n)
		if q == null: break
		for k in q.zebras:
			var near: float = base + k[1] - c.half - EDGE
			if near > -0.3 and near < 3: return [t.zebras[int(k[0])], near, k, int(k[0])]
		base += q.length
		if base > 6: break
	return []

func _people_at(i: int) -> bool:
	return t.people.kerb.keys().any(func(p): return p.on == i + 1 or p.into == i + 1 or p.asks == i + 1)

## Why a car stands in front of a crossing although nobody is on it or waits at it.
func _why_there(c: Traffic.Car, z: Array) -> String:
	if c.dwell > 0: return "bus stop"
	if c.why != Traffic.FREE: return "the junction behind it: " + ["", "red light, people", "others", "no room", "right of way"][c.why]
	var at := 0
	while t.next(c, at) and not z[2] in t.next(c, at).zebras: at += 1
	var q := t.next(c, at)
	if q.halt < q.length and z[2][1] > q.halt and not t.signals.open(q.b, q.a): return "red light"
	if _gap(c) < z[1] + 4 + c.half * 2: return "a queue behind it"
	if q.node == "" and not t._fits_behind(c, at, z[2]): return "no room behind it"
	return "nobody, nothing"

func _look_at_crossing(c: Traffic.Car, now: float, v: float) -> void:
	var z := _crossing(c)
	if z.is_empty() or c.lead and _gap(c) < z[1] + 1.2:
		freed.erase(c)
		return
	if c.v < 0.1 and v >= 0.1 and z[1] < 2:
		if _people_at(z[3]): stops.append(z[1])
		else:
			var why := _why_there(c, z)
			empty[why] = empty.get(why, 0) + 1
			if why == "nobody, nothing" and main.shot.has("where"): print("stopped for nobody: %s at %.1f, crossing %d in %.1f m, gap %.1f" % [c.kind, main.clock, z[3], z[1], _gap(c)])
	if v >= 0.1 and z[1] < 0.6 and not passing.has([c, z[3]]):      # drives onto the stripes: were there people about, and did it slow down?
		passing[[c, z[3]]] = true
		passed[0] += 1
		if not _people_at(z[3]) and c.v > 1.5: passed[1] += 1
	if c.v > 0.3:
		if freed.has(c) and freed[c] > 0: onward.append(now - freed[c])
		if main.shot.has("where") and freed.get(c, 0.0) > 0 and now - freed[c] > 1.0: print("slow to go on, %.1f s: %s crossing %d" % [now - freed[c], _tell(c), z[3]])
		freed.erase(c)
		return
	if c.v > 0.1: return
	var busy: bool = t._in_way(z[0], z[2], c, z[1]) or t._asked(z[0])
	if busy: freed[c] = -1.0
	elif freed.has(c) and (c.why != Traffic.FREE or _why_there(c, z) in ["red light", "a queue behind it", "no room behind it", "bus stop"]): freed[c] = -1.0
	elif freed.get(c, 0.0) < 0: freed[c] = now      # (what counts is the driver, not the red light)

## (§ 11.1) Measured from where the cars are, not asked of the traffic: is there no place in the street this car wants to leave the
## roundabout by, with a car standing in it (and does another one stand in the roundabout for it)?
func _exit_full(c: Traffic.Car) -> String:
	var w: Traffic.Way = null
	for n in range(3, 24, 2):
		var x := t.next(c, n)
		if x == null or x.node == "": return ""
		if not x.to.ring:
			w = x.to
			break
	if w == null or not w.cars.any(func(o): return o.v < 0.3): return ""
	var need := c.half * 2
	var waits := false
	for o in t.cars:
		if o == c or o.segs.is_empty(): continue
		var s := o.segs[o.si]
		if s == w: need += o.half * 2 + 0.9
		elif s.ring or s.node != "" and s.to.ring:
			for n in range(1, 24):
				var x := t.next(o, n)
				if x == null: break
				if x == w:
					need += o.half * 2 + 0.9
					waits = waits or o.v < 0.3
	if need <= w.length: return ""
	return "their exit is full, and somebody waits for it in the roundabout already" if waits else "their exit is jammed, and full with those who are on their way to it"

func _look_at_junction(c: Traffic.Car, dt: float) -> void:
	var s := c.segs[c.si]
	var nx := t.next(c)
	if c.v > 0.15 or s.node != "" or nx == null or nx.node == "" or s.length - c.d - c.half > 2.2 or c.dwell > 0:
		stood.erase(c)
		return
	var what: String = "into the roundabout" if nx.to.ring and not s.ring else "out of the roundabout" if s.ring and not nx.to.ring else "in the roundabout" if s.ring else ["straight on", "left", "right"][nx.says]
	if t.signals.on and not t.signals.open(nx.node, s.a): return      # red is red
	var a: Array = needless.get_or_add(what, [0.0, 0.0, 0])
	a[0] += dt
	var by := ""
	var its_way: Array[Traffic.Way] = [s, nx]
	var on := t.next(c, 3)      # behind a street too short to wait in, the junction after it has to be free as well
	if on and on.node != "" and nx.to.length < c.half * 2 + 0.9 and not nx.to.ring: its_way.append_array([nx.to, on])
	else: on = null
	var base := -c.d - c.half - EDGE
	for w in its_way:
		if w == on and not t.signals.open(on.node, on.from.a): by = "red light behind it"
		if w != s: base += its_way[its_way.find(w) - 1].length
		for k in w.zebras:
			var near: float = base + k[1]
			if near < -0.3 or not _people_at(int(k[0])): continue
			var z := t.zebras[int(k[0])]
			by = "people in the way" if t._in_way(z, k, c, near) else "people who wait" if t._asked(z) else by if by != "" else "people elsewhere on it"
	if by == "people elsewhere on it": by = ""
	for o in t.cars:
		if by != "" or o == c or o.segs.is_empty() or o.pos == Vector2.INF: continue
		var os := o.segs[o.si]
		var its: Traffic.Way = os if os.node == nx.node else t.next(o) if os.node == "" else null
		# (§ 11.1: whoever does not fit in behind the junction waits, also while the last one in there still rolls)
		if os == nx.to and o.d - o.half < c.half * 2 + 0.9: by = "street full" if o.v < 1.5 else "street full, but it moves"
		elif its and its.node == nx.node and (its == nx or nx.clash.has(its.i) or its.from == s and os == its and o.d - o.half < 2.4) and (os == its or os.length - o.d - o.half < 4.0 and o.v > 0.3): by = "car" if o.v > 0.3 else "car that stands in the junction"
		elif on and (os == on.to and o.d - o.half < c.half * 2 + 0.9 or os == on and (os == on or on.clash.has(os.i)) or its and its.node == on.node and on.clash.has(its.i) and c.by == o): by = "somebody in the junction behind it"
		elif o.v > 0.3 and its_way.any(func(w): return w.node != "" and t.holds.get(w.node, []).any(func(q): return q[0] == o and w.clash.has(q[1].i))) and o.pos.distance_to(c.pos) < 12: by = "car"      # (it has been let in, and is about to come)
		elif its and its.node == nx.node and nx.first.has(its) and t.signals.open(nx.node, os.a) and os.length - o.d - o.half < 2.0: by = "right of way of a car that stands"
	if by == "" and what == "into the roundabout": by = _exit_full(c)
	if by != "":
		var g: Dictionary = good.get_or_add(what, {})
		g[by] = snappedf(g.get(by, 0.0) + dt, 0.01)
		stood.erase(c)
		return
	a[1] += dt
	stood[c] = stood.get(c, 0.0) + dt
	if stood[c] >= 1.0 and stood[c] - dt < 1.0: a[2] += 1
	var why: String = ["free", "wait", "clash", "room", "yield"][c.why] + (" lead" if c.lead and _gap(c) < 1.5 else "")
	var r: Dictionary = reasons.get_or_add(what, {})
	r[why] = snappedf(r.get(why, 0.0) + dt, 0.01)
	if main.shot.has("where") and stood[c] >= 1.0 and stood[c] - dt < 1.0: print("needless ", what, " ", why, " ", c.kind, " ", s.a, ">", s.b, " to ", nx.to.b, " of ", nx.to.length, " m", " and on over %s to %s, crossings %s" % [on.node, on.to.b, on.zebras.map(func(k): return [int(k[0]), t.zebras[int(k[0])].busy, t._asked(t.zebras[int(k[0])])])] if on else "", ", by ", ("%s v %.1f on %s>%s %s" % [c.by.kind, c.by.v, c.by.segs[c.by.si].a, c.by.segs[c.by.si].b, c.by.segs[c.by.si].node]) if c.by and not c.by.segs.is_empty() else "-")

var early := {}              # car that is first at a green light -> [fastest it was in this green, when it had braked down to a crawl, why]
var too_soon := {}           # why somebody stopped at a green light that turned yellow within three seconds -> how often
var on_green := 0            # cars that were first in line and drove towards a green light

## Who drives up to a green light and stops in front of it, before it turns yellow?
func _look_at_early(now: float) -> void:
	var seen := {}
	for node: String in t.signals.spots:
		for w: Traffic.Way in t.into.get(node, []):
			var st := t.signals.state(node, t.signals.spots[node].from.get(w.a, 0))
			var c: Traffic.Car = null
			for o in w.cars: if not o.errand and minf(w.halt, w.length) - o.d - o.half > -0.3 and (c == null or o.d > c.d): c = o
			if c == null or c.loop or minf(w.halt, w.length) - c.d - c.half > 9: continue
			if st == 2:
				seen[c] = true
				if not early.has(c): on_green += 1
				var q: Array = early.get_or_add(c, [0.0, -1.0, ""])
				q[0] = maxf(q[0], c.v)
				if q[1] < 0 and c.v < q[0] * 0.6 - 0.3 or q[1] < 0 and c.v < 0.3:
					q[1] = now
					q[2] = ["free", "people", "clash", "room", "yield"][c.why] + (" left" if t.next(c) and t.next(c).left else "") + ("" if node in c.held else ", not let in")
				elif c.v > q[0] * 0.7 and c.v > 0.5: q[1] = -1.0
			elif st == 1 and early.has(c) and early[c][1] >= 0 and node not in c.held:
				too_soon[early[c][2]] = too_soon.get(early[c][2], 0) + 1
				if main.shot.has("where"): print("stopped at green %.1f s before yellow at %.1f (%s, %.1f m to the line): %s" % [now - early[c][1], now, early[c][2], minf(w.halt, w.length) - c.d - c.half, _tell(c)] + (" || in front: " + _tell(c.lead) if c.lead and early[c][2].begins_with("free") else ""))
	for c in early.keys(): if not seen.has(c): early.erase(c)

func _look_at_lights(now: float) -> void:
	_look_at_early(now)
	for z: int in t.signals.arm_of:
		var a: Array = t.signals.arm_of[z]
		var red := t.signals.state(a[0], a[1]) == 0
		if not red: reds[z] = -1.0
		elif reds.get(z, 0.0) < 0: reds[z] = now
		if reds.get(z, 0.0) > 0 and not t.signals.cars_first(z):
			lag.append(now - reds[z])
			reds[z] = 0.0
	for node: String in t.signals.spots:
		for w: Traffic.Way in t.into.get(node, []):
			var st := t.signals.state(node, t.signals.spots[node].from.get(w.a, 0))
			if st == 2 and not greens.has(w):
				var line := w.cars.filter(func(c): return c.v < 0.3 and c.dwell <= 0)
				line.sort_custom(func(a, b): return a.d > b.d)
				if line.is_empty() or w.length - line[0].d - line[0].half > 2.5: line = []
				greens[w] = [now, line, 0.0]
			elif st != 2: greens.erase(w)
			if st == 1 and not ambers.has(w):
				ambers[w] = now
				for c in w.cars: fast[c] = [minf(w.halt, w.length) - c.d - c.half, c.v]
			elif st != 1: ambers.erase(w)
	for w in greens:
		var line: Array = greens[w][1]
		while not line.is_empty():
			var c: Traffic.Car = line[0]
			if not c in w.cars or c.v > 0.3:
				var n: int = greens[w][1].size()
				var i := int(greens[w][2])
				if i < 6: starts[i].append(now - greens[w][0])
				greens[w][2] += 1
				line.pop_front()
			else: break

func _enters(c: Traffic.Car, s: Traffic.Way) -> void:
	var st := t.signals.state(s.node, t.signals.spots[s.node].from.get(s.from.a, 0))
	if st != 2: st = nose.get(c, st)
	if st == 2: lit.green += 1
	elif st == 1:
		lit.yellow += 1
		var f: Array = fast.get(c, [0.0, 0.0])
		if t.signals.spots[s.node].get("pair", "") != s.from.a and f[0] > f[1] * f[1] / 6.0 + f[1] * 0.3 + 0.3: lit["yellow, could have stopped"] += 1
	else:
		lit.red += 1
		if main.shot.has("where"): print("in at red: %s from %s to %s v %.1f; at yellow it was %s before the line at %s" % [c.kind if "kind" in c else "car", s.from.a, s.to.b, c.v, fast.get(c, ["?"])[0], fast.get(c, [0, "?"])[1]])

func _look_at_people(dt: float) -> void:
	for p in t.people.kerb:
		var red: bool = t.signals.on and p.asks and t.signals.arm_of.has(p.asks - 1) and not p.on
		if red:
			var b: Array = button.get_or_add(p, [main.clock, 0.0, p.asks - 1])
			if not t.signals.cars_first(p.asks - 1): b[1] += dt      # green, but cars that turn are in the way
		elif button.has(p):
			patience.append(main.clock - button[p][0])
			if main.shot.has("where") and patience[-1] > 30: print("at a red light for %.0f s, %.0f s of it green: crossing %d at %s" % [patience[-1], button[p][1], button[p][2], t.zebras[button[p][2]].mid.snappedf(0.1)])
			button.erase(p)
		if not p.on:
			foot.erase(p)
			continue
		if foot.has(p): continue
		foot[p] = true
		if t.signals.arm_of.has(p.on - 1) and t.signals.on: continue
		stepped[0] += 1
		var z := t.zebras[p.on - 1]
		for c in t.cars:
			if c.segs.is_empty() or c.v < 1.5 or c.pos == Vector2.INF or c.pos.distance_to(z.mid) > 7: continue
			var q := _crossing(c)
			if q.is_empty() or q[0] != z or q[1] > c.v * c.v / 8 or q[1] < 0: continue
			var side: float = (Vector2(p.pos.x, p.pos.z) - z.mid).dot(z.across) - (q[2][2] if q[2].size() > 2 else 0.0)
			if absf(side) < 2.0:
				stepped[1] += 1
				break
	for p in foot.keys(): if not t.people.kerb.has(p): foot.erase(p)
	for p in button.keys():
		if t.people.kerb.has(p): continue
		patience.append(main.clock - button[p][0])
		button.erase(p)

## Metres to the car in front.
func _gap(c: Traffic.Car) -> float:
	var o := c.lead
	if o == null or o.segs.is_empty(): return 99.0
	var base := -c.d
	for n in 5:
		var q := t.next(c, n)
		if q == null: break
		if o.segs[o.si] == q: return base + o.d - o.half - c.half
		base += q.length
	return 99.0

static func _mid(a: Array, part := 0.5) -> String:
	if a.is_empty(): return "-"
	var b := a.duplicate()
	b.sort()
	return "%.2f" % b[mini(b.size() - 1, int(b.size() * part))]

func report() -> void:
	print("flow: outlines of cars overlap: ", touched)
	print("flow: roundabouts: ", ring)
	print("flow: stood at the line although it was green: why [how often, seconds]: ", greens_wasted)
	waits.append_array(line.values())
	waits.sort_custom(func(a, b): return a[0] < b[0])
	var secs: Array = waits.map(func(a): return a[0])
	var sum := {}
	for a in waits: for r in a[1]: sum[r] = snappedf(sum.get(r, 0.0) + a[1][r], 0.1)
	print("flow: %d cars stood first in line, half of them for less than %s s, 90 %% %s, 97 %% %s, longest %s; seconds in all: %s" % [secs.size(), _mid(secs), _mid(secs, 0.9), _mid(secs, 0.97), _mid(secs, 1.0), sum])
	print("flow: %d cars came first to a green light; stopped there before it turned yellow, and why: " % on_green, too_soon)
	if not patience.is_empty(): print("flow: %d people waited at a red light, half of them for less than %s s, 90 %% %s, longest %s" % [patience.size(), _mid(patience), _mid(patience, 0.9), _mid(patience, 1.0)])
	if main.shot.has("where"):
		var places := under.keys()
		places.sort_custom(func(a, b): return under[a] > under[b])
		for a in places.slice(0, 12): print("on a crossing for %.1f s: %s" % [under[a], a])
	if main.shot.has("where"): for a in waits.slice(-12): print("at the line for %.0f s: %s %s" % [a[0], a[2], a[1]])
	for what in needless:
		var a: Array = needless[what]
		print("flow: %s: first in line stood %.0f s, %.0f s of it with nobody in the way, %d times for over a second  %s, else %s" % [what, a[0], a[1], a[2], reasons.get(what, {}), good.get(what, {})])
	print("flow: stopped %s m in front of a crossing (10 %% %s, 90 %% %s, %d times); went on after %s s (90 %% %s, longest %s, %d times)" % [_mid(stops), _mid(stops, 0.1), _mid(stops, 0.9), stops.size(), _mid(onward), _mid(onward, 0.9), _mid(onward, 1.0), onward.size()])
	print("flow: stopped in front of a crossing with nobody on it or waiting, and why: ", empty, "; drove over a crossing %d times, %d of them without slowing down, nobody being there" % passed)
	if t.signals.on:
		print("flow: seconds after green until the 1st, 2nd ... car moves: ", starts.map(func(a): return "%s (90 %% %s)" % [_mid(a), _mid(a, 0.9)]))
		print("flow: people have green %s s after the cars have red (longest %s, %d times)" % [_mid(lag), _mid(lag, 1.0), lag.size()])
		print("flow: drove into the junction at ", lit)
	print("flow: %d turned right with a clear way, at their slowest %s m/s (10 %% %s)" % [slowest.size(), _mid(slowest), _mid(slowest, 0.1)])
	print("flow: into the town: %d cars, stood at the gates for %.0f s: %s" % [into_town.values().reduce(func(n, g): return n + g[0], 0), into_town.values().reduce(func(n, g): return n + g[1], 0.0), into_town])
	print("flow: stood on a crossing for %.0f s, in a junction behind somebody for %.0f s" % [on_crossing, in_junction])
	print("flow: per 1000 m: %.1f times gas and brake within half a second, %.1f times braked hard" % [1000.0 * jolts / maxf(1, metres), 1000.0 * hard / maxf(1, metres)])
	print("flow: %.2f m/s on average, %.1f stops per 100 m, %d of %d shorter than 1.5 s; %d people set foot on a crossing without lights, %d of them in front of a car that was still coming" % [metres / maxf(1, seconds), 100.0 * halts / maxf(1, metres), brief, halts, stepped[0], stepped[1]])
