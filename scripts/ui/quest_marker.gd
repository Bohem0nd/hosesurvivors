class_name QuestMarker
extends Node2D
## Bobbing arrow over a place in the world. While that is off screen, it waits at the
## edge of the screen, on the line from the middle to the place, and points there.

const COLOR := Color("ffd84a")
const HOVER := 10.0
## Kept free at the screen's edges: the bars and numbers sit along the top.
const MARGIN := Vector2(16, 16)
const MARGIN_TOP := 54.0

## World position to point at; Vector2.INF hides the arrow.
var target := Vector2.INF:
	set(value):
		target = value
		visible = value != Vector2.INF
var _t: float = 0.0


func _init() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var view := get_viewport_rect()
	var at := get_viewport().get_canvas_transform() * target - Vector2(0, HOVER)
	var way := Vector2.DOWN
	if not view.has_point(at):
		var area := Rect2(MARGIN.x, MARGIN_TOP, view.size.x - MARGIN.x * 2.0, view.size.y - MARGIN_TOP - MARGIN.y)
		var middle := view.get_center()
		var line := at - middle
		way = line.normalized()
		# Shorten the line until it ends on the edge of `area`.
		var room := Vector2(
				(area.end.x if line.x > 0.0 else area.position.x) - middle.x,
				(area.end.y if line.y > 0.0 else area.position.y) - middle.y)
		var fit := minf(room.x / line.x if line.x != 0.0 else INF, room.y / line.y if line.y != 0.0 else INF)
		at = middle + line * fit
	rotation = way.angle()
	position = (at + way * sin(_t * 5.0) * 2.5).round()


## An arrow pointing right (rotation 0), with its tip near the origin.
func _draw() -> void:
	for layer: Array in [[UiTheme.INK, 2.5], [COLOR, 0.0]]:
		var grow: float = layer[1]
		draw_colored_polygon(PackedVector2Array([Vector2(6 + grow * 1.6, 0),
				Vector2(-3 - grow, 8 + grow * 1.6), Vector2(-3 - grow, -8 - grow * 1.6)]), layer[0])
		draw_rect(Rect2(-11 - grow, -3 - grow, 10 + grow, 6 + grow * 2.0), layer[0])
