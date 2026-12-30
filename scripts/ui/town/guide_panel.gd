class_name GuidePanel
extends TownPanel

var is_book: bool
var _column: VBoxContainer


func _build() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(60, 52)
	panel.custom_minimum_size = Vector2(520, 250)
	frame.add_child(panel)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 8)
	panel.add_child(_column)
	_column.add_child(UiTheme.label("QUEST LOG" if is_book else "HÓSI HJÁLPARÁLFUR", 16, UiTheme.BRASS, true))
	if is_book:
		for quest in Quests.given():
			_line(quest.title, UiTheme.BRASS)
			_task(quest.objective, Quests.is_done(quest))
		_task("Finish a run through the portal", SaveManager.data["runs"] > 0)
		_task("Restore Jon's House", Town.is_restored(Town.find(&"house_jon_hose")))
		_task("Restore the Church of the Holy Hose", Town.is_restored(Town.find(&"church")))
		_task("Bring the Council home  (%d / %d)" % [Town.seated_count(), Town.data.roster.size()], Town.council_restored())
	else:
		_line("Welcome to Hosetown! I'm Hósi. I dig. You do the watering.")
		_line("Head south to the portal. Pick a hero and a map to start a run.")
		_line("Keep moving! Your weapons fire on their own. Collect Hose Coins.")
		_line("Back here, walk up to a ruin and spend your coins to rebuild it.")
		_line("My book on the right keeps track of your quests.")
	var goal := Town.next_goal()
	if goal != null:
		_line("Next repair: %s  (%d coins)" % [goal.display_name, Town.next_tier(goal).cost], UiTheme.BRASS)
	else:
		_line("Hosetown is fully restored!", UiTheme.GOOD)
	var back := MenuHelpers.button("BACK TO TOWN", close)
	_column.add_child(back)
	back.grab_focus.call_deferred()


func _task(title: String, done: bool) -> void:
	_line(("DONE   " if done else "[ ]    ") + title, UiTheme.GOOD if done else UiTheme.TEXT)


func _line(message: String, color: Color = UiTheme.TEXT) -> void:
	var label := UiTheme.label(message, 10, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(label)
