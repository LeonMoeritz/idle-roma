class_name Zebra extends RefCounted
## A crossing. At any moment it belongs to the people on it or to a car, never to both.

var lit := false            # does it have a light?
var mid := Vector2.ZERO     # its middle, and the way people walk (test city)
var across := Vector2.ZERO
var who: Array = []         # the people on it or about to step on it
var busy := false           # is there anybody?
var ask := false            # does anybody want to cross?
var car := false            # it belongs to a car ...
var kept := 0.0             # ... for so many seconds, as a car does not get a say in every frame
var turn := 0.0             # seconds people leave to the cars
var rest := 0.0             # seconds until they do so again
var firm := false           # the gap for a car that has waited very long: people cannot cut it short
