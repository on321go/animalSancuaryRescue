class_name SaveSystem
extends RefCounted
## Writes the game to disk and reads it back. One JSON file with a version
## number. The file is written beside the old one and swapped in, so a crash
## mid-save cannot leave half a file.
##
## What goes in the file is decided by GameState.to_save(), DayClock.to_save()
## and Weather.to_save(); this class only handles the file.

const PATH: String = "user://save.json"
const TEMP_PATH: String = "user://save.tmp"
const BAD_PATH: String = "user://save.bad.json"
## Bump when the shape of the save changes, and teach _migrate() the old one.
const VERSION: int = 1
## Numbers that stay floats even when they happen to be whole.
const FLOAT_KEYS: Array[String] = ["play_seconds", "day_seconds", "next_need_at", "mend_until", "seconds_left"]


static func has_save() -> bool:
	return FileAccess.file_exists(PATH)


## Save everything. `coming_home` lists befriended animals that are not at
## the sanctuary yet, as { species_id, identity }, so quitting never loses one.
static func save(coming_home: Array = []) -> bool:
	var data: Dictionary = {
		"version": VERSION,
		"game": GameState.to_save(),
		"clock": DayClock.to_save(),
		"weather": Weather.to_save(),
		"coming_home": coming_home,
	}
	var file: FileAccess = FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Could not open the save file for writing: %s" % FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	var dir: DirAccess = DirAccess.open("user://")
	if dir == null or dir.rename(TEMP_PATH, PATH) != OK:
		push_warning("Could not swap in the new save file.")
		return false
	return true


## Load the save into GameState and DayClock. Returns false, and leaves the
## game as it was, if there is no save or it cannot be read. A save that
## cannot be read is kept under another name, never deleted.
static func load_game() -> bool:
	if not has_save():
		return false
	var text: String = FileAccess.get_file_as_string(PATH)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		_set_aside()
		return false
	var data: Dictionary = _migrate(normalise(parsed))
	if data.is_empty() or not data.has("game"):
		_set_aside()
		return false
	GameState.load_save(data.game)
	DayClock.load_save(data.get("clock", {}))
	Weather.load_save(data.get("weather", {}))
	# Anyone befriended but not yet home when the game closed is waiting at
	# the sanctuary, as long as there is room.
	for stray: Dictionary in data.get("coming_home", []):
		if GameState.room_left() <= 0:
			break
		var species: SpeciesData = GameState.species_by_id(stray.species_id)
		if species:
			GameState.add_rescued(species, stray.identity)
	return true


static func delete() -> void:
	var dir: DirAccess = DirAccess.open("user://")
	if dir and has_save():
		dir.remove(PATH)


## JSON has only one kind of number. Turn whole numbers back into ints all
## the way down, except the few values that are really measured in seconds.
static func normalise(value: Variant, key: String = "") -> Variant:
	if value is float:
		var number: float = value
		if not FLOAT_KEYS.has(key) and number == floorf(number) and absf(number) < 1e15:
			return int(number)
		return number
	if value is Dictionary:
		var source: Dictionary = value
		var result: Dictionary = {}
		for item_key: Variant in source:
			result[item_key] = normalise(source[item_key], String(item_key))
		return result
	if value is Array:
		var list: Array = []
		for item: Variant in value:
			list.append(normalise(item, key))
		return list
	return value


## Bring an older save up to date. Returns {} for one this build cannot read.
static func _migrate(data: Dictionary) -> Dictionary:
	if int(data.get("version", 0)) != VERSION:
		return {}
	return data


static func _set_aside() -> void:
	var dir: DirAccess = DirAccess.open("user://")
	if dir:
		dir.rename(PATH, BAD_PATH)
	push_warning("The save file could not be read. It was kept as %s and a new game started." % BAD_PATH)
