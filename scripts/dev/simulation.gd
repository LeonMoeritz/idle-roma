class_name Simulation extends RefCounted
## Lets the city run without drawing it and counts what goes wrong. tools/check_cities.sh does this for every city.

var main: Main

## What must never happen in a simulation, and did. Without a screen the game then ends with exit code 1, see the workflow.
var faults: Array[String] = []

## Runs the city without drawing it and counts everything that should not happen.
func run(steps: int, until := Callable()) -> void:
	var step := float(main.shot.get("step", "0.05"))   # seconds; step=0.0166 runs like a fast device
	var r := {"trips": 0, "car hits car": 0, "car hits person": 0, "waiting > 40 s": 0, "in": 0, "left": 0, "on road": 0, "held_up": 0, "train hits": 0, "through a line": 0, "in the air": 0}
	var was_at := {}
	var cut := {}
	var before := {}
	var stuck := {}
	var jam := {"cars": 0.0, "standing": 0.0, "longest": 0.0, "over 60 s": {}, "n": 0}
	var hour_ := -1
	var still := {}   # car -> seconds since it last got anywhere
	var green := {}     # lane -> the cars that stood in front of the light when it turned green
	var went := [0, 0, 0]   # queues of three or more, cars in them, those that got through with one green
	if main.people.get("crowd") and not main.shot.has("unseen"): main.people.crowd.always = true
	main.camera.place(1.0)      # so that it is known what is in the picture
	var start := Time.get_ticks_usec()
	var busy := 0
	var touch := [0, 0, 0]      # pairs of people who stand or walk inside each other, added up over all looks
	var part := [0, 0, 0]
	var trodden := {}           # room=1: how much of the wide pavements and squares do people really use?
	var flow: FlowMeter = FlowMeter.new(main) if main.shot.has("flow") else null
	for i in steps:
		if until.is_valid() and until.call(): break
		main.clock += step
		main.weather.tick(step)
		if main.shot.has("stress"): _stress(main.shot.stress.split(","), steps * step)      # stress=1500,1000: from 15 s on so many tourists and cars, for the last third the usual again
		if main.shot.has("clock"):            # clock=1: the day goes on, one line an hour
			Game.tick(step)
			main.night.update()
			if int(Game.hour()) != hour_:
				hour_ = int(Game.hour())
				var kinds := {}
				for c in main.traffic.cars: if not c.segs.is_empty(): kinds[c.kind] = kinds.get(c.kind, 0) + 1
				var all := main.people.list
				print("%02d:00  cars %d %s, tourists %d, locals %d, in cafes %d, on benches %d, visits %d, in the park %d, asleep %d, earned %.0f, eff %.2f" % [hour_, kinds.values().reduce(func(a, b): return a + b, 0), kinds, Game.tourism.all.size(),
					all.filter(func(q): return q.kind == "local").size(), all.filter(func(q): return q.rest and q.rest.seat and q.rest.seat.kind == Life.CAFE).size(),
					all.filter(func(q): return q.rest and q.rest.seat and q.rest.seat.kind == Life.BENCH).size(), int(Game.s.stats.total_visits),
					all.filter(func(q): return q.state == "park" or q.rest and q.rest.back == "park").size(), Game.tourism.all.filter(func(t): return t.state == "sleep").size(), Game.s.total, Game.s.stats.eff])
		else:
			Game.tourism.tick(step)
			CityService.tick(step)
			Concierge.tick(step)
			Specialist.tick(step)
			TownHall.tick(step)
		if main.shot.has("grant"): for q in Concierge.wishes.duplicate(): if Concierge.grant(q): print("wish: ", q.guest, " ", q.kind, " ", q.what, " ", Concierge.thanks_text(q))
		var t0 := Time.get_ticks_usec()
		main.people.update(main.clock, step)
		var t1 := Time.get_ticks_usec()
		for q in main.people.list:
			var now := Vector2(q.pos.x, q.pos.z)
			# whoever is far away moves seldom and far at once, perhaps round a corner: the way they really went counts
			var last: Array = was_at.get(q, [now, 0, null])
			var here: Vector2 = last[0]
			var bad := ""
			if not q.hidden:
				for k in range(last[1] if is_same(last[2], q.path) else 0, mini(q.leg, q.path.size())):
					var corner := Vector2(q.path[k].x, q.path[k].z)
					if bad == "": bad = _through_line(q, here, corner, false)
					here = corner
				if bad == "": bad = _through_line(q, here, now)
			was_at[q] = [now, q.leg, q.path]
			if bad == "": cut.erase(q)
			elif not cut.has(q):
				cut[q] = true
				r["through a line"] += 1
				if main.shot.has("where"): print("through the line of ", bad, " ", q.state, " ", q.kind, " ", q.pos.snappedf(0.1), " slot ", q.slot)
		var t3 := Time.get_ticks_usec()
		main.signals.update(step)
		main.buses.update(step)
		main.metro.update(step, false)
		main.traffic.update(main.clock, step, main.night.night)
		var t2 := Time.get_ticks_usec()
		main.transit.update(step)
		main.parking.update(step)
		main.services.update(step)
		for c in main.traffic.owns:          # vehicles with a node of their own: is it on the ground (or on its road on pillars)? A long bus stands on its axles, its middle may be a little above a hilltop
			if c.told and not c.racers and c.mesh.visible and absf(c.mesh.position.y - Relief.rise(c.mesh.position.x, c.mesh.position.z) - c.high - 0.125) > 0.3:
				r["in the air"] += 1
				if main.shot.has("where"): print("in the air: ", c.kind, " ", c.mesh.position.snappedf(0.1), " ground ", snappedf(Relief.rise(c.mesh.position.x, c.mesh.position.z), 0.1))
		_count_greens(green, went)
		if flow: flow.step(step)
		part[0] += t1 - t0; part[1] += t2 - t3; part[2] += Time.get_ticks_usec() - t2
		busy += Time.get_ticks_usec() - t0 - (t3 - t1)
		if i % 4: continue
		if main.shot.has("room"): for q in main.people.list: if not q.hidden and q.moving and q.state in People.OUTSIDE: trodden[Vector2i(floori(q.pos.x), floori(q.pos.z))] = true
		var on := main.traffic.cars.filter(func(c): return c.pos != Vector2.INF and c.gone == 0)
		jam.n += 1
		for c in main.traffic.cars:
			if c.segs.is_empty() or c.errand or not c.on:
				still.erase(c)
				continue
			var was: Array = still.get(c, [c.done, 0.0])
			still[c] = [c.done, 0.0] if absf(c.done - was[0]) > 1.0 else [was[0], was[1] + step * 4]
			jam.cars += 1
			if c.v < 0.3: jam.standing += 1
			jam.longest = maxf(jam.longest, still[c][1])
			if still[c][1] > 60:
				if flow and not jam["over 60 s"].has(c): print("a minute at %.0f: %s\n   waits for the one %s" % [main.clock, flow._tell(c), flow.root(c)])
				jam["over 60 s"][c] = true
		for c in main.traffic.cars:
			if before.get(c) == true and c.segs.is_empty(): r.trips += 1
			before[c] = not c.segs.is_empty()
		for c in on:
			if not main.transit.under_train(c.pos.x, c.pos.y, c.half): continue
			r["train hits"] += 1
			if main.shot.has("where"): print("train hits ", c.kind, " at ", c.pos, " v ", snappedf(c.v, 0.1), " still ", snappedf(c.still, 0.1), " way ", c.segs[c.si].a, ">", c.segs[c.si].b, " ", c.segs[c.si].node, " d ", snappedf(c.d, 0.1), "/", snappedf(c.segs[c.si].length, 0.1), " lead ", c.lead != null)
		for q in main.people.list: if not q.hidden and main.transit.under_train(q.pos.x, q.pos.z, 0.2): r["train hits"] += 1
		_count_touching(touch)
		for two in main.parking.touching():
			r["car hits car"] += 1
			if main.shot.has("where"): print("in the car park: ", two.map(func(g): return "%s bay %d at %.1f %s" % [g.state, g.bay, g.s, g.node.position.snappedf(0.1)]))
		for a in on.size():
			for b in a:
				var d: Vector2 = on[a].pos - on[b].pos
				if d.length() < 4:
					var f := Vector2(sin(on[a].ry), cos(on[a].ry))
					if absf(d.dot(f)) < (on[a].half + on[b].half) * 0.85 and absf(d.cross(f)) < 0.95 and cos(on[a].ry - on[b].ry) > 0.8:
						r["car hits car"] += 1
						if flow: print("bump at %.1f, %s %s: %s | %s" % [main.clock, on[a].pos, on[b].pos, flow._tell(on[a]), flow._tell(on[b])])
		for q in main.people.list:
			if q.pos.y > 0.2 or q.hidden: continue
			for c in on:
				var d := Vector2(q.pos.x, q.pos.z) - (c.pos as Vector2)
				if d.length() > 2 or not c.segs.is_empty() and main.traffic.high(c.segs[c.si], c.d) > 1.5: continue
				var f := Vector2(sin(c.ry), cos(c.ry))
				if absf(d.dot(f)) < c.half and absf(d.cross(f)) < 0.6:
					r["car hits person"] += 1
					if main.shot.has("where"): print("hit by ", c.kind, " from the car park" if c.errand else "", " v ", snappedf(c.v, 0.1), " still ", snappedf(c.still, 0.1), " at ", c.pos, " along ", snappedf(d.dot(f), 0.1), " person ", q.state, " ", q.kind, " ", q.pos.snappedf(0.1), " moving ", q.moving, " crossing ", main.people.zebra(q.pos.x, q.pos.z), " in turn ", c.segs[c.si].node + " from " + (c.segs[c.si].from.a if c.segs[c.si].from else c.segs[c.si].a) if not c.segs.is_empty() else "")
			var cell := main.people.cell(q.pos.x, q.pos.z)
			if q.state in ["walk", "leave", "to_stop", "errand"] and cell >= 0 and main.people.ok[cell] == 0 and q.leg > q.porch and not (q.stop and q.leg == q.path.size() - 1):     # (under the roof of the bus stop)
				r["on road"] += 1
				if main.shot.has("where"): print("off by ", _off_by(q.pos), " ", q.state, " ", q.pos.snappedf(0.1), " leg ", q.leg)
			if q.state in ["walk", "leave", "to_stop", "errand"] and not q.moving and not q.hold:
				stuck[q] = stuck.get(q, 0) + 1
				if not q.end and not q.asks and not q.into and q.skip <= 0:
					r.held_up += 1
					if main.shot.has("where"): print("held up ", q.i, " ", q.state, " ", q.pos.snappedf(0.1), " held ", snappedf(q.held, 0.1), " jam ", snappedf(q.jam, 0.1), " leg ", q.leg, "/", q.path.size(), " by ", main.people.list.filter(func(o): return o != q and not o.hidden and o.pos.distance_to(q.pos) < 0.7).map(func(o): return o.state + ("+" if o.moving else "-")))
				if stuck[q] == 200:
					r["waiting > 40 s"] += 1
					if main.shot.has("where"): print("stuck ", q.state, " ", q.pos.snappedf(0.1), " held ", q.held, " hidden ", q.hidden)
			else: stuck.erase(q)
	for id in Game.sites: r[id] = [main.people.shown(id), main.people.waiting(id)]
	var tour := Game.tourism
	var by := {}
	for q in main.people.list: by[q.kind + q.state] = by.get(q.kind + q.state, 0) + 1
	print("people: ", by, " in town ", tour.in_city(), " of ", tour.city_cap(), ", visits ", tour.stats().visits, " skipped ", tour.stats().skipped, " gave up ", tour.stats().gave_up, " left ", tour.stats().left, ", sights each %.1f of %.1f they had in mind, stay %.0f s" % [tour.avg_sights(), tour.stats().wanted / maxf(1, tour.stats().left), tour.avg_stay()])
	print("guests: %d went home, public interest %.0f %%, %s earned" % [tour.stats().left, Happiness.mood() * 100, Texts.fmt(Game.s.total)])
	if Concierge.level(): print("concierge: %d wishes came true, %d open, gems %d, special guests in town %d" % [int(Game.s.get("wishes", 0)), Concierge.wishes.size(), Game.gems, SpecialGuests.in_town().size()])
	if Marketing.poster(): print("poster: ", Marketing.poster(), " at level ", Marketing.level(), ", ", Game.s.ads)
	if main.metro.serves(): print("metro: got on ", main.metro.rode, ", got off ", main.metro.came, ", waiting ", main.metro.stations.map(func(q): return q.waiting.size()), ", trains ", main.metro.trains.size())
	if main.buses.on: print("bus: got on ", main.buses.rode, ", got off ", main.buses.came, ", at most ", main.buses.fullest, " in a bus of ", Economy.bus_seats(), " seats", ", waiting ", main.buses.stops.map(func(s): return "%s %d" % [s.id, s.waiting.size()]))
	if not main.parking.d.is_empty(): print("parking: ", main.parking.came, " came back, ", main.parking.guests.map(func(g): return g.state))
	if main.services.look > 0: print("service: %d trips, %d times helped, %s" % [main.services.trips, Game.s.helped, main.services.state])
	print("traffic: %d arrived, %d gave up, %.0f cars at a time, %.0f %% standing, longest wait %.0f s, %d cars waited over 60 s" % [main.traffic.arrived, main.traffic.gave_up, jam.cars / jam.n, 100 * jam.standing / maxf(1, jam.cars), jam.longest, jam["over 60 s"].size()])
	if went[0]: print("lights: %d queues of 3 or more, %.1f cars in each, %.1f of them got through with one green" % [went[0], went[1] / float(went[0]), went[2] / float(went[0])])
	if main.signals.on: print("lights: ", main.signals.waves())
	if main.people.crowd:
		var full: Dictionary = main.people.crowd.homeless
		var worst := full.keys()
		worst.sort_custom(func(a, b): return full[a] > full[b])
		print("full kerbs: ", worst.slice(0, 8).map(func(k): return "%d at (%d, %d): %d times, room for %d and %d" % [k, Game.data.crossings[k - 1].x, Game.data.crossings[k - 1].z, full[k], main.people.crowd.ends[k * 2 - 2].places.size(), main.people.crowd.ends[k * 2 - 1].places.size()]))
	if flow: flow.report()
	if not meetings.is_empty():
		var kinds := meetings.keys()
		kinds.sort_custom(func(a, b): return meetings[a] > meetings[b])
		for k in kinds: print("touch: %.2f pairs at a time: %s" % [meetings[k] / float(jam.n), k])
	print("people inside each other: %.2f pairs at a time where both stand, %.2f where one walks, %.2f of them at bus stops" % [touch[0] / float(jam.n), touch[1] / float(jam.n), touch[2] / float(jam.n)])
	if Lifts.all: print("lifts: %d guests went up, %d came down again, the longest took %.0f s" % Lifts.took)
	if main.people.life: print("breaks: %d at a cafe, %d on a bench, %d photos, %d ice creams, %d listened to music, %d at the market, %d out of the rain" % [main.people.life.took[0], main.people.life.took[1], main.people.life.took[2], main.people.life.took[3], main.people.life.took[5], main.people.life.took[6], main.people.life.took[7]], "; %d dogs, pigeons flew %d times; now " % [main.people.scenes.dogs.size(), main.people.scenes.flights], main.people.list.filter(func(q): return q.rest != null).size())
	if RooftopBar.on(): print("rooftop bar: %d guests have paid, %.0f earned, %d there or on the way" % [Game.tourism.bar.took, Game.tourism.bar.earned, Game.tourism.bar.guests.size()])
	if main.people.crowd: print("crowds: ", main.people.crowd.rounds, " went round one, ", main.people.crowd.no_way, " times there was no room; ", r.held_up, " looks at somebody held up in the street")
	if main.shot.has("room"): _tell_room(trodden)
	print("simulated ", roundi(steps * step), " s: ", r, " script per frame ", busy / maxi(1, steps), " us (people, traffic, rest: ", part.map(func(v): return v / maxi(1, steps)), "), total ", (Time.get_ticks_usec() - start) / 1000, " ms")
	for kind in ["train hits", "through a line", "in the air"]:
		if r[kind]: faults.append("%s: %d" % [kind, r[kind]])
	if main.traffic.gave_up: faults.append("cars that gave up: %d" % main.traffic.gave_up)

