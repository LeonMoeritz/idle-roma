class_name Pictures extends RefCounted
## Pictures for checking, taken from the command line:
##   godot --path . -- shot=file.png hour=12 look=4 x=18 z=-21 dist=68 open=trevi run=20
## read_args() knows what each word does. Without shot=... nothing here does anything.

var main: Main
var simulation := Simulation.new()
var shot: Dictionary:      # the words of the command line
	get: return main.shot

## Before the city comes to life: hour, season, levels, where the camera stands.
func read_args() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		if q.size() == 2: shot[q[0]] = q[1]
	if not shot.has("shot"):
		shot.clear()
		return
	Game.saving = false
	if not shot.has("known"): Discovery.everything()      # known=festa,projects: only these are discovered (game/discovery.gd); known=none: a new game
	else: Game.w.known = [] if shot.known == "none" else Array(shot.known.split(","))
	seed(int(shot.get("seed", "7")))
	Plate.finest = shot.has("finest")                     # finest=1: one picture while the camera stands still with quality=high too
	Plate.on = not shot.has("noplate")                    # noplate=1: the real city also while the camera stands still, as when it moves (scripts/plate.gd)
	Quality.phone = shot.has("phone")                     # phone=1: as fine as on a phone or a tablet (scripts/quality.gd)
	if shot.has("quality"):                               # quality=low|medium|high: as the player has chosen it
		Game.w.quality = shot.quality
		main.quality.lame = false
		main.quality.choose.call_deferred(shot.quality)
	if shot.has("tilt"): main.camera.wish = float(shot.tilt)      # tilt=1.2: seen from so high up (radians)
	Look.on = not shot.has("nolook")                      # nolook=1: without mist, mirrored light and colour grading (scripts/look.gd)
	Look.force = float(shot.get("mist", -1))              # mist=0.04: so thick, whatever the hour
	Game.away = 0
	Game.day = float(shot.get("hour", "12")) * 30
	if shot.has("clock"): main.clock = float(shot.clock)      # clock=47: what moves with the time, such as the lamps on the towers (15 s a picture)
	main.preview = int(shot.get("look", "0"))
	main.mood.force = float(shot.get("snow", "0"))
	Game.year = float(shot.get("season", "1")) + 0.5
	if shot.has("lang"): Game.w.lang = shot.lang
	main.mood.tryst = shot.has("pair")
	main.weather.force = float(shot.get("rain", "0"))     # rain=1: a shower; begins=20: only after so many seconds
	if shot.has("begins"): main.weather.starts = float(shot.begins)
	elif shot.has("rain"): main.weather.begin()
	if shot.has("storm"):
		main.weather.force = 1
		main.weather.begin(true)         # storm=1: a thunderstorm, with a bolt in the picture; nobolt=1: without
	main.extras.refresh()
	Game.coins = float(shot.get("coins", "1234567"))      # coins=5000: so much money
	if shot.has("transit"):
		for t in Game.data.get("transit", []): Game.s.transit[t.id] = mini(int(shot.transit), Economy.transit_max(t.id))      # transit=6: every star everywhere
	if shot.has("buses"): Game.s.projects["bus"] = int(shot.buses)      # buses=5: the bus service with all its stars
	if shot.has("open"):
		for i in Game.sites.size(): Game.levels[Game.sites[i]] = [30, 26, 12, 10, 8, 5, 3, 1][i]
		if shot.has("level"): Game.levels[shot.open] = int(shot.level)      # level=120: that of the sight whose panel is open
	if shot.has("grades"):    # grades=1: the sights at different grades, from diamond down to not open yet
		for i in Game.sites.size(): Game.levels[Game.sites[i]] = [200, 100, 50, 25, 10, 1, 0, 0][i]
		if shot.has("world"):      # and the other cities too, one of each colour
			var level := [200, 100, 50, 25, 10, 1]
			for c in Game.cities:
				if c == Game.city or level.is_empty(): continue
				Game.w.cities[c] = Game.fresh_city(c)
				var l: int = level.pop_front()
				for id in Game.meta(c).order: Game.w.cities[c].levels[id] = l
	if shot.has("lines"):
		for id in Game.sites: if Economy.has_queue(id): Game.s.lines[id] = int(shot.lines)
	if shot.has("desks"):    # desks=1: second desks and fast lanes everywhere
		for id in Game.sites:
			if not Economy.has_queue(id): continue
			Game.s.desks[id] = 1
			if Economy.can_fast(id): Game.s.fast[id] = 1
			main.show_line(id)
	if shot.has("hotel"): Game.s.hotel = int(shot.hotel)      # hotel=3: the hotel with so many stars; panel=hotel opens its panel
	if shot.has("service"):  # service=2: the station at this level; call=arc: something happens there; send=help or rush: the crew is on its way
		Game.s.service = int(shot.service)
	if shot.has("call"):
		CityService.happen(shot.call)
		if shot.has("send"): CityService.choose(shot.send)
	SpecialGuests.always = float(shot.get("guests", "-1"))
	if shot.has("poster"):   # poster=trevi: the marketing manager is here (campaign= the level, 3 if left out) and has this sight on the poster; poster=none: hired, no sight chosen yet
		Game.w.marketing = {"level": int(shot.get("campaign", "3")), "city": Game.city, "since": Game.now()}
		Marketing.show(shot.poster)
	if shot.has("concierge"): Game.w.concierge = int(shot.concierge)      # concierge=2: hired, at this level; with guests=0.3 there are wishes soon; grant=1: and sees to them, one after the other
	if shot.has("hall"): Game.s.hall = int(shot.hall)      # hall=4: the town hall at this level, lab=2: the house of the specialist (0 = not built)
	if shot.has("lab"): Game.s.lab = int(shot.lab)
	if shot.has("have"):      # have=all or have=rome_eagle,p_chef: the player has these items; items=rome_eagle: these stand in the town hall; item=rome_eagle: its card is open
		for id in Items.all.keys() if shot.have == "all" else shot.have.split(","): Items.give(id)
	if shot.has("items"):
		Items.forget()
		for id in shot.items.split(","):
			if not Items.has(id): Items.give(id)
			if not Items.place(id): print("no place for ", id)
	main.ui.item = shot.get("item", "")
	main.ui.hall_page = shot.get("page", "items")      # page=album, with panel=hall
	if shot.has("visitor"): TownHall.invite("" if shot.visitor == "1" else shot.visitor)      # visitor=p_chef: waits at the town hall; visitor=1: somebody
	if shot.has("trip"):      # trip=1: out on the second journey; back=1: and back already; back=2: with what they found shown
		Specialist.start(int(shot.trip))
		if shot.has("back"): Game.s.trip.until = Game.now() - 1
		if shot.get("back", "") == "2": Specialist.collect()
	if shot.has("staff"): main.ui.staff = shot.staff      # with panel=staff: scrolls to manager, marketing or concierge
	if shot.has("tab"): main.ui.tab = shot.tab      # which page of Build: projects, transit, hall or decor
	Game.tourism.begin()      # as many tourists as belong to this hour and these sights
	for k in main.camera.now:
		if shot.has(k): main.camera.aim[k] = float(shot[k])
		main.camera.now[k] = main.camera.aim[k]
	shot.nth = int(shot.get("n", "0"))     # n counts the pictures from here on
	shot.n = 0
	shot.ms = 0.0

