class_name SightPlace extends RefCounted
## A sight as people see it: its line, its guide, its opening hours.

var id := ""
var s: Dictionary                # its data, see Game.site()
var slots: Array[Vector2] = []   # places in line, the first at the desk
var dir := Vector2.ZERO
var open := true
var fountain := false            # coin-tossing fountain (no flag on keeper)
var guide: Person
var rose_in := 5.0               # until the next rose is sold, where the guide sells roses
var last := 0.0                  # when it was last looked after
