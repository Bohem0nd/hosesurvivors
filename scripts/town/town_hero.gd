class_name TownHero
extends Node2D
## The player walking around the hub: the chosen hero without weapons or health.
## `position` is at the feet.

const SHADOW := preload("res://assets/sprites/effects/shadow.png")
const RADIUS := 7.0
const IDLE_FPS := 2.4

var data: CharacterData
var bounds: Rect2
var solids: Array[Rect2] = []
## When set (tests / demos), replaces device input. Callable returning Vector2.
var input_override: Callable
var can_move: bool = true

var _body: Sprite2D
var _anim_t: float = 0.0


func setup(p_data: CharacterData, p_bounds: Rect2) -> void:
	data = p_data
	bounds = p_bounds
	var shadow := Sprite2D.new()
	shadow.texture = SHADOW
	shadow.scale = Vector2(1.5, 1.5)
	add_child(shadow)
	_body = Sprite2D.new()
	_body.texture = data.sprite_sheet
	_body.hframes = data.frame_count
	_body.vframes = data.aim_rows
	_body.frame_coords.y = data.aim_rows / 2  # hose held level
	var half := data.sprite_sheet.get_height() / float(data.aim_rows) * 0.5
	_body.offset.y = 1.0 - (data.foot_offset if data.foot_offset > 0.0 else half)
	add_child(_body)


func _process(delta: float) -> void:
	var input := Vector2.ZERO
	if can_move:
		input = input_override.call() if input_override.is_valid() \
				else Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	input = input.limit_length()
	# One axis at a time, so walking into a wall at an angle slides along it.
	var step := input * data.move_speed * delta
	for motion: Vector2 in [Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		if not _blocked(position + motion):
			position += motion
	position = position.clamp(bounds.position, bounds.end)

	var moving := input.length_squared() > 0.01
	if absf(input.x) > 0.1:
		_body.flip_h = input.x < 0.0
	var frames := data.walk_frames if moving else data.idle_frames
	_anim_t += delta * (data.walk_fps * input.length() if moving else IDLE_FPS)
	_body.frame_coords.x = frames.x + posmod(floori(_anim_t), frames.y - frames.x + 1)


func _blocked(at: Vector2) -> bool:
	for rect in solids:
		if rect.grow_individual(RADIUS, 3.0, RADIUS, 3.0).has_point(at):
			return true
	return false
