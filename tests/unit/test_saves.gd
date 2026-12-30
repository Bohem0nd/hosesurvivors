extends TestSuite
## Save slots, on real files in a folder of their own.

const FOLDER := "user://test_saves"


func _begin() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_clear()
	SaveManager.folder = FOLDER
	SaveManager.persist = true
	SaveManager.load_game()


func _end() -> void:
	_clear()
	DirAccess.remove_absolute(FOLDER)
	SaveManager.folder = "user://"
	SaveManager.persist = false
	SaveManager.load_game()


func _clear() -> void:
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))


func _write(file: String, text: String) -> void:
	var f := FileAccess.open(FOLDER.path_join(file), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_slots_are_separate_games() -> void:
	_begin()
	check(not SaveManager.has_any_slot() and SaveManager.slot == 0, "nothing saved at first")
	SaveManager.save_game()
	check(not SaveManager.has_any_slot(), "saving without a game started makes no slot")
	SaveManager.new_game(SaveManager.free_slot())
	SaveManager.data["coins"] = 40
	SaveManager.data["buildings"]["church"] = 1
	SaveManager.save_game()
	check_eq(SaveManager.free_slot(), 2, "next free slot")
	SaveManager.new_game(2)
	check_eq(SaveManager.get_coins(), 0, "a new game starts from nothing")
	SaveManager.settings["sfx_volume"] = 0.2
	SaveManager.data["coins"] = 7
	SaveManager.save_game()

	SaveManager.load_game()  # as if the page was reloaded
	check_eq(SaveManager.slot, 2, "continues the game played last")
	check_eq(SaveManager.get_coins(), 7, "with its progress")
	check(SaveManager.load_slot(1), "the other one is still there")
	check_eq(SaveManager.get_coins(), 40, "untouched")
	check_eq(int(SaveManager.data["buildings"]["church"]), 1, "town included")
	check_near(SaveManager.get_setting("sfx_volume"), 0.2, "settings are shared")
	SaveManager.load_game()
	check_eq(SaveManager.slot, 1, "loading makes it the one to continue")
	_end()


func test_saving_to_another_slot_branches_off() -> void:
	_begin()
	SaveManager.new_game(1)
	SaveManager.data["coins"] = 10
	SaveManager.save_to_slot(3)
	SaveManager.data["coins"] = 99
	SaveManager.save_game()
	check_eq(int(SaveManager.peek_slot(1)["coins"]), 0, "the old slot keeps its last save")
	check_eq(int(SaveManager.peek_slot(3)["coins"]), 99, "play goes on in the new one")
	SaveManager.delete_slot(1)
	check(not SaveManager.has_slot(1) and SaveManager.slot == 3, "deleting another slot changes nothing here")
	SaveManager.delete_slot(3)
	check(SaveManager.slot == 0 and SaveManager.get_coins() == 0, "deleting the current one leaves no game")
	_end()


func test_old_single_save_is_adopted() -> void:
	_begin()
	_write("save.json", JSON.stringify({"version": 1, "coins": 55, "runs": 3, "town_visited": true,
			"buildings": {"church": 1}, "settings": {"sfx_volume": 0.9}}))
	SaveManager.load_game()
	check_eq(SaveManager.slot, 1, "moved into slot 1")
	check_eq(SaveManager.get_coins(), 55, "coins kept")
	check_near(SaveManager.get_setting("sfx_volume"), 0.9, "settings kept")
	check(SaveManager.data["met_hosi"], "someone who has played keeps the hose")
	check(Quests.is_active(Quests.ALL[0]), "and gets the quest")
	SaveManager.delete_slot(1)
	SaveManager.load_game()
	check(not SaveManager.has_any_slot(), "a deleted save does not come back from the old file")
	_clear()
	_write("save.json", JSON.stringify({"version": 1, "town_visited": true}))
	SaveManager.load_game()
	check(not SaveManager.data["town_visited"], "someone who never played gets the introduction")
	_end()


func test_damaged_save_is_left_alone() -> void:
	_begin()
	_write("save_1.json", "{ half a sa")
	SaveManager.load_game()
	check(SaveManager.has_slot(1) and SaveManager.peek_slot(1).is_empty(), "taken, but unreadable")
	check(not SaveManager.load_slot(1), "does not load")
	check_eq(SaveManager.free_slot(), 2, "a new game goes elsewhere")
	_end()


func _buttons(panel: SavesPanel) -> Array:
	return panel._rows.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func test_saves_panel() -> void:
	_begin()
	SaveManager.new_game(1)
	SaveManager.new_game(2)
	var panel := SavesPanel.new(SavesPanel.Mode.SAVE)
	host.add_child(panel)
	check_eq(_buttons(panel), ["OVERWRITE", "SAVE", "NEW SAVE", "NEW SAVE", "NEW SAVE"], "one row per slot")
	SaveManager.data["coins"] = 5
	var overwrite := panel._rows.find_children("*", "Button", true, false)[0] as Button
	overwrite.pressed.emit()
	check(overwrite.text == "SURE?" and int(SaveManager.peek_slot(1)["coins"]) == 0, "asks before overwriting")
	overwrite.pressed.emit()
	check_eq(int(SaveManager.peek_slot(1)["coins"]), 5, "then does it")
	check_eq(SaveManager.slot, 1, "and plays on there")
	panel.close()
	await tree.process_frame
	panel = SavesPanel.new(SavesPanel.Mode.LOAD)
	host.add_child(panel)
	check_eq(_buttons(panel).slice(0, 5), ["LOAD", "DELETE", "LOAD", "DELETE", "NEW GAME"], "load, delete, start")
	panel.close()
	await tree.process_frame
	_end()
