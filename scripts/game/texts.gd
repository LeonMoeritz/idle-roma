class_name Texts extends Object
## Names and texts of the city in the chosen language, and how numbers and times are written.
## Single words and sentences of the menus: Game.t("Travel"). The German ones are in data/de.json.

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

## A sight of any city, also of one that is not on screen.
static func site_in(c: String, id: String) -> String:
	return str(_words(c).get("sites", {}).get(id, {}).get("name", Game.meta(c).sites[id].get("name", id)))

static func site_fact(id: String) -> String:
	return str(_words().get("sites", {}).get(id, {}).get("fact", Game.site(id).fact))

static func project_name(p: Dictionary) -> String:
	return str(_words().get("projects", {}).get(p.id, {}).get("name", p.name))

static func transit_name(t: Dictionary) -> String: return str(_words().get("transit", {}).get(t.id, {}).get("name", t.name))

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

## Up to 99,999 every digit is written, after that it gets shorter: 125K, 1.25M. In German 99.999 and 1,25M.
static func fmt(n: float) -> String:
	var out := _english(n)
	return out.replace(",", "_").replace(".", ",").replace("_", ".") if Game.lang == "de" else out

## A price somebody pays: with cents as long as they matter.
static func money(n: float) -> String:
	if n >= 99.995 or absf(n - roundf(n)) < 0.005: return fmt(roundf(n))
	return ("%.2f" % n).replace(".", "," if Game.lang == "de" else ".")

static func _english(n: float) -> String:
	if n < 1000: return "%.1f" % n if n < 10 and fmod(n, 1) > 0.05 else str(floori(n))
	if n < 100000: return "%d,%03d" % [floori(n / 1000), floori(n) % 1000]
	var u := mini(UNITS.size() - 1, floori(log(n) / log(1000) + 1e-9)); var v := n / pow(1000, u)
	return (str(floori(v)) if v >= 100 else str(floorf(v * 10) / 10) if v >= 10 else str(floorf(v * 100) / 100)).trim_suffix(".0") + UNITS[u]

static func fmt_time(sec: float) -> String:
	var s_int := ceili(sec); var h := s_int / 3600; var m := (s_int / 60) % 60
	return Game.t("%dh %dm") % [h, m] if h else Game.t("%dm %02ds") % [m, s_int % 60] if m else Game.t("%ds") % s_int

## "in 12m": when there will be money enough. Rounded, so that it does not flicker; nothing if it takes more than a day.
static func soon(sec: float) -> String:
	if sec <= 0 or sec >= 86400: return ""
	return Game.t("in %s") % (Game.t("%ds") % (ceili(sec / 10) * 10) if sec <= 50 else Game.t("%dm") % ceili(sec / 60) if sec <= 3540 else Game.t("%dh") % roundi(sec / 3600))

## A stretch of time in hours of the game, which the clock at the top shows.
static func fmt_hours(sec: float) -> String: return Game.t("%s h") % ("%.1f" % (sec / float(Game.data.day.hour))).replace(".", "," if Game.lang == "de" else ".")

static func clock_text(h: float) -> String: return "%d:00" % (int(h) % 24)
