class_name TownGround
extends Node2D
## Flagstone streets lead from the portal to each door. The skyline sits beyond
## the walkable north edge, behind the church.

const SKYLINE := preload("res://assets/sprites/town/skyline.png")
const ROAD := preload("res://assets/sprites/town/road.png")
const PLAZA := preload("res://assets/sprites/town/plaza.png")
const HALF_WIDTH := 12.0

var _town: TownData
var _streets: Array[Rect2] = []
var _hero: TownHero
var _tall_props: Array[Sprite2D] = []


func setup(town: TownData, decor_parent: Node2D, hero: TownHero) -> void:
	_town = town
	_hero = hero
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for building in town.buildings:
		var door := building.position + Vector2(0, 8)
		var bend_x := 0.0 if absf(door.x) < 200.0 else signf(door.x) * 160.0
		var path := PackedVector2Array([Vector2.ZERO, Vector2(bend_x, 0), Vector2(bend_x, door.y), door])
		for i in path.size() - 1:
			if path[i] != path[i + 1]:
				var street := Rect2(path[i], path[i + 1] - path[i]).abs().grow(HALF_WIDTH)
				if not _streets.has(street):
					_streets.append(street)

	for texture in town.decor:
		for at in town.decor[texture]:
			var prop := Sprite2D.new()
			prop.texture = texture
			prop.offset.y = -texture.get_height() * 0.5
			prop.position = at
			prop.flip_h = at.x > 0
			decor_parent.add_child(prop)
			if texture.get_height() >= 36:
				_tall_props.append(prop)


func _process(delta: float) -> void:
	# Scenery is passable. Keep the hero visible behind towers and carts.
	for prop in _tall_props:
		var behind := prop.get_rect().has_point(_hero.position - prop.position)
		prop.modulate.a = move_toward(prop.modulate.a, TownBuilding.FADED if behind else 1.0, delta * 6.0)


func _draw() -> void:
	var area := _town.bounds.grow(64.0)
	draw_texture_rect(_town.ground_texture, area, true)
	draw_texture(SKYLINE, Vector2(-SKYLINE.get_width() * 0.5, _town.bounds.position.y - SKYLINE.get_height()))
	# The source follows world coordinates so pavers line up at every crossing.
	for street in _streets:
		draw_rect(street.grow(3), Color("11162e"))
	for street in _streets:
		draw_rect(street.grow(1), Color("7385a5"))
	for street in _streets:
		draw_texture_rect_region(ROAD, street, street, Color.WHITE, false, false)
	draw_texture(PLAZA, -PLAZA.get_size() * 0.5)
