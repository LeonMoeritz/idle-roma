class_name Texts extends Object
## Names and texts of the city in the chosen language, and how numbers and times are written.
## Single words and sentences of the menus: Game.t("Back"). The German ones are in data/de.json.

const UNITS := ["", "K", "M", "B", "T", "aa", "ab", "ac", "ad", "ae", "af", "ag", "ah", "ai", "aj", "ak"]

## The German words of a city, nothing if English is spoken.
static func _words(c := Game.city) -> Dictionary:
	return Game.de.get("cities", {}).get(c, {}) if Game.lang == "de" else {}

static func city_name(c := Game.city) -> String: return str(_words(c).get("name", Game.meta(c).name))

static func city_tagline(c := Game.city) -> String: return str(_words(c).get("tagline", Game.meta(c).tagline))

static func city_text(c := Game.city) -> String: return str(_words(c).get("text", Game.meta(c).text))

static func stage_name(i: int, c := Game.city) -> String:
	var list: Array = _words(c).get("stages", [])
	return str(list[i]) if i < list.size() else str(Game.meta(c).stages[i])

static func site_name(id: String) -> String:
	return str(_words().get("sites", {}).get(id, {}).get("name", Game.site(id).name))

static func site_fact(id: String) -> String:
	return str(_words().get("sites", {}).get(id, {}).get("fact", Game.site(id).fact))

static func project_name(p: Dictionary) -> String:
	return str(_words().get("projects", {}).get(p.id, {}).get("name", p.name))

static func project_text(p: Dictionary) -> String:
	return str(_words().get("projects", {}).get(p.id, {}).get("text", p.text))

## What a project is good for: some work by themselves, only the others raise all income (mult in tools/web/js/data.js).
static func project_use(p: Dictionary) -> String:
	match p.id:
		"gelato", "lights": return Game.t("Tourists stop here on their way and spend extra money.")
		"bus": return Game.t("Long ways take less time, and more tourists fit into town.")
	return Game.t("All income x%s.") % str(p.mult)

static func transit_name(t: Dictionary) -> String: return str(_words().get("transit", {}).get(t.id, {}).get("name", t.name))

static func transit_text(t: Dictionary) -> String: return str(_words().get("transit", {}).get(t.id, {}).get("text", t.text))

static func goal_text(txt: String) -> String:
	return str(_words().get("goals", {}).get(txt, Game.t(txt)))

static func vip_name(cap := false) -> String:
	var k := "cap" if cap else "name"
	return str(_words().get("vip", {}).get(k, Game.data.vip[k]))

static func bubble_lines(kind: String) -> Array:
	if kind == "roses": return [Game.t("Una rosa, signora?"), Game.t("Fresh roses! Bellissime!"), Game.t("A rose for amore?"), Game.t("Ciao bella, a rose?")]
	if Game.lang == "de":
		if kind == "queue": return Game.de.get("world", {}).get("queue", Game.data.queue)
		return _words().get(kind, Game.data.city[kind])
	return Game.data.queue if kind == "queue" else Game.data.city[kind]

static func fmt(n: float) -> String:
	if n < 1000: return "%.1f" % n if n < 10 and fmod(n, 1) > 0.05 else str(floori(n))
	var u := mini(UNITS.size() - 1, floori(log(n) / log(1000) + 1e-9)); var v := n / pow(1000, u)
	return (str(floori(v)) if v >= 100 else str(floorf(v * 10) / 10) if v >= 10 else str(floorf(v * 100) / 100)).trim_suffix(".0") + UNITS[u]

static func fmt_time(sec: float) -> String:
	var s_int := ceili(sec); var h := s_int / 3600; var m := (s_int / 60) % 60
	return Game.t("%dh %dm") % [h, m] if h else Game.t("%dm %02ds") % [m, s_int % 60] if m else Game.t("%ds") % s_int

static func clock_text(h: float) -> String: return "%d:00" % (int(h) % 24)
