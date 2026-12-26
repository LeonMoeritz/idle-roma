extends Node
## Does a new game open step by step? Little at the start, more as the stars come, each thing at once when there are enough, the town hall late, and nobody
## loses what they have. Runs in tools/check_cities.sh; prints what is wrong. Nothing is saved:
##   godot --headless --path . res://tools/check_discovery.tscn

var wrong := 0

func ok(what: String, right: bool) -> void:
	if right: return
	wrong += 1
	print("WRONG   ", what)

func _stars(n: int) -> void:      # so many stars, spread over the sights
	for id in Game.sites: Game.s.levels[id] = 0
	Game.s.levels[Game.sites[0]] = 1
	for id in Game.sites:
		var here := mini(n, 5)
		if here: Game.s.levels[id] = Economy.STAR_LEVELS[here - 1]
		n -= here

func _wait(seconds: float) -> void:
	for i in int(seconds): Discovery.tick(1.0)

func _ready() -> void:
	Game.saving = false
	var news: Array = []
	Game.discovered.connect(func(id): news.append(id))
	Game.w = Game.fresh_world()
	Game.s = {}
	Game.enter("rome")
	_wait(100)
	ok("a new game knows nothing yet: %s" % str(Game.w.known), Game.w.known.is_empty())
	ok("there are goals all the same", Goals.open().size() >= 3)
	var before := 0
	for id in Discovery.STEPS:
		ok("%s comes some stars after the one above it" % id, before == 0 or Discovery.STEPS[id].stars >= before + Discovery.APART)
		before = Discovery.STEPS[id].stars
		_stars(before - 1)
		_wait(2)
		ok("%s is not there with %d stars" % [id, before - 1], not Discovery.knows(id))
		_stars(before)
		_wait(1)
		ok("%s is there with %d" % [id, before], Discovery.knows(id))
	for c in Game.cities: ok("the world is there before %s opens" % c, Game.meta(c).stars == 0 or Game.meta(c).stars >= Discovery.STEPS.world.stars)
	ok("news about everything with a name, in this order: %s" % str(news), news == Discovery.STEPS.keys().filter(func(id): return Discovery.step(id).has("name")) and Game.w.unseen == news)
	for id in Discovery.STEPS:
		var q := Discovery.step(id)
		if q.has("name"): ok("picture and German words of %s" % id, ResourceLoader.exists("res://icons/%s.svg" % q.icon) and Game.de.ui.has(q.name) and Game.de.ui.has(q.text))
	# many stars at once: everything is there at once
	news.clear()
	Game.w = Game.fresh_world()
	Game.s = {}
	Game.enter("rome")
	_stars(40)
	_wait(1)
	ok("all at once: %s" % str(Game.w.known), Discovery.STEPS.keys().all(Discovery.knows) and Game.w.unseen == news)
	ok("no goal about what is not known", Goals.open().all(func(o): return Discovery.goal(o.q.kind)))
	# a jump on the developer page: known without news
	news.clear()
	Game.w = Game.fresh_world()
	Game.s = {}
	Game.enter("rome")
	_stars(7)
	Discovery.catch_up()
	ok("but no more than the stars are enough for", Discovery.knows("world") and not Discovery.knows("transit") and news.is_empty())
	# a save from before
	Game.w = Game.fresh_world()
	Game.w.erase("known")
	Game.w.erase("unseen")
	Game.w.manager = 1
	Game.w.cities = {"rome": Game.fresh_city("rome").merged({"hall": 2, "levels": {"trevi": 51}}, true)}
	Game.s = {}
	news.clear()
	Game.enter("rome")
	ok("an old save keeps what it uses: %s" % str(Game.w.known), Discovery.knows("hall") and Discovery.knows("manager") and Discovery.knows("projects") and not Discovery.knows("lab") and news.is_empty() and Discovery.unseen().is_empty())
	print("ok      discovery: %d steps" % Discovery.STEPS.size() if wrong == 0 else "FAILED  discovery: %d wrong" % wrong)
	get_tree().quit(int(wrong > 0))
