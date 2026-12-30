class_name Enemy
extends Node2D
## Pooled enemy instance. Deliberately "dumb": per-frame logic runs in EnemyManager's
## single loop, and movement comes from data.behavior.
##
## `position` is written by EnemyManager every frame from its own packed arrays, so
## read it freely but do not set it on an active enemy.
##
## Shadow and body are drawn from the shared EnemyAtlas, and a hit flash just switches
## to another region of it: no per-enemy textures or materials, so hordes batch.

static var _atlas: EnemyAtlas

var data: EnemyData
var uid: int = 0
var index: int = -1          # slot in EnemyManager.active (for O(1) removal)
var alive: bool = false
var hp: float = 0.0
var max_hp: float = 0.0
var speed: float = 0.0
var damage: float = 0.0
var radius: float = 6.0
var attack_ready: float = 0.0   # EnemyManager.clock value of the next contact hit
var flash_t: float = 0.0
var shield: float = 0.0
var shield_max: float = 0.0
var shield_t: float = 0.0
var dmg_accum: float = 0.0
var dmg_accum_t: float = 0.0
var timed: bool = false      # queued in EnemyManager's list of running timers
## Scratch space for the behavior resource (behaviors are shared, state is not).
var state: Dictionary = {}
## Same, for behaviors that only need one number (much cheaper than `state`).
var state_value: float = 0.0

var _phase: float = 0.0
var _frame: int = 0
var _flip: bool = false
var _flash: bool = false
var _region: Rect2
var _flash_region: Rect2
var _frame_size: Vector2
var _shadow_rect: Rect2


static func atlas() -> EnemyAtlas:
	if _atlas == null:
		_atlas = EnemyAtlas.new()
	return _atlas


func activate(p_data: EnemyData, pos: Vector2, hp_mult: float, dmg_mult: float,
		speed_mult: float = 1.0) -> void:
	data = p_data
	scale = Vector2.ONE * data.sprite_scale
	position = pos
	max_hp = data.max_health * hp_mult
	hp = max_hp
	speed = data.speed * speed_mult
	damage = data.damage * dmg_mult
	radius = data.radius
	attack_ready = 0.0
	flash_t = 0.0
	shield_max = data.shield
	shield = shield_max
	shield_t = 0.0
	dmg_accum = 0.0
	dmg_accum_t = 0.0
	state.clear()
	state_value = 0.0
	alive = true
	_phase = randf() * 8.0
	_frame = 0
	_flip = false
	_flash = false
	var regions := atlas().regions(data.texture)
	_region = regions[0]
	_flash_region = regions[1]
	_frame_size = Vector2(_region.size.x / maxi(1, data.hframes), _region.size.y)
	_region.size = _frame_size
	_flash_region.size = _frame_size
	var shadow_size := atlas().shadow_region.size * _frame_size.x / 16.0
	var shadow_y := _frame_size.y * 0.5 + (4.0 if data.flying else -1.0)
	_shadow_rect = Rect2(Vector2(0.0, shadow_y) - shadow_size * 0.5, shadow_size)
	queue_redraw()


func set_flash(on: bool) -> void:
	if on != _flash:
		_flash = on
		queue_redraw()


## Picks the walk frame and facing, redrawing only when something changed.
func animate(clock: float, dir_x: float) -> void:
	var frame := int((clock + _phase) * data.anim_fps) % maxi(1, data.hframes)
	var flip := dir_x < 0.0 if absf(dir_x) > 0.1 else _flip
	if frame != _frame or flip != _flip:
		_frame = frame
		_flip = flip
		queue_redraw()


func _draw() -> void:
	if data == null:
		return
	var texture := _atlas.texture
	draw_texture_rect_region(texture, _shadow_rect, _atlas.shadow_region)
	var source := _flash_region if _flash else _region
	source.position.x += _frame * _frame_size.x
	# A negative width mirrors the sprite in place.
	var target := Rect2((Vector2(0.5, 0.5) - _frame_size * 0.5).floor(), _frame_size)
	if _flip:
		target.size.x = -target.size.x
	draw_texture_rect_region(texture, target, source)
	if shield > 0.0:
		var a := 0.35 + 0.5 * (shield / shield_max)
		draw_arc(Vector2.ZERO, radius + 5.0, 0.0, TAU, 20, Color(0.5, 0.8, 1.0, a), 1.0)
	if data.tier == EnemyData.Tier.ELITE:
		var w := 20.0
		var y := -_frame_size.y * 0.5 - 5.0
		draw_rect(Rect2(-w * 0.5 - 1.0, y - 1.0, w + 2.0, 4.0), Color(0.04, 0.03, 0.06))
		draw_rect(Rect2(-w * 0.5, y, w * clampf(hp / max_hp, 0.0, 1.0), 2.0), Color(0.9, 0.3, 0.25))
