class_name Post extends Object
## The post box. Letters explain what is new, each once, and belong to the whole game; reports say what a day has brought and belong to
## one city. Both can be read and thrown away. What is in it is drawn by ui/panels/post_panel.gd.
## The letters are in data/letters.json, kept by hand in both languages; when each one comes: due().
## A new system (discovery.gd) or a new city needs a letter: tools/check_post.gd says so.
## Saved for the whole game: Game.w.post = {box = [{id, read}], the newest first, sent = every id that ever came}, and per city
## Game.s.reports = the last KEEP of them, the newest first, and Game.s.today = what has been counted of the day that is running.

const KEEP := 7              # reports in each city; the oldest goes when a new one comes
const LEAST := 30.0          # seconds, an hour of the game: whoever only looked in gets no report, those minutes count for the next one
const NIGHT := 19.0          # when the letter about the night comes
const FULL := 10             # guests turned away at one sight before the report speaks about it
const SAD := 0.5             # and how low the mood has to be

static var all := {}         # id -> letter, in the order of the file
static var _look := 0.0
static var _hour := -1.0
static var _over := false    # midnight has passed while nobody was there

static func _static_init() -> void:
	for q in JSON.parse_string(FileAccess.get_file_as_string("res://data/letters.json")).letters: all[q.id] = q

## Everything that is paid for passes through these signals; called once by Game.
static func listen() -> void:
	Game.paid.connect(func(id, c): _count_site(id, c))
	Game.collected.connect(func(id, c): _count_site(id, c))      # out of the fountain
	Game.slept.connect(func(c): today().hotel += c)
	Game.tipped.connect(func(_t, c): today().bar += c)

static func _count_site(id: String, c: float) -> void: today().sites[id] = float(today().sites.get(id, 0.0)) + c

# ---- letters ----
static func box() -> Array: return Game.w.post.box
static func title_of(id: String) -> String: return all[id].title[int(Game.lang == "de")]
static func text_of(id: String) -> String: return all[id].text[int(Game.lang == "de")]
static func letter(id: String) -> Dictionary:
	for q in box(): if q.id == id: return q
	return {}

## Is it time for this one? Named like a step of discovery.gd it comes with that, as city_<id> on the first visit there.
static func due(id: String) -> bool:
	if Discovery.STEPS.has(id): return id in Game.w.known
	if id.begins_with("city_"): return Game.w.cities.has(id.trim_prefix("city_"))
	match id:
		"welcome": return true
		"stars": return Economy.stars() > 0
		"gems": return not Game.s.quests.is_empty() or not Goals.ready().is_empty()
		"night": return Game.hour() >= NIGHT
		"report": return Game.w.cities.values().any(func(q): return q.get("reports", []).size() > 0)
	return false      # (box: only for whoever played before there was a post box, see settle)

static func send(id: String, read := false) -> void:
	Game.w.post.sent.append(id)
	box().push_front({"id": id, "read": read})

## A save from before there was a post box: everything it knows is there to look up, but only one letter is new.
static func settle() -> void:
	Game.w.post = {"box": [], "sent": []}
	for id in all: if due(id): send(id, true)
	send("box")

static func drop(id: String) -> void: Game.w.post.box = box().filter(func(q): return q.id != id)
static func drop_read() -> void: Game.w.post.box = box().filter(func(q): return not q.read)

# ---- reports ----
static func reports(c := Game.city) -> Array: return Game.saved(c).get("reports", [])
static func report(c: String, day: int) -> Dictionary:
	for q in reports(c): if int(q.day) == day: return q
	return {}
static func drop_report(c: String, day: int) -> void: Game.saved(c).reports = reports(c).filter(func(q): return int(q.day) != day)
static func drop_reports(c: String) -> void: Game.saved(c).reports = []

