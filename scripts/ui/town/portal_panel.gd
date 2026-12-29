class_name PortalPanel
extends TownPanel
## Choose a hero and a map, then travel. Everything shown comes from the roster and
## stages in TownData. The last choice is remembered, so going again is one press.

const SILHOUETTE := preload("res://assets/sprites/characters/locked_silhouette.png")
const HERO_CARD := Vector2(72, 92)
const STAGE_CARD := Vector2(97, 48)
const COLUMNS := 4

var character: CharacterData
var stage: StageData

var _hero_cards: Dictionary = {}   # CharacterData -> Button
var _stage_cards: Dictionary = {}  # StageData -> Button
var _name: Label
var _title: Label
var _body: Label
var _travel: Button


static func is_playable(c: CharacterData) -> bool:
	return c.implemented and SaveManager.is_unlocked(c)


## The hero used last, or the first playable one on the roster.
static func last_character() -> CharacterData:
	var fallback: CharacterData = null
	for c in Town.data.roster:
		if is_playable(c):
			if String(c.id) == SaveManager.data["last_character"]:
				return c
			if fallback == null:
				fallback = c
	return fallback


static func last_stage() -> StageData:
	var fallback: StageData = null
	for s in Town.data.stages:
		if s.implemented:
			if String(s.id) == SaveManager.data["last_stage"]:
				return s
			if fallback == null:
				fallback = s
	return fallback


func _build() -> void:
	character = last_character()
	stage = last_stage()
	frame.add_child(MenuHelpers.centered_label("WHO GOES, AND WHERE?", 12, 16, UiTheme.BRASS, true))

	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.position = Vector2(14, 40)
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	frame.add_child(grid)
	for c in Town.data.roster:
		var card := _hero_card(c)
		_hero_cards[c] = card
		grid.add_child(card)

	var maps_title := UiTheme.label("DESTINATION", 8, UiTheme.BRASS, true)
	maps_title.position = Vector2(14, 238)
	frame.add_child(maps_title)
	var maps := HBoxContainer.new()
	maps.position = Vector2(14, 252)
	maps.add_theme_constant_override("separation", 6)
	frame.add_child(maps)
	for s in Town.data.stages:
		var card := _stage_card(s)
		_stage_cards[s] = card
		maps.add_child(card)

	var panel := PanelContainer.new()
	panel.position = Vector2(330, 40)
	panel.custom_minimum_size = Vector2(296, 260)
	frame.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	_name = UiTheme.label("", 16, UiTheme.BRASS, true)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_name)
	_title = UiTheme.label("", 8, UiTheme.WATER_LIGHT)
	v.add_child(_title)
	_body = UiTheme.label("")
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.x = 282.0
	v.add_child(_body)

	var buttons := HBoxContainer.new()
	buttons.position = Vector2(330, 312)
	buttons.add_theme_constant_override("separation", 8)
	frame.add_child(buttons)
	_travel = MenuHelpers.button("BEGIN HOSING", _on_travel, 188)
	_travel.focus_entered.connect(_show_hero.bind(null))
	buttons.add_child(_travel)
	buttons.add_child(MenuHelpers.button("STAY", close, 100))

	_mark_selection()
	_show_hero(character)
	_travel.grab_focus.call_deferred()


func _on_travel() -> void:
	SaveManager.data["last_character"] = String(character.id)
	SaveManager.data["last_stage"] = String(stage.id)
	SaveManager.save_game()
	Router.start_run(character, stage)


## Selecting only marks the card and moves on to the travel button; a stray tap on a
## card must never start a run.
func select_hero(c: CharacterData) -> void:
	_show_hero(c)
	if is_playable(c):
		character = c
		_picked()


func select_stage(s: StageData) -> void:
	_show_stage(s)
	if s.implemented:
		stage = s
		_picked()


func _picked() -> void:
	AudioManager.play(&"ui_select")
	_mark_selection()
	if not Device.touch_mode:
		_travel.grab_focus()


func _mark_selection() -> void:
	for c: CharacterData in _hero_cards:
		_mark(_hero_cards[c], c == character)
	for s: StageData in _stage_cards:
		_mark(_stage_cards[s], s == stage)


