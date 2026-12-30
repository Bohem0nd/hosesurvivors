extends Node
## Saved games. Each save slot holds one playthrough (coins, unlocks, town, quests,
## lifetime stats) as JSON in user://, which the web build keeps in the browser's
## storage. The slot in play saves itself through save_game(). Settings belong to the
## player rather than to a playthrough, so they live in their own file.

const SAVE_VERSION := 2
const MAX_SLOTS := 5
## Single save file used before there were slots; moved into slot 1 on first launch.
const LEGACY_FILE := "save.json"
const SETTINGS_FILE := "settings.json"
## The quest that veterans of a slot-less save pick up without the introduction.
const FIRST_QUEST := "the_last_shopkeeper"

## The playthrough in memory.
var data: Dictionary = _defaults()
var settings: Dictionary = _default_settings()
## Slot `data` belongs to; 0 while no game has been started or loaded.
var slot: int = 0
## Tests set this to false so they never touch the real save files.
var persist: bool = true
## Folder holding every file. Tests of the files themselves point it elsewhere.
var folder: String = "user://"


func _ready() -> void:
	load_game()


func _defaults() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"saved_at": "",
		"coins": 0,
		"runs": 0,
		"wins": 0,
		"total_kills": 0,
		"best_time": 0.0,
		"best_level": 0,
		"unlocked_characters": ["jon_hose"],
		"buildings": {},  # building id -> tiers restored
		"quests": {},  # quest id -> "active" or "done"
		"town_visited": false,  # the portal has woken up and Jon has arrived
		"met_hosi": false,  # Jon has a name and a hose
		"last_character": "",
		"last_stage": "",
	}


func _default_settings() -> Dictionary:
	return {"master_volume": 0.8, "music_volume": 0.6, "sfx_volume": 0.5, "screen_shake": 1.0, "last_slot": 0}


## Startup: settings, then the slot played last if it is still there.
func load_game() -> void:
	data = _defaults()
	settings = _default_settings()
	slot = 0
	if not persist:
		return
	_adopt_legacy_save()
	settings.merge(_read(SETTINGS_FILE), true)
	load_slot(int(settings["last_slot"]))


## Writes the slot in play and the settings. False if something could not be written.
func save_game() -> bool:
	if not persist:
		return true
	var ok := true
	if slot > 0:
		data["saved_at"] = Time.get_datetime_string_from_system(false, true).left(16)
		ok = _write(_slot_file(slot), data)
	return save_settings() and ok


func save_settings() -> bool:
	if not persist:
		return true
	settings["last_slot"] = slot
	var ok := _write(SETTINGS_FILE, settings)
	_flush()
	return ok


# --- Slots -------------------------------------------------------------------

func has_slot(n: int) -> bool:
	return n >= 1 and n <= MAX_SLOTS and FileAccess.file_exists(folder.path_join(_slot_file(n)))


func has_any_slot() -> bool:
	return range(1, MAX_SLOTS + 1).any(has_slot)


## First empty slot, or 0 when all are taken.
func free_slot() -> int:
	for n in range(1, MAX_SLOTS + 1):
		if not has_slot(n):
			return n
	return 0


## What a slot holds, without loading it. Empty if there is nothing readable in it.
func peek_slot(n: int) -> Dictionary:
	if not has_slot(n):
		return {}
	var saved := _read(_slot_file(n))
	return {} if saved.is_empty() else _complete(saved)


func load_slot(n: int) -> bool:
	var saved := peek_slot(n)
	if saved.is_empty():
		return false
	data = saved
	slot = n
	save_settings()  # so the next visit continues here
	return true


## Starts a fresh playthrough in slot `n`, replacing whatever is there.
func new_game(n: int) -> bool:
	data = _defaults()
	slot = n
	return save_game()


## Saves the playthrough to slot `n` and carries on in that slot. The slot it came
## from keeps its last save.
func save_to_slot(n: int) -> bool:
	var before := slot
	slot = n
	if save_game():
		return true
	slot = before
	return false


func delete_slot(n: int) -> void:
	if has_slot(n):
		DirAccess.remove_absolute(folder.path_join(_slot_file(n)))
	if n == slot:
		slot = 0
		data = _defaults()
	save_settings()


func _slot_file(n: int) -> String:
	return "save_%d.json" % n


# --- Files -------------------------------------------------------------------

func _read(file_name: String) -> Dictionary:
	var path := folder.path_join(file_name)
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) == OK and parser.data is Dictionary:
		return parser.data
	push_warning("%s is not readable." % path)
	return {}


## Through a temporary file, so a crash halfway never destroys the previous save.
func _write(file_name: String, content: Dictionary) -> bool:
	var path := folder.path_join(file_name)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Could not write %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	var written := file.store_string(JSON.stringify(content, "\t"))
	file.close()
	return written and DirAccess.rename_absolute(path + ".tmp", path) == OK


func _flush() -> void:
	if OS.has_feature("web"):
		# Push to browser storage before a quick reload can lose it.
		JavaScriptBridge.force_fs_sync()


## Fills in keys added since the save was written, and updates its format.
func _complete(saved: Dictionary) -> Dictionary:
	var full := _defaults()
	for key: String in saved:
		if full.has(key) and typeof(full[key]) == TYPE_DICTIONARY and saved[key] is Dictionary:
			(full[key] as Dictionary).merge(saved[key], true)
		else:
			full[key] = saved[key]
	if int(saved.get("version", 1)) < 2:
		# Before the story existed. Whoever has already played keeps the hose and gets
		# the quest; whoever only looked around starts at the beginning.
		var veteran := int(full["runs"]) > 0 or not (full["buildings"] as Dictionary).is_empty()
		full["town_visited"] = veteran
		full["met_hosi"] = veteran
		if veteran:
			full["quests"] = {FIRST_QUEST: "active"}
	full.erase("settings")
	full["version"] = SAVE_VERSION
	return full


func _adopt_legacy_save() -> void:
	var legacy := folder.path_join(LEGACY_FILE)
	if not FileAccess.file_exists(legacy) or has_any_slot():
		return
	var saved := _read(LEGACY_FILE)
	if saved.is_empty():
		return
	if saved.get("settings") is Dictionary:
		settings.merge(saved["settings"], true)
	data = _complete(saved)
	if save_to_slot(1):
		DirAccess.rename_absolute(legacy, legacy + ".bak")
		_flush()


# --- Progression ---------------------------------------------------------------

func get_coins() -> int:
	return int(data["coins"])


func is_unlocked(character: CharacterData) -> bool:
	return character.unlocked_by_default or (data["unlocked_characters"] as Array).has(String(character.id))


func unlock(character: CharacterData) -> void:
	var unlocked := data["unlocked_characters"] as Array
	if not unlocked.has(String(character.id)):
		unlocked.append(String(character.id))


func get_setting(key: String, default: float = 1.0) -> float:
	return float(settings.get(key, default))


## Folds a finished run into lifetime progression and writes the save.
func record_run(victory: bool, time: float, kills: int, level: int, coins: int) -> void:
	data["runs"] = int(data["runs"]) + 1
	if victory:
		data["wins"] = int(data["wins"]) + 1
	data["total_kills"] = int(data["total_kills"]) + kills
	data["best_time"] = maxf(float(data["best_time"]), time)
	data["best_level"] = maxi(int(data["best_level"]), level)
	data["coins"] = int(data["coins"]) + coins
	save_game()