static func new_letters() -> int: return box().filter(func(q): return not q.read).size()
static func new_reports(c: String) -> int: return reports(c).filter(func(q): return not q.read).size()
static func unread() -> int: return Game.w.cities.keys().reduce(func(n, c): return n + new_reports(c), new_letters())

static func today() -> Dictionary: return Game.s.today

## A new day: from here on it counts. The numbers of the statistics only ever grow, so what they are now is taken away at the end.
static func _begin_day(day: int) -> void:
	var st: Dictionary = Game.s.stats
	Game.s.today = {"day": day, "t": 0.0, "coins": Game.s.coins, "total": Game.s.total, "stars": Economy.stars_in(Game.city), "came": int(st.came), "nights": int(st.nights),
		"visits": st.visits.duplicate(), "skipped": st.skipped.duplicate(), "sites": {}, "hotel": 0.0, "bar": 0.0, "away": 0.0, "away_for": 0.0}

## A city comes on screen.
static func begin() -> void:
	_hour = -1.0
	_over = false
	if today().is_empty(): _begin_day(1)

## The city was left alone for so many seconds. The day ends with the next tick if midnight was among them.
static func alone(gap: float) -> void: if gap > Game.day: _over = true
static func away(gap: float, c: float) -> void:
	today().away += c
	today().away_for += gap

static func _grown(k: String) -> Dictionary:
	var out := {}
	var now: Dictionary = Game.s.stats[k]
	for id in now:
		var n := int(now[id]) - int(today()[k].get(id, 0))
		if n > 0: out[id] = n
	return out

static func close_day() -> void:
	var d := today()
	var earned := float(Game.s.total) - float(d.total)
	var came := int(Game.s.stats.came) - int(d.came)
	if float(d.t) < LEAST and float(d.away) <= 0 or earned <= 0 and came == 0: return
	var visits := _grown("visits")
	var sites := []
	var rest := earned - float(d.hotel) - float(d.bar) - float(d.away)
	for id in Game.sites:
		var c := float(d.sites.get(id, 0.0))
		rest -= c
		if c > 0 or visits.has(id): sites.append([id, c, visits.get(id, 0)])
	sites.sort_custom(func(a, b): return a[1] > b[1])
	var full := ["", 0]      # where most were turned away
	var skipped := _grown("skipped")
	for id in skipped: if skipped[id] > full[1]: full = [id, skipped[id]]
	var before: Array = reports()
	Game.s.reports = [{"day": int(d.day), "read": false, "season": int(Game.year) % 4, "earned": earned, "before": float(before[0].earned) if before else 0.0,
		"sites": sites, "hotel": float(d.hotel), "nights": int(Game.s.stats.nights) - int(d.nights), "bar": float(d.bar), "away": float(d.away), "away_for": float(d.away_for), "rest": maxf(0.0, rest),
		"came": came, "visits": visits.values().reduce(func(a, b): return a + b, 0), "full": full, "mood": Happiness.mood(),
		"stars": Economy.stars_in(Game.city) - int(d.stars), "spent": maxf(0.0, float(d.coins) + earned - Game.s.coins), "coins": Game.s.coins}] + before.slice(0, KEEP - 1)
	_begin_day(int(d.day) + 1)

## What the player could do about it, or "".
static func advice(q: Dictionary, c: String) -> String:
	if int(q.full[1]) >= FULL and Game.meta(c).sites.has(q.full[0]):
		return Game.t("%s was too full for %d guests. More levels make room there, and so does a better waiting line.") % [Texts.site_in(c, q.full[0]), int(q.full[1])]
	if float(q.mood) < SAD and Discovery.knows("interest"): return Game.t("Your guests were not happy. The statistics say why: Public interest.")
	return ""

static func tick(dt: float) -> void:
	var h := Game.hour()
	if _over or _hour - h > 12: close_day()      # past midnight
	_over = false
	_hour = h
	today().t += dt
	_look -= dt
	if _look > 0: return
	_look = 1.0
	for id in all: if id not in Game.w.post.sent and due(id): send(id)
