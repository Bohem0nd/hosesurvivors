class_name DebrisPile
extends Node2D
## A heap of sand and scrap that player projectiles wash away. It sinks into the
## ground as it takes damage. Owned by TruckWreck.

const TEXTURE := preload("res://assets/sprites/environment/debris_piles.png")
const VARIANTS := 3
const HEALTH := 240.0
const RADIUS := 13.0
const DUST := Color("c49662")
## How much of the heap is left standing just before it gives way.
const LOWEST := 0.45

var cleared: bool = false
## Marks a projectile that has hit this pile. Negative, as enemies count up from 1.
var uid: int

var _max_health := HEALTH
var _health := HEALTH
var _variant: int
var _lift: float
var _sprite: Sprite2D
var _flash: float = 0.0


func _init(index: int, lift: float) -> void:
	uid = -1 - index
	_lift = lift
	_variant = index % VARIANTS
	_sprite = Sprite2D.new()
	_sprite.texture = TEXTURE
	_sprite.region_enabled = true
	add_child(_sprite)
	_sink()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		_sprite.modulate = Color(1.5, 1.5, 1.5) if _flash > 0.0 else Color.WHITE


## Where shots should land: the body of the heap, not its front edge.
func middle() -> Vector2:
	return global_position - Vector2(0, 9 + _lift)


## Makes it take `scale` times as much to clear. Call before it has been damaged.
func harden(scale_by: float) -> void:
	_max_health = HEALTH * scale_by
	_health = _max_health


## Returns true if this was the hit that cleared it.
func damage(amount: float) -> bool:
	if cleared:
		return false
	_health -= amount
	_flash = 0.06
	cleared = _health <= 0.0
	visible = not cleared
	_sink()
	return cleared


func _sink() -> void:
	var size := TEXTURE.get_size() / Vector2(VARIANTS, 1)
	var height := ceilf(size.y * lerpf(LOWEST, 1.0, clampf(_health / _max_health, 0.0, 1.0)))
	_sprite.region_rect = Rect2(_variant * size.x, 0.0, size.x, height)
	_sprite.offset.y = -height * 0.5 - _lift
