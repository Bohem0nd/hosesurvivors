class_name DialoguePanel
extends TownPanel
## Plays a DialogueData: portrait, name and text in a box at the bottom while the town
## stays in view. Interact, click or tap finishes the line, then moves on. SKIP jumps
## to the last card, so what the scene leads to is never missed.

const SPEAKERS := {
	&"HOSI": {"name": "HÓSI HJÁLPARÁLFUR", "portrait": preload("res://assets/sprites/characters/hosi_portrait.png")},
	&"HOSI_MUTTERING": {"name": "HÓSI HJÁLPARÁLFUR", "portrait": preload("res://assets/sprites/characters/hosi_portrait.png"), "quiet": true},
	&"PLAYER": {"name": "PLAYER", "portrait": preload("res://assets/sprites/characters/jon_hose_portrait.png"), "right": true},
	&"JON": {"name": "JON HOSE", "portrait": preload("res://assets/sprites/characters/jon_hose_portrait.png"), "right": true},
}
const LETTERS_PER_SECOND := 55.0
const BOX := Rect2(8, 246, 624, 108)
const CARD := Rect2(130, 212, 380, 0)
## A press this soon after a line appears belongs to the previous one.
const DEBOUNCE := 0.12

## Acts out a cue. Callable taking the cue's name; may be a coroutine.
var stage: Callable

var _steps: Array[DialogueData.Step]
var _index: int = -1
var _busy: bool = false       # a cue is playing
var _shown: float = 0.0       # letters revealed
var _age: float = 0.0         # time since this step appeared
var _box: PanelContainer
var _row: HBoxContainer
var _portrait_frame: PanelContainer
var _portrait: TextureRect
var _name: Label
var _text: Label
var _more: Label
var _card: PanelContainer
var _card_labels: Array[Label] = []
var _card_icon: TextureRect
var _skip: Button
var _skip_armed: bool = false


func _init(dialogue: DialogueData, p_stage: Callable) -> void:
	dim_alpha = 0.0
	_steps = dialogue.steps()
	stage = p_stage