func _mark(card: Button, selected: bool) -> void:
	if selected:
		card.add_theme_stylebox_override("normal", UiTheme.box(Color("2a3a78"), UiTheme.BRASS, 2, 5))
	else:
		card.remove_theme_stylebox_override("normal")


func _card(size: Vector2, on_focus: Callable, on_pressed: Callable) -> Button:
	var card := Button.new()
	card.custom_minimum_size = size
	card.clip_contents = true
	card.focus_entered.connect(on_focus)
	card.mouse_entered.connect(card.grab_focus)
	card.pressed.connect(on_pressed)
	return card


func _card_label(card: Button, text: String, y: float, lit: bool) -> void:
	var label := UiTheme.label(text, 8, UiTheme.TEXT if lit else UiTheme.TEXT_DIM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # before size, or the text sets the width
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(2, y)
	label.size = Vector2(card.custom_minimum_size.x - 4.0, 10)
	card.add_child(label)


func _hero_card(c: CharacterData) -> Button:
	var card := _card(HERO_CARD, _show_hero.bind(c), select_hero.bind(c))
	var playable := is_playable(c)
	var art := TextureRect.new()
	art.texture = SILHOUETTE
	if playable:
		art.texture = c.select_portrait if c.select_portrait != null else c.portrait()
	elif Town.is_seated(c):
		art.texture = c.town_sprite if c.town_sprite != null else c.portrait()  # back in town, though not ready to fight yet
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = Vector2(2, 2)
	art.size = Vector2(HERO_CARD.x - 4.0, 76)
	art.clip_contents = true
	card.add_child(art)
	_card_label(card, c.display_name.trim_prefix("The ").to_upper(), 79, playable)
	return card


func _stage_card(s: StageData) -> Button:
	var card := _card(STAGE_CARD, _show_stage.bind(s), select_stage.bind(s))
	if s.implemented:
		var art := TextureRect.new()
		art.texture = s.ground_texture
		art.modulate = s.ground_tint.darkened(0.45)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		art.clip_contents = true
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.position = Vector2(3, 3)
		art.size = STAGE_CARD - Vector2(6, 6)
		card.add_child(art)
	_card_label(card, s.display_name.trim_prefix("The ").to_upper(), 9, s.implemented)
	return card


## null shows the chosen hero.
func _show_hero(c: CharacterData) -> void:
	if c == null:
		c = character
	_name.text = c.display_name.to_upper()
	_title.text = c.title.to_upper()
	var lines: Array[String] = [c.description, ""]
	if c.starting_weapon != null:
		lines.append("WEAPON: %s" % c.starting_weapon.display_name)
		lines.append(c.starting_weapon.description)
		lines.append("")
	elif c.weapon_preview != "":
		lines.append("WEAPON: %s" % c.weapon_preview)
		lines.append("")
	lines.append("PASSIVE: %s" % c.passive_name)
	if c.passive_description != "":
		lines.append(c.passive_description)
	lines.append("")
	lines.append("HEALTH %d    SPEED %d    DAMAGE x%.1f" % [c.max_health, c.move_speed, c.damage_multiplier])
	if c.town_role != "":
		lines.append("")
		lines.append("IN HOSETOWN: %s" % c.town_role)
	if not is_playable(c):
		lines.append("")
		if not SaveManager.is_unlocked(c):
			lines.append("LOCKED - Restore their house in Hosetown.")
		if not c.implemented:
			lines.append("Not ready for battle yet. Coming in a later update.")
	_body.text = "\n".join(lines)


func _show_stage(s: StageData) -> void:
	_name.text = s.display_name.to_upper()
	_title.text = "OPEN" if s.implemented else "SEALED"
	var lines: Array[String] = [s.description, ""]
	if s.implemented:
		lines.append("SURVIVE FOR %s" % RunState.format_time(s.duration))
		if s.final_boss != null:
			lines.append("BOSS: %s" % s.final_boss.display_name)
	else:
		lines.append("The portal cannot reach this place yet. Coming in a later update.")
	_body.text = "\n".join(lines)
