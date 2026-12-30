class_name SavesPanel
extends TownPanel
## The save slots. From the title screen: continue, start or delete a game. From
## Hosetown: save there, or into another slot to branch off a copy.

enum Mode { LOAD, SAVE }

const ROW_HEIGHT := 42.0

var _mode: Mode
var _message: Label
var _rows: VBoxContainer
var _back: Button
## Button waiting for its second press before it destroys a save.
var _confirming: Button


func _init(mode: Mode, message: String = "") -> void:
	_mode = mode
	_message = UiTheme.label(message, 8, UiTheme.WATER_LIGHT)


## Said wherever saving matters, when the browser will forget everything on closing.
static func storage_warning() -> String:
	return "" if OS.is_userfs_persistent() else "This browser will not keep saves (private window or blocked storage)."


func _build() -> void:
	frame.add_child(MenuHelpers.centered_label("LOAD GAME" if _mode == Mode.LOAD else "SAVE GAME", 14, 16, UiTheme.BRASS, true))
	if _message.text == "":
		_message.text = storage_warning()
	if _message.text == "" and _mode == Mode.SAVE:
		_message.text = "Hosetown also saves by itself. Pick another slot to branch off a new save."
	_message.position = Vector2(0, 38)
	_message.size = Vector2(640, 12)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(_message)
	_rows = VBoxContainer.new()
	_rows.position = Vector2(70, 56)
	_rows.custom_minimum_size = Vector2(500, 0)
	_rows.add_theme_constant_override("separation", 6)
	frame.add_child(_rows)
	_back = MenuHelpers.button("BACK", close)
	_back.position = Vector2(245, 308)
	frame.add_child(_back)
	_fill()


func _fill() -> void:
	_confirming = null
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	var first: Button = null
	for n in range(1, SaveManager.MAX_SLOTS + 1):
		var button := _add_row(n)
		if button != null and (first == null or n == SaveManager.slot):
			first = button
	(first if first != null else _back).grab_focus()


## Adds the row for slot `n` and returns its main button.
func _add_row(n: int) -> Button:
	var row := PanelContainer.new()
	row.custom_minimum_size.y = ROW_HEIGHT
	var current := n == SaveManager.slot
	row.add_theme_stylebox_override("panel", UiTheme.box(Color(UiTheme.NAVY, 0.94),
			UiTheme.BRASS if current else UiTheme.BRASS_DARK, 1, 5))
	_rows.add_child(row)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	row.add_child(line)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(info)

	var taken := SaveManager.has_slot(n)
	var saved := SaveManager.peek_slot(n)
	var title := "SAVE %d" % n
	if current:
		title += "  (PLAYING)" if _mode == Mode.SAVE else "  (LAST PLAYED)"
	info.add_child(UiTheme.label(title, 8, UiTheme.BRASS if taken else UiTheme.TEXT_DIM, true))
	info.add_child(UiTheme.label(_summary(taken, saved), 8, UiTheme.TEXT if taken else UiTheme.TEXT_DIM))

	var main: Button = null
	if _mode == Mode.SAVE:
		if current or not taken:
			main = _button(line, "SAVE" if current else "NEW SAVE", _save.bind(n))
		else:
			main = _button(line, "OVERWRITE", _save.bind(n), true)
	elif not taken:
		main = _button(line, "NEW GAME", _start.bind(n))
	else:
		if not saved.is_empty():
			main = _button(line, "LOAD", _load.bind(n))
		var delete := _button(line, "DELETE", _delete.bind(n), true)
		if main == null:
			main = delete
	return main


func _summary(taken: bool, saved: Dictionary) -> String:
	if not taken:
		return "Empty"
	if saved.is_empty():
		return "This save cannot be read."
	if not saved["met_hosi"]:
		return "Someone without a name   %s" % saved["saved_at"]
	return "Town %d/%d   Runs %d   Coins %d   %s" % [(saved["buildings"] as Dictionary).size(),
			Town.data.buildings.size(), saved["runs"], saved["coins"], saved["saved_at"]]


func _button(parent: Control, text: String, action: Callable, destructive: bool = false) -> Button:
	var b := MenuHelpers.button(text, func() -> void: pass, 88.0)
	b.pressed.connect(func() -> void:
		if destructive and _confirming != b:
			_ask(b)
		else:
			action.call())
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.set_meta(&"text", text)
	parent.add_child(b)
	return b


func _ask(b: Button) -> void:
	if _confirming != null:
		_confirming.text = _confirming.get_meta(&"text")
	_confirming = b
	b.text = "SURE?"


func _save(n: int) -> void:
	var ok := SaveManager.save_to_slot(n)
	_message.text = "Saved to slot %d." % n if ok else "Could not save. Is this browser's storage full or blocked?"
	_message.add_theme_color_override("font_color", UiTheme.GOOD if ok else UiTheme.DANGER)
	_fill()


func _load(n: int) -> void:
	if SaveManager.load_slot(n):
		Router.goto_town()


func _start(n: int) -> void:
	SaveManager.new_game(n)
	Router.goto_town()


func _delete(n: int) -> void:
	SaveManager.delete_slot(n)
	_message.text = "Slot %d deleted." % n
	_fill()
