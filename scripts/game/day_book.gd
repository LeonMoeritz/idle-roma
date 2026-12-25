class_name DayBook extends RefCounted
## What a city does in a day: everything the menus show "per day" comes from here. One day of the game is 24 of its hours, 12 minutes.
## Every key (the takings of a sight, its visits, the nights in the hotel ...) has one number for each hour of the day, the last one
## that was counted. Together they are a whole day, so the number does not jump between noon and midnight.
## Money is not kept as money but in tickets (coins compared with the price at that moment): multiplied with the price of
## today, an upgrade shows at once and not only a day later.
## Until a whole day has been counted the rest is worked out: `when` says how much of it usually falls into each hour.
## Kept in the save: Game.s.stats.book = {key: 24 numbers, -1 = not counted yet}.

const LEAST := 0.05          # share of a day that has to be known at least, so the very first ticket does not count as a rush
const ENOUGH := 0.3          # so much of an hour has to be counted before it stands for the whole hour

var hours := {}              # key -> 24 numbers, those of the save
var shown := {}              # key -> per day, brought up to date once a second
var when := {}               # key -> 24 weights
var _now := {}               # key -> counted in the hour that is running
var _spent := {}             # key -> and for how much of that hour
var _hour := -1

func _init(saved := {}) -> void: hours = saved

func add(key: String, n := 1.0) -> void: _now[key] = float(_now.get(key, 0.0)) + n

func per_day(key: String) -> float: return float(shown.get(key, 0.0))

## Once a second. keys: what is being counted now, key -> its 24 weights.
func second(keys: Dictionary, hour: int, part: float) -> void:
	if hour != _hour:
		if _hour >= 0: _close()
		_hour = hour
	when = keys
	for k: String in keys: _spent[k] = minf(1.0, float(_spent.get(k, 0.0)) + part)
	show()

func show() -> void:
	shown = {}
	for k: String in when: shown[k] = _sum(k)

func _close() -> void:
	for k: String in _spent:
		var of: Array = hours.get_or_add(k, [])
		if of.size() != 24:
			of.resize(24)
			of.fill(-1.0)
		var n := float(_now.get(k, 0.0))
		var part := float(_spent[k])
		if of[_hour] >= 0: of[_hour] = snappedf(n + float(of[_hour]) * (1.0 - part), 0.001)
		elif part >= ENOUGH: of[_hour] = snappedf(n / part, 0.001)
	_now.clear()
	_spent.clear()

func _sum(k: String) -> float:
	var of: Array = hours.get(k, [])
	var w: Array = when[k]
	var sum := float(_now.get(k, 0.0))
	var known := 0.0
	var all := 0.0
	for h in 24:
		var there: bool = of.size() == 24 and of[h] >= 0
		var part := 1.0 - float(_spent.get(k, 0.0)) if h == _hour else 1.0      # what is still missing of the running hour is as it was yesterday
		all += w[h]
		if there: sum += float(of[h]) * part
		known += w[h] * (1.0 if there else 1.0 - part)
	return sum / maxf(LEAST, known / maxf(0.001, all))
