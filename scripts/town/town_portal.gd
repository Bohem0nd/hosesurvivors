class_name TownPortal
extends TownObject
## The way into a run: opens the hero and map selection.

const TEXTURE := preload("res://assets/sprites/town/portal.png")
const FRAMES := 8
const FPS := 9.0

var _sprite: Sprite2D
var _glow: Sprite2D
var _t: float = 0.0


func _ready() -> void:
	# Blue light spills onto the stones behind the ring.
	var light := GradientTexture2D.new()
	light.gradient = Gradient.new()
	light.gradient.colors = PackedColorArray([Color("479dff"), Color("122c6700")])
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.width = 168
	light.height = 152
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Sprite2D.new()
	_glow.texture = light
	_glow.material = additive
	_glow.position.y = -40
	add_child(_glow)

	_sprite = Sprite2D.new()
	_sprite.texture = TEXTURE
	_sprite.hframes = FRAMES
	_sprite.offset.y = -TEXTURE.get_height() * 0.5
	add_child(_sprite)


func _process(delta: float) -> void:
	_t += delta
	_sprite.frame = int(_t * FPS) % FRAMES
	_glow.modulate.a = 0.65 + 0.1 * sin(_t * 2.0)


func solid_rect() -> Rect2:
	return Rect2(position + Vector2(-35, -14), Vector2(70, 14))


func prompt() -> String:
	return "ENTER THE PORTAL"


func interact(hub: TownHub) -> void:
	hub.open_panel(PortalPanel.new())
