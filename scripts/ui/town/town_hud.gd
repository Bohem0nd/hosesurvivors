class_name TownHud
extends CanvasLayer
## Hub overlay: coins and progress, what to do next, the interact button, speech and
## the announcement banner. The buttons are real ones, so mouse and touch work too.

signal interact_pressed
signal menu_pressed

const VIGNETTE := preload("res://assets/sprites/effects/vignette.png")
const SPEECH_TIME := 5.0

const BAR_HEIGHT := 34.0

var _status: PanelContainer
var _bars: Array[ColorRect] = []
var _flash: ColorRect
var _coins: Label
var _progress: Label
var _council: Label
var _goal: Label
var _quest: Label
var _prompt: Button
var _menu: Button
var _speech: PanelContainer
var _speaker: Label
var _line: Label
var _speech_left: float = 0.0
var _banner: Control
var _banner_title: Label
var _banner_sub: Label
var _banner_tween: Tween
var _prompt_text: String


func _ready() -> void:
	layer = 4
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.theme  # themes do not propagate through CanvasLayers
	add_child(root)

	var vignette := TextureRect.new()
	vignette.texture = VIGNETTE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(vignette)

	_flash = ColorRect.new()
	_flash.color = Color(UiTheme.WATER_LIGHT, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_flash)
	for preset: Control.LayoutPreset in [Control.PRESET_TOP_WIDE, Control.PRESET_BOTTOM_WIDE]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.visible = false
		bar.set_anchors_preset(preset)
		bar.offset_bottom = BAR_HEIGHT if preset == Control.PRESET_TOP_WIDE else 0.0
		bar.offset_top = 0.0 if preset == Control.PRESET_TOP_WIDE else -BAR_HEIGHT
		root.add_child(bar)
		_bars.append(bar)

	_status = PanelContainer.new()
	_status.position = Vector2(6, 6)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_status)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_status.add_child(v)
	_coins = UiTheme.label("", 8, UiTheme.BRASS, true)
	_progress = UiTheme.label("")
	_council = UiTheme.label("")
	_goal = UiTheme.label("", 8, UiTheme.WATER_LIGHT)
	_quest = UiTheme.label("", 8, UiTheme.BRASS)
	for label: Label in [_coins, _progress, _council, _goal, _quest]:
		v.add_child(label)

	_menu = _button(root, "MENU", menu_pressed)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_menu.offset_left = -66.0
	_menu.offset_right = -6.0
	_menu.offset_top = 6.0

	# Speech above the interact button, stacked up from the bottom edge.
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_FULL_RECT)
	bottom.offset_bottom = -12.0
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 6)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	_speech = PanelContainer.new()
	_speech.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech.visible = false
	bottom.add_child(_speech)
	_prompt = _button(bottom, "", interact_pressed)
	_prompt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prompt.visible = false

	var words := VBoxContainer.new()
	_speech.add_child(words)
	_speaker = UiTheme.label("", 8, UiTheme.BRASS)
	words.add_child(_speaker)
	_line = UiTheme.label("")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size.x = 360.0
	words.add_child(_line)

	_banner = MenuHelpers.frame()
	_banner.modulate.a = 0.0
	root.add_child(_banner)
	_banner_title = MenuHelpers.centered_label("", 262, 24, UiTheme.BRASS, true)
	_banner_sub = MenuHelpers.centered_label("", 305, 8, UiTheme.TEXT)
	for label: Label in [_banner_title, _banner_sub]:
		label.add_theme_constant_override("outline_size", 4)
		label.add_theme_color_override("font_outline_color", UiTheme.INK)
		_banner.add_child(label)

	Device.touch_mode_changed.connect(func(_touch: bool) -> void: _fit_buttons())
	_fit_buttons()


func _process(delta: float) -> void:
	if _speech.visible:
		_speech_left -= delta
		_speech.visible = _speech_left > 0.0


func refresh() -> void:
	var met: bool = SaveManager.data["met_hosi"]
	for label: Label in [_coins, _progress, _council]:
		label.visible = met  # nobody has told him about any of this yet
	var quest := Quests.current()
	_quest.visible = quest != null or not met
	_quest.text = "QUEST: %s" % quest.title.to_upper() if quest != null else "Talk to the stranger by the church."
	_coins.text = "%d HOSE COINS" % SaveManager.get_coins()
	_progress.text = "TOWN  %d/%d" % [Town.restored_count(), Town.data.buildings.size()]
	_council.text = "COUNCIL OF HOSE  %d/%d" % [Town.seated_count(), Town.data.roster.size()]
	var goal := Town.next_goal()
	_goal.visible = goal != null and met
	if goal != null:
		_goal.text = "NEXT: %s  (%d)" % [goal.display_name.to_upper(), Town.next_tier(goal).cost]
	_status.reset_size()


## Black bars and nothing but a SKIP button.
func set_cinematic(on: bool) -> void:
	_status.visible = not on
	_menu.visible = not on
	for bar in _bars:
		bar.visible = on
	set_prompt("SKIP" if on else "")


## Lights up the whole screen for a moment.
func flash(strength: float = 0.85) -> void:
	_flash.color.a = strength
	create_tween().tween_property(_flash, "color:a", 0.0, 0.5)


func set_prompt(text: String) -> void:
	_prompt_text = text
	_prompt.visible = text != ""
	_prompt.text = text if Device.touch_mode else "[E]  %s" % text
	if text == "":
		_speech_left = minf(_speech_left, 0.6)  # walked away


func say(character: CharacterData, line: String) -> void:
	_speaker.text = "%s - %s" % [character.display_name.to_upper(), character.town_role]
	_line.text = line
	_speech.visible = true
	_speech_left = SPEECH_TIME
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.modulate.a = 0.0  # same spot on screen
	AudioManager.play(&"ui_move")


func announce(title: String, subtitle: String) -> void:
	_banner_title.text = title
	_banner_sub.text = subtitle
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_interval(3.0)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.6)


## Mouse/touch button that never takes keyboard focus, which belongs to walking.
func _button(parent: Control, text: String, pressed: Signal) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: pressed.emit())
	parent.add_child(b)
	return b


func _fit_buttons() -> void:
	var height := MenuHelpers.TOUCH_BUTTON_HEIGHT if Device.touch_mode else 20.0
	_menu.custom_minimum_size.y = height
	_prompt.custom_minimum_size.y = height
	set_prompt(_prompt_text)
