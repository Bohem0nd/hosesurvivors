class_name DamageNumbers
extends Node2D
## Floating combat text. Each number is a canvas item whose glyphs are laid out once
## when it appears; after that it is only moved and faded, which is far cheaper than
## drawing every string again each frame.

const MAX_NUMBERS := 70
const LIFE := 0.6
const FONT_SIZE := 8

var _items: Array[RID] = []          # ring buffer of canvas items
var _pos := PackedVector2Array()     # centred start position per slot
var _age := PackedFloat32Array()     # LIFE or more = free
var _next: int = 0
var _live: int = 0
var _font: Font


func _ready() -> void:
	_font = UiTheme.font_body
	_pos.resize(MAX_NUMBERS)
	_age.resize(MAX_NUMBERS)
	_age.fill(LIFE)
	for i in MAX_NUMBERS:
		var item := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(item, get_canvas_item())
		RenderingServer.canvas_item_set_visible(item, false)
		_items.append(item)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for item in _items:
			RenderingServer.free_rid(item)


func show_number(pos: Vector2, amount: float, color: Color = Color.WHITE) -> void:
	show_text(pos, str(maxi(1, roundi(amount))), color)


## At the cap, the oldest number makes way for the new one.
func show_text(pos: Vector2, text: String, color: Color = Color.WHITE) -> void:
	var slot := _next
	_next = (_next + 1) % MAX_NUMBERS
	if _age[slot] >= LIFE:
		_live += 1
	_age[slot] = 0.0
	_pos[slot] = pos + Vector2(randf_range(-4.0, 4.0) - text.length() * 3.0, -6.0)
	var item := _items[slot]
	RenderingServer.canvas_item_clear(item)
	_font.draw_string(item, Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.04, 0.03, 0.06))
	_font.draw_string(item, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
	RenderingServer.canvas_item_set_modulate(item, Color.WHITE)
	_place(slot)
	RenderingServer.canvas_item_set_visible(item, true)


func _process(delta: float) -> void:
	if _live == 0:
		return
	for slot in MAX_NUMBERS:
		if _age[slot] >= LIFE:
			continue
		_age[slot] += delta
		if _age[slot] >= LIFE:
			_live -= 1
			RenderingServer.canvas_item_set_visible(_items[slot], false)
		else:
			_place(slot)


func _place(slot: int) -> void:
	var t := _age[slot] / LIFE
	# Pop up fast, then hang and fade.
	var rise := 14.0 * (1.0 - (1.0 - t) * (1.0 - t))
	var origin := (_pos[slot] - Vector2(0.0, rise)).floor()
	RenderingServer.canvas_item_set_transform(_items[slot], Transform2D(0.0, origin))
	if t >= 0.6:
		RenderingServer.canvas_item_set_modulate(_items[slot], Color(1.0, 1.0, 1.0, 1.0 - (t - 0.6) / 0.4))