## In the streets only: the places at the sights and in line are set by hand.
func _count_touching(touch: Array) -> void:
	var near := {}
	for q in main.people.list:
		if q.hidden or q.pos.y > 0.2 or q.grow < 1 or not q.state in ["walk", "leave", "to_stop", "wait", "errand"]: continue
		var seen := Glide.pose(q.msg, main.clock).origin      # where they are drawn, between one turn and the next
		var at := Vector2(seen.x, seen.z)
		var k := Vector2i((at / 0.5).floor())
		for x in 3:
			for y in 3:
				for o in near.get(k + Vector2i(x - 1, y - 1), []):
					var d: float = at.distance_to(o[1])
					if d > 0.42: continue
					touch[1 if q.moving or o[0].moving else 0] += 1
					if main.shot.has("touch"): _tell_touch(q, o[0], d)
					if main.buses.stops.any(func(b): return at.distance_to(b.stand) < 3): touch[2] += 1
		near.get_or_add(k, []).append([q, at])

## touch=1: what kind of meetings end with two people inside each other? One line for every kind.
var meetings := {}
func _tell_touch(q: People.Person, o: People.Person, d: float) -> void:
	var how := "both stand"
	if q.moving and o.moving:
		var same := q.fx * o.fx + q.fz * o.fz
		how = "towards each other" if same < -0.5 else "same way" if same > 0.5 else "across"
	elif q.moving or o.moving: how = "past one who stands (%s)" % (o if q.moving else q).state
	var where := "crossing" if q.on or o.on else "kerb" if main.people.crowd and main.people.crowd.by_crossing(q) else "street"
	var what := "%s, %s%s%s" % [how, where, ", together" if q.band and q.band == o.band else "", ", nobody minds" if not q.minds and not o.minds else ""]
	meetings[what] = meetings.get(what, 0) + 1

