extends Node
## Does the post box get every letter once, and a true report after each day? Runs in tools/check_cities.sh; prints what is wrong. Nothing is saved:
##   godot --headless --path . res://tools/check_post.tscn

var wrong := 0

func ok(what: String, right: bool) -> void:
	if right: return
	wrong += 1
	print("WRONG   ", what)

func _new_game() -> void:
	Game.w = Game.fresh_world()
	Game.w.seen = true
	Game.s = {}
	Game.enter("rome")

func _ids() -> Array: return Post.box().map(func(q): return q.id)

func _sum(q: Dictionary) -> float: return q.sites.reduce(func(a, x): return a + x[1], 0.0) + q.hotel + q.bar + q.rest + q.away

func _ready() -> void:
	Game.saving = false
	seed(7)
	# ---- there is a letter about everything, in both languages ----
	for id in Discovery.STEPS.keys() + Game.cities.keys().map(func(c): return "city_" + c): ok("a letter about %s" % id, Post.all.has(id))
	for id in Post.all:
		var q: Dictionary = Post.all[id]
		ok("%s: picture and both languages" % id, ResourceLoader.exists("res://icons/%s.svg" % q.icon) and q.title.size() == 2 and q.text.size() == 2 and q.text[0].split("\n\n").size() == q.text[1].split("\n\n").size())
		ok("%s: comes some time" % id, id == "box" or id in ["welcome", "stars", "gems", "night", "report"] or Discovery.STEPS.has(id) or Game.cities.has(id.trim_prefix("city_")))
	# ---- a new game: letters come one by one, each only once ----
	_new_game()
	Post._look = 0
	Post.tick(1.0)
	ok("at the start only the first two: %s" % str(_ids()), _ids() == ["city_rome", "welcome"] and Post.unread() == 2)
	Post.letter("welcome").read = true
	Post.drop("welcome")
	Game.s.levels[Game.sites[0]] = 10
	for i in 5:
		Discovery.tick(1.0)
		Post.tick(1.0)
	ok("a star brings two letters, and what was deleted stays away: %s" % str(_ids()), "stars" in _ids() and "guide" in _ids() and "welcome" not in _ids() and _ids().size() < 6)
	Post.letter("stars").read = true
	Post.drop_read()
	ok("only what was read is swept away", "stars" not in _ids() and "guide" in _ids())
	# ---- days ----
	for id in Game.sites.slice(0, 4): Game.s.levels[id] = 20
	Game.s.hotel = 2
	Game.day = 6 * 30.0
	Post.begin()
	var total := float(Game.s.total) - float(Post.today().total)
	var before := float(Game.s.total) - total
	for i in 720 * 3: Game.tick(1.0)
	var list := Post.reports()
	ok("three nights, three reports: %d" % list.size(), list.size() == 3)
	ok("the days have numbers: %s" % str(list.map(func(q): return q.day)), list.map(func(q): return int(q.day)) == [3, 2, 1])
	var sum := float(Game.s.total) - before - (float(Game.s.total) - float(Post.today().total))
	ok("together they are what was earned", absf(sum - list.reduce(func(a, q): return a + q.earned, 0.0)) < 0.5)
	for q in list:
		ok("day %d: the parts are the whole: %.1f of %.1f" % [q.day, _sum(q), q.earned], absf(_sum(q) - q.earned) < 0.5)
		ok("day %d: guests came and saw something" % q.day, q.came > 0 and q.visits > 0 and not q.sites.is_empty())
	ok("the letter about the report has come, and the one about the night", "report" in _ids() and "night" in _ids())
	# ---- time away: the day before ends, and the money counts ----
	for i in 60: Game.tick(1.0)
	Game.s.last = Game.now() - 3600.0
	Game._welcome_back(false)
	Game.tick(1.0)
	ok("an hour away ends the day", Post.reports().size() == 4 and Post.reports()[0].away > 0 and absf(_sum(Post.reports()[0]) - Post.reports()[0].earned) < 0.5)
	Post.drop_report("rome", 2)
	ok("one report is deleted, the others stay", Post.reports().map(func(q): return int(q.day)) == [4, 3, 1])
	for i in 720 * Post.KEEP: Game.tick(1.0)
	ok("no more than %d are kept: %d" % [Post.KEEP, Post.reports().size()], Post.reports().size() == Post.KEEP)
	# ---- another city has its own, and the letters are the same ----
	var letters := _ids()
	Game.enter("paris", true)
	Post._look = 0
	Post.tick(1.0)
	ok("Paris has no report yet, Rome keeps its own", Post.reports().is_empty() and Post.reports("rome").size() == Post.KEEP)
	ok("its letter comes, and all others are still there", _ids() == ["city_paris"] + letters)
	# ---- the save, as it comes back from the file ----
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Game.w))
	Game.w = kept
	Game.s = {}
	Game.enter("rome", true)
	for i in 800: Game.tick(1.0)
	ok("it goes on after loading", Post.reports().size() == Post.KEEP and _ids().slice(-letters.size()) == letters)
	# ---- a save from before there was a post box ----
	Game.w = Game.fresh_world()
	Game.w.erase("post")
	Game.w.known = ["guide", "festa"]
	var old := Game.fresh_city("rome").merged({"levels": {"trevi": 26}}, true)
	for k in ["reports", "today"]: old.erase(k)
	old.stats = {"visits": {"trevi": 5}, "total_visits": 5}
	Game.w.cities = {"rome": old}
	Game.s = {}
	Game.enter("rome")
	ok("an old save knows its letters, one is new: %s" % str(Post.box()), Post.unread() == 1 and _ids()[0] == "box" and "festa" in _ids() and "hall" not in _ids())
	print("ok      post box: %d letters" % Post.all.size() if wrong == 0 else "FAILED  post box: %d wrong" % wrong)
	get_tree().quit(int(wrong > 0))