## Every frame: lets the city run at first, opens what was asked for, then takes the picture and quits.
func frame() -> void:
	shot.n += 1
	if shot.get("crew", "") == "drive" and shot.n > 2:       # keep up with the vehicle
		main.camera.aim.x = main.services.node.position.x; main.camera.aim.z = main.services.node.position.z
		main.camera.now.x = main.camera.aim.x; main.camera.now.z = main.camera.aim.z
	if shot.has("bare"): main.ui.visible = false      # bare=1: only the city, without menus and labels
	if shot.n == 2:
		if shot.has("buy"):   # projects are paid for as in the game
			Game.coins = 1e12
			for id in shot.buy.split(","): print("built ", id, " ", Economy.build(id), ", again ", Economy.build(id), ", income x", snappedf(Economy.city_mult(), 0.01))
			for k in main.camera.now:   # building moves the camera to the new thing: keep the picture that was asked for
				if shot.has(k): main.camera.aim[k] = float(shot[k]); main.camera.now[k] = main.camera.aim[k]
		if shot.has("improve"):   # improve=1: buys every star of the bus service
			Game.coins = 1e15
			for i in 7: print("bus service ", Economy.improve_bus(), ", level ", Economy.bus_level(), ", seats ", Economy.bus_seats(), ", room in town ", Game.tourism.city_cap(), ", transport ", Goals.count({"kind": "transport", "want": 5}), ", projects ", Goals.count({"kind": "projects", "want": 0}))
		if shot.has("stars"):   # stars=parking buys everything it has, one step after the other
			Game.coins = 1e15
			for i in 7: print("bought ", shot.stars, " ", Economy.build_transit(shot.stars), ", level ", Economy.transit_level(shot.stars), ", look ", main.transit.places[shot.stars].look, ", income x", snappedf(Economy.transit_mult(), 0.01))
		if shot.has("stay"):   # stay=1 buys every star of the hotel
			Game.coins = 1e15
			for i in 6: print("hotel ", Hotel.improve(), ", stars ", Hotel.level(), ", beds ", Hotel.beds(), ", a night costs ", Texts.fmt(Hotel.price()), ", left ", 1e15 - Game.coins)
		if shot.has("vip"):
			main.people.spawn_vip()
			main.vip_in = 999
		if shot.has("hire"): Game.s.guides[shot.hire] = 1
		if shot.has("drinks"):   # drinks=9 (with decor=rooftop, in the evening): so many tourists are up at the bar and about to pay
			for t: Tourism.Tourist in Game.tourism.all.filter(func(o): return o.body and o.state == "walk").slice(0, int(shot.drinks)):
				t.spent += 40.0
				Game.tourism.bar.book([t])
				t.goal = RooftopBar.PLACE
				Game.tourism.arrived(t)
				if t.body: main.people.put_at(t.body, main.people.xyz(t.body.path[0]))
		simulation.run(int(float(shot.get("run", "10")) / float(shot.get("step", "0.05"))))   # let the city run for a while first
		if shot.has("rose"):   # until Matteo sells one
			for i in 4000:
				simulation.run(1)
				if main.people.list.any(func(q): return q.buy > 0): break
		if shot.has("park"):   # until a car is on the ramp: park=up or park=down; with deck=3 (Bad Gastein): until one drives along the front of that deck
			simulation.run(4000, func(): return main.parking.guests.any(func(g): return g.state == shot.park and (g.s > 5.5 if not shot.has("deck") else main.parking.in_front(g, int(shot.deck)))))
			if shot.has("deck"): Engine.time_scale = 0      # it stays there for the picture
		if shot.has("arrive"):   # arrive=train or plane: until some of its passengers are on the way into the building; later=8: so many seconds after that
			var off := func(q): return q.trip and not q.hidden and q.leg > 0 and q.leg < q.porch - 3 and q.trip.mode == shot.arrive
			simulation.run(6000, func(): return main.people.list.filter(off).size() >= int(shot.get("many", "3")))
			print("getting off: ", main.people.list.filter(off).map(func(q): return q.pos.snappedf(0.1)))
			simulation.run(int(float(shot.get("later", "0")) / 0.05))
		if shot.has("rail"):   # rail=stands, brakes or leaves: until the first train (track=1: the second) does that; later=2: so many seconds on; film= and gap= for more pictures from there on
			var on: Array = [main.transit.trains, main.transit.runs, main.transit.meet].filter(func(l): return not l.is_empty())[0]
			var q = on[int(shot.get("track", "0"))]
			simulation.run(6000, func(): return q.t < 0)
			simulation.run(6000, func(): return q.t >= 0 and q.t >= {"brakes": q.run.arrives() - q.run.brake, "stands": q.run.arrives() + 2, "leaves": q.run.leaves()}[shot.rail])
			simulation.run(int(float(shot.get("later", "0")) / 0.05))
			Engine.time_scale = 0
		if shot.has("plane"):   # plane=30: until the plane is that many seconds into its round (scripts/flight.gd); with film= and gap= more pictures from there on
			simulation.run(20000, func(): return main.transit.second() >= float(shot.plane) and main.transit.second() < float(shot.plane) + 1)
			Engine.time_scale = 0
			main.ui.visible = false
		if shot.has("cabin"):   # cabin=1: until a guest is on the way up the Eiffel Tower; cabin=2: until two are
			simulation.run(6000, func(): return main.people.list.filter(func(p): return p.ride and p.ride.seat >= 0 and p.ride.to > 0 and p.pos.y > 3 and p.pos.y < 6.5).size() >= int(shot.cabin))
			print("lift: on the way up at ", main.people.list.filter(func(p): return p.ride and p.ride.seat >= 0).map(func(p): return p.pos))
		if shot.has("crew"):   # with service, call and send: until the crew is at work, or with crew=out, crew=back ...: until it does that
			var doing: String = "work" if shot.crew == "1" else shot.crew
			simulation.run(6000, func(): return main.services.state == doing and (doing != "work" or main.services.t < 6))
			var at: Vector3 = main.services.crew.position if doing == "work" else main.services.node.position
			main.camera.aim.x = at.x; main.camera.aim.z = at.z
			for k in main.camera.now: main.camera.now[k] = main.camera.aim[k]
		if shot.has("guest"):   # guests=0.3: that share of all who come are special; guest=king: until one of them stands somewhere, and look there
			var them := func(): return SpecialGuests.in_town().filter(func(t): return t.guest == shot.guest and t.body and t.body.state in ["queue", "look"] and not t.body.moving)
			simulation.run(4000, func(): return not them.call().is_empty())
			if not them.call().is_empty():
				var q: People.Person = them.call()[0].body
				q.want = main.camera.aim.az
				for c in [main.camera.aim, main.camera.now]: c.x = q.pos.x; c.z = q.pos.z
		if shot.has("vip") and main.people.vip:
			main.camera.aim.x = main.people.vip.pos.x; main.camera.aim.z = main.people.vip.pos.z; main.camera.aim.dist = 36
		if shot.has("scene"):   # scene=music, tip, market, dog, pigeons, umbrella (it opens; with begins=) or wet (under the eaves): the nearest of the small scenes to look at (scripts/scenes.gd), n=2 the third of them; fly=1: when they take off
			var sc := main.people.scenes
			var n: int = shot.nth
			simulation.run(4000, func():
				match shot.scene:
					"music": if sc.stages[n].plays == not shot.has("clap") and sc.audience(sc.stages[n]).size() > 2: shot.who = sc.stages[n].who
					"tip": for q in sc.stages: if q.tip and q.tip.rest.stage == 1: shot.who = q.tip
					"market": if sc.stalls[n].cart.sold > 1: shot.who = sc.stalls[n].cart.seller
					"dog": for d in sc.dogs: if int(d.color.a) == int(shot.get("does", "0")) and (d.color.a or d.who.moving): shot.who = d
					"umbrella": for q in main.people.list: if q.opened == 0 and Weather.rain > 0.02 + 0.3 * q.own and q.brolly >= 0 and q.state == "walk" and q.moving and not q.on: shot.who = q
					"waits": for q in main.people.list: if q.end and not q.moving and q.held > 1.5 and q.held < 4 and (q.opened == 1 or Weather.rain == 0): shot.who = q      # at a kerb
					"wet":       # somebody under the eaves: comes=1 on the way there
						var there := main.people.list.filter(func(q): return q.rest and q.rest.seat and q.rest.seat.kind == Life.SHELTER and q.rest.stage == (0 if shot.has("comes") else 1))
						if there.size() > n: shot.who = there[n]
					"pigeons":
						var f := sc.flocks[n]
						var from: Vector3 = f.birds[0].msg.basis.x
						if f.spot >= 0 and (main.clock < f.lands) == shot.has("fly") and (not shot.has("fly") or Glide.part(f.birds[0].msg, main.clock) < 0.1 and from.y < 1):
							main.camera.aim.x = from.x
							main.camera.aim.z = from.z
							return true
				return shot.has("who"))
			if shot.has("film"): Engine.time_scale = 0
		if shot.has("find"):   # find=couple, family or tour: such a group on its way; find=cafe, bench, photo or ice: somebody who takes such a break, seen from the front; act=5: about to sit down, see life.gd
			var what: int = ["cafe", "bench", "photo", "ice", "pose"].find(shot.find)
			simulation.run(4000, func():
				var all := main.people.bands.all.filter(func(b): return b.kind == shot.find and b.people.size() > (4 if b.kind == "tour" else 1) and b.people.all(func(q):
					return q.moving and q.leg > 2 and q.state == b.people[0].state and q.pos.distance_to(b.people[0].pos) < 5)).map(func(b): return b.people[-1 if b.kind == "tour" else 0]) if what < 0 else  main.people.list.filter(func(q): return (int(q.looks.a) & Life.ICE and q.moving if what == Life.CART else q.rest and q.rest.stage == 1 and q.rest.seat.kind == what and (not shot.has("act") or q.rest.acts and int(q.rest.acts[0][1]) == int(shot.act) and q.t < 0.35)))
				if not all.is_empty():
					shot.who = all[0]
					if shot.has("film"): Engine.time_scale = 0         # it goes on between the pictures only
					elif shot.who.rest: shot.who.t = 99.0      # until the picture is taken
				return not all.is_empty())
		if shot.has("bus"):   # look at a bus, best one that is at a stop
			var all := main.traffic.cars.filter(func(c): return c.loop and c.pos != Vector2.INF)
			all.sort_custom(func(a, b): return a.dwell > b.dwell)
			if not all.is_empty():
				main.camera.aim.x = all[0].pos.x; main.camera.aim.z = all[0].pos.y
		if shot.has("check"):
			_dump_triangles()
			main.get_tree().quit()
			return
		if DisplayServer.get_name() == "headless":   # nothing is drawn, so there is no picture to take: only the simulation counts
			for fault in simulation.faults: printerr("FAILED: ", fault)
			main.get_tree().quit(0 if simulation.faults.is_empty() else 1)
			return
		if shot.has("rich"):   # long numbers, a party and the frame rate: the fullest top bar there is
			Game.s.coins = float(shot.rich)
			Game.w.gems = 1250
			Game.w.festa = 754.0
			Game.tourism.book.shown["c:" + Game.sites[0]] = float(shot.rich) / 7 / Game.tourism.price(Game.sites[0])
			main.ui.show_fps = true
		if shot.has("open") and Game.sites.has(shot.open): main.ui.open(shot.open)   # open=1 only raises every sight
		if shot.has("news"):   # news=transit: just discovered (with known= the others); early=hall: tapped too early
			Discovery._learn(shot.news)
			Game.w.unseen = [shot.news]
		if shot.has("early"): main.ui._later(shot.early)
		if shot.has("tab"): main.ui.tab = shot.tab
		if shot.has("page"): main.ui.page = shot.page      # with panel=settings: game, graphics, help or dev, there also dev=city, progress or speed
		if shot.has("dev"): main.ui.dev = shot.dev
		if shot.has("figure"): main.ui.show_figures(shot.figure)      # figure=overview: that page of the statistics
		if shot.has("post"):      # post=letters or reports, with mail=festa: this letter is open, or mail=1: the report of that day; every letter is there, and of the city what days=3 days have brought
			for id in Post.all: if id not in Game.w.post.sent: Post.send(id, Game.w.post.sent.size() < 20)
			for i in int(shot.get("days", "0")):
				Post.today().t = Post.LEAST
				Post.today().away = 120.0 * i
				for id in Game.sites.filter(func(q): return Economy.lv(q)):
					var n := randi_range(20, 90)
					Game.s.stats.visits[id] = int(Game.s.stats.visits.get(id, 0)) + n
					Game.s.stats.came += n
					Economy.earn(n * 12.0)
					Post._count_site(id, n * 11.0)
				Economy.earn(120.0 * i)
				Game.s.stats.skipped[Game.sites[-1]] = int(Game.s.stats.skipped.get(Game.sites[-1], 0)) + 34
				Post.close_day()
			if shot.has("visited"): for c in Game.cities: if not Game.w.cities.has(c): Game.w.cities[c] = Game.fresh_city(c)      # visited=1: the player has been in every city
			main.ui.post_page = shot.post
			main.ui.mail = shot.get("mail", "")
			main.ui.show_panel("post")
			if shot.has("scroll"): main.ui.sheet_goal = float(shot.scroll)      # scroll=400: so far down
		if shot.has("panel"): main.ui.show_panel(shot.panel)
		if shot.has("perf"): main.add_child(PerfTest.new(main))      # perf=1: the speed test of the developer page, printed; then the game ends
		if shot.has("swing"): main.add_child(Swing.new(main))      # swing=1: does the light change while the camera goes round? Printed; then the game ends
		if shot.has("watch"): main.ui.toggle_watch()      # watch=1: the lights on all tourists (scripts/watch.gd)
		if shot.has("world"):
			main.ui.world.open()
			if shot.has("pick"): main.ui.world.pick(shot.pick)
			if shot.has("lon"): main.globe.t_yaw = -deg_to_rad(float(shot.lon)); main.globe.t_pitch = deg_to_rad(float(shot.get("lat", "10"))); main.globe.yaw = main.globe.t_yaw; main.globe.pitch = main.globe.t_pitch      # lon=-90 lat=20: this side of the Earth
		if shot.has("go") and Game.city != shot.go:
			Game.w.openAll = true
			main.ui.world.open()
			main.travel(shot.go)
		for k in main.camera.now: main.camera.now[k] = main.camera.aim[k]
	if shot.has("cabin"):     # so much time has passed that the city has moved the camera
		for k in main.camera.now: if shot.has(k): main.camera.now[k] = float(shot[k]); main.camera.aim[k] = main.camera.now[k]
	if shot.has("nohud"): main.ui.visible = false         # nohud=1: only the city, without buttons and labels
	if shot.has("who"):
		for k in ["x", "z"]: main.camera.aim[k] = shot.who.pos[k]
		main.camera.aim.az = shot.who.ry + float(shot.get("turn", "0.4"))
		for k in main.camera.now: main.camera.now[k] = main.camera.aim[k]
	if shot.has("beside"): _beside()
	if main.flying: return
	if shot.n == clampi(int(shot.get("frames", "90")) - 6, 1, 30): shot.t0 = Time.get_ticks_usec()   # real time: the frame delta stops at 8 physics steps
	if shot.has("storm") and shot.n == 60 and not shot.has("nobolt"):
		main.weather.lightning.held = true
		main.weather.strike()
	if shot.has("perf") or shot.has("swing"): return
	if shot.n < int(shot.get("frames", "90")): return      # frames=12: sooner, for a computer without a graphics card
	shot.ms = (Time.get_ticks_usec() - shot.t0) / 1000.0
	var vp := main.get_viewport()
	print("drawn: picture %d triangles / %d calls, shadows %d triangles / %d calls" % [vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME), vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME), vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	if shot.has("film"):   # film=8 gap=0.15: so many pictures, so many seconds apart: <name>_0.png ...
		var k: int = shot.get("taken", 0)
		main.get_viewport().get_texture().get_image().save_png(shot.shot.replace(".png", "_%d.png" % k))
		shot.taken = k + 1
		shot.n = 70
		if shot.has("sun"):      # sun=1 with film=8 gap=0: the way of the sun while the camera rests, 20 frames from picture to picture
			Quality.lame = false
			Game.day += 1.0
			print("picture %d: hour %.2f, sun %.2f degrees behind, %d steps, resting %s, faded %.2f" % [k, Game.hour(), main.sunlight._behind(), main.sunlight.turned, main.plate.shown, main.plate.fade])
		if shot.taken < int(shot.film):
			simulation.run(roundi(float(shot.get("gap", "0.15")) / float(shot.get("step", "0.05"))))
			return
	if shot.has("views"):   # views=x,z,dist,turned;x,z,...: one picture of each, <name>_0.png ..., all from one start of the game; boat0,dist,turned looks at a boat
		var all: PackedStringArray = shot.views.split(";")
		var k: int = shot.get("taken", -1)
		if k >= 0: main.get_viewport().get_texture().get_image().save_png(shot.shot.replace(".png", "_%d.png" % k))
		shot.taken = k + 1
		if shot.taken < all.size():
			var v := all[shot.taken].split_floats(",")
			if all[shot.taken].begins_with("boat"):      # boat0,dist,turned: where that boat is now
				var b: Vector3 = main.extras.boats[int(all[shot.taken][4])].position
				v = PackedFloat64Array([b.x, b.z, v[1], v[2]])
			for i in v.size(): main.camera.aim[["x", "z", "dist", "az"][i]] = v[i]
			if shot.has("within"): main.camera.limit()      # within=1: only as far as a player gets
			for i in main.camera.now: main.camera.now[i] = main.camera.aim[i]
			shot.n = int(shot.get("frames", "90")) - int(shot.get("rest", "6"))      # until everything is drawn at the new place; rest=30: until the city is shown as one picture (Plate)
			return
		main.get_tree().quit()
		return
	main.get_viewport().get_texture().get_image().save_png(shot.shot)
	print("frame %.2f ms, script %.2f ms, people %d, cars %d, draw calls %d, triangles %d" % [shot.ms / 60, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, main.people.list.size(),
		main.traffic.cars.filter(func(c): return not c.segs.is_empty()).size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	main.get_tree().quit()

## beside=turned,tilt,dist or beside=turned,tilt,dist,along,up,across: the camera stands beside the plane (turned: 0 = seen from the side of the runway that looks
## away from town), or with six numbers beside a fixed spot in the frame of the airport. wide=28: degrees of the picture. Needs noplate=1
func _beside() -> void:
	var v: PackedFloat64Array = shot.beside.split_floats(",")
	var frame: Transform3D = main.transit.places.airport.tr
	var at: Vector3 = frame * Vector3(v[3], v[4], v[5]) if v.size() > 3 else main.transit.plane.position + Vector3.UP if main.transit.plane else frame.origin
	var cam := main.camera
	for q in [cam.aim, cam.now]: q.x = at.x; q.z = at.z; q.dist = v[2]
	cam.place(0)
	cam.eye.look_at_from_position(at + frame.basis * Vector3(sin(v[0]) * cos(v[1]), sin(v[1]), cos(v[0]) * cos(v[1])) * v[2], at)
	cam.eye.near = maxf(0.5, v[2] * 0.08)
	cam.eye.far = 500
	cam.eye.size = 2 * cam.eye.near * tan(deg_to_rad(float(shot.get("wide", "28"))) / 2)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(v[2] + 40, v[2] + 260))
	Glide.look(cam.eye, cam.size(), at.y)

## check=<file>: every placed thing of the scene as triangles, for tools/scene_check.py (things inside houses, floating, sunk).
func _dump_triangles() -> void:
	var things := []   # [name, mesh, where]
	for c in main.get_children():
		if c.name == "Town":
			for t: MeshInstance3D in c.get_children(): things.append(["town " + str(t.name), t.mesh, t.global_transform])
	for id in main.sites:
		var v: Main.Site = main.sites[id]
		if v.body.mesh: things.append(["site " + id, v.body.mesh, v.body.global_transform])
	var stack: Array[Node] = [main.transit, main.parking, main.extras, main.signals, main.night, main.traffic]
	for c in main.get_children(): if c is MeshInstance3D: stack.append(c)
	for id in main.sites: stack.append(main.sites[id].node)
	var seen := {}
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if seen.has(n): continue
		seen[n] = 1
		if n is MeshInstance3D and n.mesh and n.is_visible_in_tree() and not (n.get_parent() and n.get_parent().name == "Town"):
			if n in main.sites.values().map(func(v): return v.body): continue
			things.append([str(n.get_parent().name) + "/" + n.mesh.resource_path.get_file(), n.mesh, n.global_transform])
	for c in main.get_children():
		if c is MultiMeshInstance3D and c.multimesh and c.multimesh.mesh and c.multimesh.mesh.resource_path != "":
			for i in c.multimesh.instance_count: things.append(["%s #%d" % [c.multimesh.mesh.resource_path.get_file(), i], c.multimesh.mesh, c.multimesh.get_instance_transform(i)])
	var f := FileAccess.open(shot.check, FileAccess.WRITE)
	var names := []
	for th in things:
		var m: Mesh = th[1]
		var xf: Transform3D = th[2]
		var out := PackedFloat32Array()
		for si in m.get_surface_count():
			var a := m.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else range(v.size())
			for k in idx:
				var p := xf * v[k]
				out.append(p.x); out.append(p.y); out.append(p.z)
		f.store_32(out.size() / 9)
		f.store_buffer(out.to_byte_array())
		names.append(th[0])
	FileAccess.open(shot.check + ".json", FileAccess.WRITE).store_string(JSON.stringify(names))
	print("dumped ", things.size(), " things")