func _count_greens(green: Dictionary, went: Array) -> void:
	var t := main.traffic
	if not main.signals.on: return
	for node: String in main.signals.spots:
		for w: Traffic.Way in t.into.get(node, []):
			var is_open := main.signals.open(node, w.a)
			if is_open and not green.has(w):
				green[w] = w.cars.filter(func(c): return c.v < 0.5 and c.d + 20 > w.length)
			elif not is_open and green.has(w):
				var n: int = green[w].size()
				if n > 2:
					went[0] += 1
					went[1] += n
					went[2] += green[w].filter(func(c): return not c in w.cars).size()
				green.erase(w)

## The sight whose waiting line somebody cut across with this step, or "". Those in line have to stay in their lane.
## there: b is where they stand now, not only a corner they went round since a.
func _through_line(q: People.Person, a: Vector2, b: Vector2, there := true) -> String:
	for id in main.people.places:
		var s: Array[Vector2] = main.people.places[id].slots
		if s.is_empty() or s[0].distance_to(b) > 20: continue
		var off := INF
		for i in s.size():
			var c := s[i]
			var d := s[i + 1] if i + 1 < s.size() else Vector2(Game.site(id).tail[0], Game.site(id).tail[1])
			off = minf(off, Geometry2D.get_closest_point_to_segment(b, c, d).distance_to(b))
			if i + 1 == s.size(): continue   # anybody may pass the open end
			if absf((b - a).normalized().cross((d - c).normalized())) < 0.3: continue
			var x = Geometry2D.segment_intersects_segment(a, b, c, d)
			# a step round a corner of the lane begins and ends on it, that is no crossing
			if x != null and minf(x.distance_to(c), x.distance_to(d)) > 0.05 and minf(x.distance_to(a), x.distance_to(b)) > 0.01: return id
		if there and q.state == "queue" and q.place == main.people.places[id] and off > 0.2: return id
	return ""

