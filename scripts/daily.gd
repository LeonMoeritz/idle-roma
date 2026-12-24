class_name Daily extends RefCounted
## The course of a day: who is in the streets at what hour. By day it is full; at night it is quiet. Tourists come for the day:
## in the morning the town fills up, in the evening they go home (see Tourism.late), and at night only the guests of a hotel are left.
## Whoever wants it busy round the clock switches that on on the developer page (Game.stress.rush).
## Every curve has one value an hour, beginning at midnight; in between it goes straight from one to the next.

const CARS := [0.16, 0.12, 0.1, 0.1, 0.14, 0.35, 0.75, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.8, 0.6, 0.42, 0.26]             # share of all cars
const LOCALS := [0.1, 0.06, 0.05, 0.05, 0.08, 0.25, 0.7, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.95, 0.8, 0.5, 0.22]
const MEALS := [0.12, 0, 0, 0, 0, 0, 0.1, 0.4, 0.5, 0.35, 0.3, 0.5, 0.95, 1, 0.75, 0.45, 0.4, 0.45, 0.6, 0.95, 1, 0.95, 0.7, 0.35]   # share of the cafe chairs that are taken
const TO_WORK := [0, 0, 0, 0, 0, 0.6, 0.8, 0.8, 0.6, 0.25, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]      # share of the locals who come into town in the morning ...
const HOME := [0.3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0.3, 0.7, 0.75, 0.4, 0.1, 0.2, 0.3, 0.4]   # ... and go back in the evening
const STROLL := [0.5, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0.1, 0.45, 0.8, 0.9, 0.9, 0.7]    # ... and who only walk for pleasure
const GUESTS := [0.05, 0.04, 0.03, 0.03, 0.03, 0.08, 0.28, 0.6, 0.85, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.9, 0.7, 0.5, 0.3, 0.15, 0.08]      # how full of tourists the town may get
const COMING := [0, 0, 0, 0, 0, 0.4, 1.2, 1.6, 1.6, 1.3, 1, 1, 1, 1, 0.9, 0.65, 0.4, 0.22, 0.12, 0.07, 0.04, 0.02, 0, 0]       # how many of those who would like to come set out now
const TIRED := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.1, 1.5, 2.2, 2.2, 1.6, 1.3, 1.5, 1.7, 1.7, 1.8, 1.8, 1.6, 1.2, 1]        # how soon they would like to sit down again: at noon and in the evening most of all
const DELIVERY := [0, 0, 0, 0, 0.5, 0.9, 1, 1, 0.9, 0.6, 0.3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]      # how much more often vans set off than cars
const VANS := ["van", "ape"]
const CARTS := [9.0, 22.5]                 # when they sell ice cream

static func on() -> bool: return not Game.stress.rush

static func at(curve: Array, h := Game.hour()) -> float:
	var i := int(h)
	return lerpf(curve[i % 24], curve[(i + 1) % 24], h - i)

## The share of them that is out and about now
static func share(curve: Array) -> float: return at(curve) if on() else 1.0

## May a car of this kind set off now? In the morning the streets belong to those who bring the goods.
static func goes(kind: String) -> bool:
	if not on(): return true
	var d := at(DELIVERY)
	return d == 0 or (kind in VANS or randf() > d * 0.75)
