class_name TownPortal
extends TownObject
## The way into a run: opens the hero and map selection. Dormant until Jon arrives.

const TEXTURE := preload("res://assets/sprites/town/portal.png")
const AWAKEN := preload("res://assets/sprites/town/portal_awaken.png")
## Both strips have this many frames.
const FRAMES := 8
const FPS := 9.0

## 0 is dead, 1 fully open.
var opening: float = 1.0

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
	if opening >= 1.0:
		_sprite.texture = TEXTURE
		_sprite.frame = int(_t * FPS) % FRAMES
	else:
		_sprite.texture = AWAKEN
		_sprite.frame = ceili(maxf(opening, 0.0) * (FRAMES - 1))


## Middle of the ring.
func eye() -> Vector2:
	return position + Vector2(0, -44)


func solid_rect() -> Rect2:
	return Rect2(position + Vector2(-35, -14), Vector2(70, 14))


func prompt() -> String:
	return "ENTER THE PORTAL" if SaveManager.data["met_hosi"] else "EXAMINE THE PORTAL"


func interact(hub: TownHub) -> void:
	if SaveManager.data["met_hosi"]:
		hub.open_panel(PortalPanel.new())
	else:
		hub.hud.announce("NOT AGAIN", "Better ask that fellow by the church first.")