func _build() -> void:
	_box = PanelContainer.new()
	_box.position = BOX.position
	_box.custom_minimum_size = BOX.size
	frame.add_child(_box)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 10)
	_box.add_child(_row)
	_portrait_frame = PanelContainer.new()
	_portrait_frame.add_theme_stylebox_override("panel", UiTheme.box(Color.BLACK, UiTheme.BRASS_DARK, 1, 2))
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(_portrait_frame)
	_portrait = TextureRect.new()
	_portrait_frame.add_child(_portrait)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	_row.add_child(words)
	_name = UiTheme.label("", 16, UiTheme.BRASS)  # the title font has no tall Ó
	words.add_child(_name)
	_text = UiTheme.label("", 16)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # no words jumping lines
	_text.add_theme_constant_override("line_spacing", -3)
	words.add_child(_text)
	_more = UiTheme.label("", 8, UiTheme.WATER_LIGHT)
	_more.size = Vector2(120, 10)
	_more.position = BOX.end - Vector2(130, 16)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	frame.add_child(_more)

	_card = PanelContainer.new()
	_card.position = CARD.position
	_card.custom_minimum_size = CARD.size
	_card.add_theme_stylebox_override("panel", UiTheme.box(Color(UiTheme.NAVY, 0.97), UiTheme.BRASS, 2, 12))
	_card.visible = false
	frame.add_child(_card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_card.add_child(column)
	_card_icon = TextureRect.new()
	_card_icon.custom_minimum_size = Vector2(48, 48)
	_card_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for style: Array in [[8, UiTheme.WATER_LIGHT, true], [16, UiTheme.BRASS, true], [8, UiTheme.TEXT, false]]:
		var label := UiTheme.label("", style[0], style[1], style[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = CARD.size.x - 24.0  # or it wraps every letter at first
		_card_labels.append(label)
		column.add_child(label)
	column.add_child(_card_icon)
	column.move_child(_card_icon, 1)

	_skip = Button.new()
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.position = Vector2(500, 8)
	_skip.custom_minimum_size = Vector2(132, MenuHelpers.TOUCH_BUTTON_HEIGHT if Device.touch_mode else 20.0)
	_skip.pressed.connect(skip)
	frame.add_child(_skip)
	# Clicks anywhere but on SKIP belong to `root`.
	for part: Control in [_box, _card]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for child: Control in part.find_children("*", "Control", true, false):
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.gui_input.connect(_on_root_input)
	_next()


func _process(delta: float) -> void:
	_age += delta
	if _busy:
		return
	if _box.visible:
		_shown = minf(_shown + delta * LETTERS_PER_SECOND, _text.text.length())
		_text.visible_characters = int(_shown)
	_more.visible = _is_complete() and fmod(_age, 0.8) < 0.55
	_more.text = "TAP" if Device.touch_mode else "[E]"


func _unhandled_input(event: InputEvent) -> void:
	# Everything stops here: no menu or second conversation underneath this one.
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		advance()
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		skip()
	elif not event.is_pressed():
		return
	get_viewport().set_input_as_handled()


func _on_root_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()


## Finishes the current line, or moves on if it is already complete.
func advance() -> void:
	if _busy or _age < DEBOUNCE:
		return
	if _is_complete():
		_next()
	else:
		_shown = _text.text.length()
		_disarm_skip()


## Asks once, then jumps to the closing card.
func skip() -> void:
	if _busy:
		return
	if not _skip_armed:
		_skip_armed = true
		_skip.text = "REALLY SKIP?"
		return
	var last := _steps.size() - 1
	if _steps[last].kind == DialogueData.Kind.CARD and _index < last:
		_index = last - 1
	else:
		_index = last
	_next()


func _disarm_skip() -> void:
	_skip_armed = false
	_skip.text = "SKIP" if Device.touch_mode else "SKIP [ESC]"


func _is_complete() -> bool:
	return not _box.visible or int(_shown) >= _text.text.length()


func _next() -> void:
	_index += 1
	_age = 0.0
	_disarm_skip()
	if _index >= _steps.size():
		close()
		return
	var step := _steps[_index]
	_box.visible = step.kind == DialogueData.Kind.LINE
	_card.visible = step.kind == DialogueData.Kind.CARD
	_more.visible = false
	_skip.visible = step.kind != DialogueData.Kind.CUE and _index < _steps.size() - 1
	match step.kind:
		DialogueData.Kind.LINE:
			_show_line(step)
		DialogueData.Kind.CARD:
			_show_card(step)
		DialogueData.Kind.CUE:
			_busy = true
			await stage.call(step.who)
			_busy = false
			_next()


func _show_line(step: DialogueData.Step) -> void:
	var speaker: Dictionary = SPEAKERS[step.who]
	var on_right: bool = speaker.get("right", false)
	_row.move_child(_portrait_frame, 1 if on_right else 0)
	_portrait.texture = speaker["portrait"]
	_name.text = speaker["name"]
	_name.add_theme_color_override("font_color", UiTheme.WATER if on_right else UiTheme.BRASS)
	_more.position.x = BOX.end.x - (232.0 if on_right else 130.0)
	_text.add_theme_color_override("font_color", UiTheme.TEXT_DIM if speaker.get("quiet", false) else UiTheme.TEXT)
	_text.text = step.text
	_text.visible_characters = 0
	_shown = 0.0
	AudioManager.play(&"ui_move", -4.0, 0.08)


func _show_card(step: DialogueData.Step) -> void:
	for i in _card_labels.size():
		_card_labels[i].text = step.fields[i]
		_card_labels[i].visible = step.fields[i] != ""
	_card_icon.visible = step.fields[3] != ""
	if _card_icon.visible:
		_card_icon.texture = load("res://assets/sprites/ui/icons/%s.png" % step.fields[3])
	_card.reset_size()
	AudioManager.play(&"level_up")
