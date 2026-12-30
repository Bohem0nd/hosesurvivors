class_name TownHero
extends Node2D
## The player walking around the hub: the chosen hero without weapons or health.
## `position` is at the feet. Cutscenes move him with walk_to(), tumble() and aim().

## Reached the point given to walk_to().
signal arrived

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
var _shadow: Sprite2D
## Middle of the standing sprite, relative to the feet.
var _stand := Vector2.ZERO
## Where a cutscene is walking him to.
var _errand := Vector2.INF
var _anim_t: float = 0.0


func setup(p_data: CharacterData, p_bounds: Rect2, armed: bool = true) -> void:
	data = p_data
	bounds = p_bounds
	_shadow = Sprite2D.new()
	_shadow.texture = SHADOW
	_shadow.scale = Vector2(1.5, 1.5)
	add_child(_shadow)
	_body = Sprite2D.new()
	_body.hframes = data.frame_count
	var half := data.sprite_sheet.get_height() / float(data.aim_rows) * 0.5
	_stand.y = 1.0 - (data.foot_offset if data.foot_offset > 0.0 else half)
	_body.position = _stand
	add_child(_body)
	set_armed(armed)


## With or without the hose. Heroes who have no unarmed sheet always carry theirs.
func set_armed(armed: bool) -> void:
	armed = armed or data.unarmed_sheet == null
	_body.frame = 0  # stays valid while the number of rows changes
	_body.texture = data.sprite_sheet if armed else data.unarmed_sheet
	_body.vframes = data.aim_rows if armed else 1
	aim(0.0)


func _process(delta: float) -> void:
	var input := Vector2.ZERO
	if can_move:
		input = input_override.call() if input_override.is_valid() \
				else Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if _errand != Vector2.INF:
		var left := _errand - position
		if left.length() <= data.move_speed * delta:
			position = _errand
			_errand = Vector2.INF
			arrived.emit()
		else:
			input = left.normalized()
	input = input.limit_length()
	# One axis at a time, so walking into a wall at an angle slides along it.
	var step := input * data.move_speed * delta
	for motion: Vector2 in [Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		if _errand != Vector2.INF or not _blocked(position + motion):
			position += motion
	position = position.clamp(bounds.position, bounds.end)

	var moving := input.length_squared() > 0.01
	if absf(input.x) > 0.1:
		_body.flip_h = input.x < 0.0
	var frames := data.walk_frames if moving else data.idle_frames
	_anim_t += delta * (data.walk_fps * input.length() if moving else IDLE_FPS)
	_body.frame_coords.x = frames.x + posmod(floori(_anim_t), frames.y - frames.x + 1)


# --- Cutscenes ---------------------------------------------------------------

## Walks straight to `point`, through anything; `arrived` tells when.
func walk_to(point: Vector2) -> void:
	_errand = point


func face(left: bool) -> void:
	_body.flip_h = left


## Points the hose, if he is holding one.
func aim(angle: float) -> void:
	_body.frame_coords.y = data.aim_row(angle) if _body.vframes > 1 else 0


## Tip of the hose when aimed at `angle`, in town coordinates.
func nozzle(angle: float) -> Vector2:
	var tip := data.nozzle_tip(angle)
	return position + _stand + Vector2(-tip.x if _body.flip_h else tip.x, tip.y)


## Thrown through the air: `lift` pixels up, after `quarter_turns` (whole quarters keep
## the pixels crisp), at `size` times his height.
func tumble(lift: float, quarter_turns: int, size: float = 1.0) -> void:
	_body.rotation = quarter_turns * PI * 0.5
	_body.position = Vector2(0.0, _stand.y - lift)
	_body.scale = Vector2.ONE * size
	_shadow.scale = Vector2(1.5, 1.5) * clampf(1.0 - lift / 90.0, 0.3, 1.0)


## Flat on his face.
func lie_down() -> void:
	tumble(0.0, 1)
	_body.position.y = -6.0


func stand_up() -> void:
	tumble(0.0, 0)


func _blocked(at: Vector2) -> bool:
	for rect in solids:
		if rect.grow_individual(RADIUS, 3.0, RADIUS, 3.0).has_point(at):
			return true
	return false
