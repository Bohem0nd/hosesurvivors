class_name TownGround
extends Node2D
## Hosetown's ground: the wasteland tile, a plaza around the portal, worn paths to
## every building, and scattered props that keep clear of all of them.

const PATH := Color("b98f62")
const PATH_EDGE := Color("7d5a3c")
const PEBBLE := Color("d8b88c")
const PATH_WIDTH := 20.0
const PLAZA := Vector2(78, 42)
const SEED := 767

var _town: TownData
var _paths: Array[PackedVector2Array] = []


func setup(town: TownData, decor_parent: Node2D, solids: Array[Rect2]) -> void:
	_town = town
	for building in town.buildings:
		# Along the plaza's row or column first, then a bend up to the front door.
		var door := building.position + Vector2(0, 8)
		var bend := Vector2(0.0, door.y) if absf(door.x) < 200.0 else Vector2(signf(door.x) * 160.0, door.y)
		_paths.append(PackedVector2Array([Vector2.ZERO, Vector2(bend.x, 0.0), bend, door]))
	_scatter_decor(decor_parent, solids)


func _draw() -> void:
	var margin := Device.MAX_VIEW * 0.5
	var tile := _town.ground_texture
	var from := ((_town.bounds.position - margin) / tile.get_size()).floor() * tile.get_size()
	draw_set_transform(from)
	draw_texture_rect(tile, Rect2(Vector2.ZERO, _town.bounds.end + margin - from), true)
	draw_set_transform(Vector2.ZERO)
	# All edges first, so crossing paths join up instead of cutting each other.
	for pass_ in [[PATH_EDGE, 2.0], [PATH, 0.0]]:
		for path in _paths:
			for i in path.size() - 1:
				_draw_segment(path[i], path[i + 1], PATH_WIDTH * 0.5 + pass_[1], pass_[0])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, PLAZA.y / PLAZA.x))
		draw_circle(Vector2.ZERO, PLAZA.x + pass_[1] * 1.5, pass_[0])
		draw_set_transform(Vector2.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for path in _paths:
		for i in path.size() - 1:
			for n in int(path[i].distance_to(path[i + 1]) / 14.0):
				var at := path[i].lerp(path[i + 1], rng.randf()) \
						+ Vector2(rng.randf_range(-8, 8), rng.randf_range(-7, 7))
				draw_rect(Rect2(at.floor(), Vector2(rng.randi_range(1, 3), 1)),
						PEBBLE if rng.randf() < 0.5 else PATH_EDGE)


## Straight stretch with round ends, squashed a little like everything on the ground.
func _draw_segment(a: Vector2, b: Vector2, half_width: float, color: Color) -> void:
	draw_line(a, b, color, half_width * 2.0)
	draw_circle(a, half_width, color)
	draw_circle(b, half_width, color)


func _scatter_decor(parent: Node2D, solids: Array[Rect2]) -> void:
	if _town.decor.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var area := _town.bounds.grow(60.0)
	for n in _town.decor_count:
		var at := Vector2(rng.randf_range(area.position.x, area.end.x),
				rng.randf_range(area.position.y, area.end.y)).floor()
		var tex := _town.decor[rng.randi() % _town.decor.size()]
		var flip := rng.randf() < 0.5
		if _is_clear(at, solids):
			var prop := Sprite2D.new()
			prop.texture = tex
			prop.offset.y = -tex.get_height() * 0.5
			prop.position = at
			prop.flip_h = flip
			parent.add_child(prop)


func _is_clear(at: Vector2, solids: Array[Rect2]) -> bool:
	if (at / PLAZA).length() < 1.4:
		return false
	for rect in solids:
		if rect.grow(26.0).has_point(at):
			return false
	for path in _paths:
		for i in path.size() - 1:
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at, path[i], path[i + 1])) < PATH_WIDTH + 6.0:
				return false
	return true
