class_name SignPanel
extends TownPanel
## What is painted on a sign, up close. Pauses the run while it is being read.

const WOOD := Color("966b3e")
const WOOD_DARK := Color("452a1a")
const PAINT := Color("5a1010")

var text: String


func _init(p_text: String) -> void:
	text = p_text
	dim_alpha = 0.55


func _build() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	frame.add_child(column)
	var board := PanelContainer.new()
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board.add_theme_stylebox_override("panel", UiTheme.box(WOOD, WOOD_DARK, 3, 22))
	column.add_child(board)
	var words := UiTheme.label(text, 16, PAINT, true)  # the body font has no lower case
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = 330.0
	words.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	words.add_theme_constant_override("line_spacing", 8)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(words)
	var back := MenuHelpers.button("BACK", close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(back)
	back.grab_focus.call_deferred()


## The key that opened it closes it too.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		close()
	else:
		super(event)
