class_name SaveFile extends Object
## The save on the device: written so that a crash never costs the progress, read from the backup if it is damaged.
## What is in it, see fresh_world() and fresh_city() in game.gd.

const SAVE := "user://save.json"   # the folder keeps the game's first name (project.godot), or old saves would be lost
const NEW := "user://save.new.json"          # written first, so that SAVE is always a whole file
const BACKUP := "user://save.backup.json"    # the save before the last one
const DAMAGED := "user://save.damaged.json"  # a save that could not be read, kept instead of overwritten

## The saved game, or the backup if the save is missing or damaged; null if there is neither.
static func read() -> Variant:
	var saved = _read_file(SAVE)
	if saved != null: return saved
	if FileAccess.file_exists(SAVE):
		push_warning("The save cannot be read. It is kept as " + DAMAGED)
		DirAccess.rename_absolute(SAVE, DAMAGED)
	return _read_file(BACKUP)

## A whole save of a version this game knows, else null.
static func _read_file(path: String) -> Variant:
	if not FileAccess.file_exists(path): return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK: return null
	if json.data is Dictionary and json.data.get("v") in [1.0, 2.0]: return json.data
	return null

## Writes a new file and only then lets it take the place of the old one: a crash halfway never costs the progress.
static func write(text: String) -> void:
	var file := FileAccess.open(NEW, FileAccess.WRITE)
	if not file: return
	var written := file.store_string(text)
	file.close()
	if not written: return
	if FileAccess.file_exists(SAVE): DirAccess.rename_absolute(SAVE, BACKUP)
	DirAccess.rename_absolute(NEW, SAVE)
