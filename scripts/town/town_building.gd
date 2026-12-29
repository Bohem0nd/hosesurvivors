class_name TownBuilding
extends TownObject
## A building in the hub, drawn from its BuildingData and current restoration.

const COIN := preload("res://assets/sprites/pickups/coin.png")
const GRASS := preload("res://assets/sprites/town/grass_patch.png")
const GRASS_Z := -8
## See-through while the hero is hidden behind it.
const FADED := 0.45

var data: BuildingData
## The hub keeps this pointed at the hero.
var hero: Node2D

var _sprite: Sprite2D
var _coin: Sprite2D
var _grass: Array[Sprite2D] = []
var _t: float = 0.0


func setup(p_data: BuildingData, p_hero: Node2D) -> void:
	data = p_data
	hero = p_hero
	position = data.position
	_sprite = Sprite2D.new()
	add_child(_sprite)
	# Marks a ruin the player can afford to restore right now.
	_coin = Sprite2D.new()
	_coin.texture = COIN
	_coin.scale = Vector2(2, 2)
	_coin.z_index = 1
	add_child(_coin)
	# Life returns to the ground around restored buildings.
	for x in [-0.45, 0.05, 0.5]:
		var patch := Sprite2D.new()
		patch.texture = GRASS
		patch.z_index = GRASS_Z
		patch.position = Vector2(roundf(x * data.footprint.x), -8.0 if x > 0.0 and x < 0.4 else 0.0)
		patch.flip_h = x > 0.0
		add_child(patch)
		_grass.append(patch)
	refresh()


func refresh() -> void:
	_sprite.texture = Town.texture(data)
	# 4 px below the walls are drawn as rubble, steps or grass.
	_sprite.offset.y = 4.0 - _sprite.texture.get_height() * 0.5
	for patch in _grass:
		patch.visible = Town.is_restored(data)
	_coin.visible = Town.can_restore(data)


func _process(delta: float) -> void:
	_t += delta
	var size := _sprite.texture.get_size()
	_coin.position = Vector2(0.0, 2.0 - size.y - roundf(4.0 + 3.0 * sin(_t * 4.0)))
	var hidden := hero.position.y < position.y and hero.position.y > position.y - size.y \
			and absf(hero.position.x - position.x) < size.x * 0.5
	_sprite.modulate.a = move_toward(_sprite.modulate.a, FADED if hidden else 1.0, delta * 4.0)


func solid_rect() -> Rect2:
	return Rect2(position - Vector2(data.footprint.x * 0.5, data.footprint.y), data.footprint)


func prompt() -> String:
	var verb := "VISIT" if Town.is_restored(data) else "INSPECT"
	if Town.can_restore(data):
		verb = "RESTORE"
	return "%s: %s" % [verb, data.display_name.to_upper()]


func interact(hub: TownHub) -> void:
	var panel: BuildingPanel = data.panel_script.new() if data.panel_script != null else BuildingPanel.new()
	panel.building = data
	hub.open_panel(panel)
