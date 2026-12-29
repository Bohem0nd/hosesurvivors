class_name TownPortal
extends TownObject
## The way into a run: opens the hero and map selection.

const TEXTURE := preload("res://assets/sprites/town/portal.png")
const FRAMES := 8
const FPS := 9.0

var _sprite: Sprite2D
var _t: float = 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = TEXTURE
	_sprite.hframes = FRAMES
	_sprite.offset.y = -TEXTURE.get_height() * 0.5
	add_child(_sprite)


func _process(delta: float) -> void:
	_t += delta
	_sprite.frame = int(_t * FPS) % FRAMES


func solid_rect() -> Rect2:
	return Rect2(position + Vector2(-35, -14), Vector2(70, 14))


func prompt() -> String:
	return "ENTER THE PORTAL"


func interact(hub: TownHub) -> void:
	hub.open_panel(PortalPanel.new())
