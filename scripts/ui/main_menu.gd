extends Control
## Title screen.

const JON := preload("res://resources/characters/jon_hose.tres")
const TAGLINES := [
	"In a world gone dry... one man brought a hose.",
	"Now with 100% more hose.",
	"Please register your hours before hosing.",
	"The Council of Hose has convened.",
	"Rated H for Hose.",
	"This summer: stay hydrated.",
]

const KEYS_HINT := "WASD / ARROWS / LEFT STICK: MOVE     ESC / START: PAUSE"
const TOUCH_HINT := "DRAG ANYWHERE TO MOVE     TAP II TO PAUSE"

var _frame: Control
## Buttons and service record: whatever depends on the save slots.
var _menu: Control
var _title: Label
var _hint: Label
var _fullscreen: Button
var _t: float = 0.0


func _ready() -> void:
	add_child(MenuBackdrop.new())
	AudioManager.play_music(load("res://assets/audio/music/wasteland_loop.wav"))
	var frame := MenuHelpers.frame()
	_frame = frame
	add_child(frame)

	frame.add_child(MenuHelpers.centered_label("THE CINEMATIC UNIVERSE OF JON HOSE PRESENTS", 46, 8, UiTheme.WATER_LIGHT))
	var shadow := MenuHelpers.centered_label("HOSE SURVIVORS", 66, 40, UiTheme.INK, true)
	shadow.position += Vector2(3, 3)
	frame.add_child(shadow)
	_title = MenuHelpers.centered_label("HOSE SURVIVORS", 66, 40, UiTheme.BRASS, true)
	frame.add_child(_title)
	frame.add_child(MenuHelpers.centered_label(TAGLINES.pick_random(), 118, 8, UiTheme.TEXT))

	var jon := Sprite2D.new()
	jon.texture = JON.portrait()
	jon.scale = Vector2(4, 4)
	jon.position = Vector2(140, 228)
	frame.add_child(jon)

	_build_menu()

	_hint = MenuHelpers.centered_label("", 336, 8, UiTheme.TEXT_DIM)
	frame.add_child(_hint)
	_update_hint(Device.touch_mode)
	Device.touch_mode_changed.connect(_update_hint)
	var version := UiTheme.label("v%s  PLACEHOLDER ART" % ProjectSettings.get_setting("application/config/version"), 8, UiTheme.TEXT_DIM)
	version.position = Vector2(6, 346)
	frame.add_child(version)


func _build_menu() -> void:
	if _menu != null:
		_menu.queue_free()
	_menu = Control.new()
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_menu)
	var box := VBoxContainer.new()
	box.position = Vector2(245, 144 if Device.touch_mode else 165)
	box.add_theme_constant_override("separation", 6)
	_menu.add_child(box)
	var start: Button = null
	if SaveManager.slot > 0:
		start = MenuHelpers.button("CONTINUE", Router.goto_town)
		box.add_child(start)
	var fresh := MenuHelpers.button("NEW GAME", _new_game)
	box.add_child(fresh)
	if start == null:
		start = fresh
	if SaveManager.has_any_slot():
		box.add_child(MenuHelpers.button("LOAD GAME", _open_saves))
	box.add_child(MenuHelpers.sfx_controls())
	if OS.has_feature("web"):  # a browser tab can't be closed from the game, but it can go fullscreen
		_fullscreen = MenuHelpers.button("", _toggle_fullscreen)
		box.add_child(_fullscreen)
		_update_fullscreen_text()
	else:
		box.add_child(MenuHelpers.button("QUIT", func() -> void: get_tree().quit()))
	start.grab_focus.call_deferred()
	var warning := MenuHelpers.centered_label(SavesPanel.storage_warning(), 322, 8, UiTheme.DANGER)
	_menu.add_child(warning)
	if SaveManager.slot > 0:
		_add_record()


## The first empty slot, or the list to clear one out.
func _new_game() -> void:
	var free := SaveManager.free_slot()
	if free == 0:
		_open_saves("Every slot is taken. Delete a save to make room for a new game.")
		return
	SaveManager.new_game(free)
	Router.goto_town()


func _open_saves(message: String = "") -> void:
	var panel := SavesPanel.new(SavesPanel.Mode.LOAD, message)
	panel.closed.connect(_build_menu)
	add_child(panel)


func _add_record() -> void:
	var stats := PanelContainer.new()
	stats.position = Vector2(440, 170)
	_menu.add_child(stats)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	stats.add_child(v)
	v.add_child(UiTheme.label("SAVE %d" % SaveManager.slot, 8, UiTheme.BRASS, true))
	v.add_child(UiTheme.label("HOSE COINS   %d" % SaveManager.get_coins(), 8, UiTheme.BRASS))
	v.add_child(UiTheme.label("TOWN RESTORED   %d/%d" % [Town.restored_count(), Town.data.buildings.size()]))
	v.add_child(UiTheme.label("RUNS   %d   WINS   %d" % [SaveManager.data["runs"], SaveManager.data["wins"]]))
	v.add_child(UiTheme.label("ENEMIES HOSED   %d" % SaveManager.data["total_kills"]))
	v.add_child(UiTheme.label("BEST TIME   %s" % RunState.format_time(SaveManager.data["best_time"])))


func _process(delta: float) -> void:
	_t += delta
	_title.position.y = 66.0 + roundf(sin(_t * 2.0) * 2.0)
	if _fullscreen != null:
		_update_fullscreen_text()


func _update_hint(touch: bool) -> void:
	_hint.text = TOUCH_HINT if touch else KEYS_HINT


func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _update_fullscreen_text() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	var text := "EXIT FULLSCREEN" if full else "FULLSCREEN"
	if _fullscreen.text != text:
		_fullscreen.text = text
