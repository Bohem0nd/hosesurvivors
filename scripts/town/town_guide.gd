class_name TownGuide
extends TownObject
## Hósi by the church, or the quest book beside him.

const HOSI := preload("res://assets/sprites/town/hosi.png")
const BOOK := preload("res://assets/sprites/town/quest_book.png")

const ARROW := preload("res://assets/sprites/town/quest_arrow.png")
const ARROW_HEIGHT := 42.0
## Kept this far inside the screen's edge while he is out of view.
const ARROW_MARGIN := 14.0

var is_book: bool
var _arrow: Sprite2D
var _t: float = 0.0


func _init(book: bool = false) -> void:
	is_book = book
	var shadow := Sprite2D.new()
	shadow.texture = TownNpc.SHADOW
	add_child(shadow)
	var sprite := Sprite2D.new()
	sprite.texture = BOOK if is_book else HOSI
	sprite.offset.y = 2.0 - sprite.texture.get_height() * 0.5
	add_child(sprite)
	_arrow = Sprite2D.new()
	_arrow.texture = ARROW
	_arrow.z_index = 5
	add_child(_arrow)
	set_marked(false)


func _process(delta: float) -> void:
	if not _arrow.visible:
		return
	_t += delta
	var above := global_position - Vector2(0, ARROW_HEIGHT)
	var screen := (get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(-ARROW_MARGIN)
	var shown := above.clamp(screen.position, screen.end)
	var way := Vector2.DOWN
	if shown != above:  # off screen: wait at the edge and point there instead
		way = (above - shown).normalized()
		if screen.has_point(global_position):  # only his head is cut off: point up at him
			shown.y = global_position.y + 12.0
	_arrow.rotation = snappedf(way.angle() - PI * 0.5, PI * 0.5)
	_arrow.global_position = (shown + way * sin(_t * 5.0) * 2.5).round()


## Bobbing arrow overhead: something new to talk about.
func set_marked(marked: bool) -> void:
	_arrow.visible = marked


func distance_to(point: Vector2) -> float:
	return maxf(0.0, super(point) - TownNpc.PRIORITY)


func prompt() -> String:
	return "OPEN QUEST LOG" if is_book else "TALK: HÓSI HJÁLPARÁLFUR"


func interact(hub: TownHub) -> void:
	if not is_book and not SaveManager.data["met_hosi"]:
		hub.meet_hosi()
		return
	var panel := GuidePanel.new()
	panel.is_book = is_book
	hub.open_panel(panel)
