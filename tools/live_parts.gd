# Works out which parts of the models sway or ripple, for scripts/live_part.gd: models/<city>/live_*.res. The game can do without
# (then it works them out itself, which takes a phone a while), so these files are not in the repository: the workflow
# that publishes the game makes them. By hand, because tools/ is hidden from Godot:
# cp tools/live_parts.gd models/_l.gd && godot --headless --path . --script res://models/_l.gd ; rm models/_l.gd
extends SceneTree

func _init() -> void:
	for city in DirAccess.get_directories_at("res://models"):
		var dir := "res://models/" + city
		var still := {}
		var n := 0
		for f in ResourceLoader.list_directory(dir):
			var name := f.get_basename()
			if f.begins_with("live_"): continue
			if f.begins_with("static") or name in ["plots", "around_ground"] and ResourceLoader.exists(dir + "/town.scn"): continue   # they are in town.scn
			var r = load(dir + "/" + f)
			var list := []
			if r is ArrayMesh: list = [r]
			elif r is PackedScene:
				var town: Node = r.instantiate()
				list = town.get_children().map(func(t): return t.mesh)
				town.free()
			var parts := {}
			for m: ArrayMesh in list:
				var p := LivePart.cut(m)
				if p: parts[m.resource_path] = [LivePart.size(m), p]
				else: still[m.resource_path] = LivePart.size(m)
			if parts.is_empty(): continue
			var out := Resource.new()
			out.set_meta("parts", parts)
			ResourceSaver.save(out, "%s/live_%s.res" % [dir, name], ResourceSaver.FLAG_COMPRESS)
			n += parts.size()
		var none := Resource.new()
		none.set_meta("still", still)
		ResourceSaver.save(none, dir + "/live_none.res", ResourceSaver.FLAG_COMPRESS)
		print(city, ": ", n, " models with moving parts, ", still.size(), " without")
	quit()