## How far a point is from the nearest place where people may walk.
func _off_by(p: Vector3) -> float:
	for r in range(1, 12):
		for k in 24:
			var v := Vector2.from_angle(TAU * k / 24) * r * 0.1
			var c := main.people.cell(p.x + v.x, p.z + v.y)
			if c >= 0 and main.people.ok[c] > 0: return r * 0.1
	return 9.0

## Squares a metre wide with three metres and more to walk on all around them: how many of them did somebody step on?
func _tell_room(trodden: Dictionary) -> void:
	var o := main.people
	var wide := 0
	var used := 0
	for z in range(floori(o.gz), floori(o.gz + o.gh * o.gs)):
		for x in range(floori(o.gx), floori(o.gx + o.gw * o.gs)):
			var at := Vector2(x + 0.5, z + 0.5)
			if range(8).any(func(k): return not o.dry_spot(at + Vector2.from_angle(k * PI / 4) * 1.5)): continue
			wide += 1
			if trodden.has(Vector2i(x, z)): used += 1
	print("room: %d of %d square metres in the middle of wide walks and squares were used, %.1f %%" % [used, wide, 100.0 * used / maxi(1, wide)])

var stressed := -1
func _stress(many: PackedStringArray, run: float) -> void:
	var now := int(main.clock / 15.0)
	if now == stressed: return
	var over := main.clock > run * 0.67
	if now == 1 or over != (stressed * 15.0 > run * 0.67):
		main.stress("people", 0 if over else int(many[0]))
		main.stress("cars", 0 if over else int(many[1]))
	stressed = now
	var t := main.traffic
	print("%3d s: %d people (%d tourists, room for %d), %d of %d cars on the road, %d arrived, %d gave up" % [main.clock, main.people.list.size(), Game.tourism.all.size(), main.people.mm.instance_count, t.driving, t.cars.size(), t.arrived, t.gave_up])
