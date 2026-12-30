class_name WobbleBehavior
extends EnemyBehavior
## Chases while weaving side to side (floating paperwork, corrupted memes).

@export var amplitude: float = 0.8   # sideways speed as a fraction of forward speed
@export var frequency: float = 3.0


func start(enemy: Enemy, _ctx: GameContext) -> void:
	enemy.state_value = randf() * TAU


func update(enemy: Enemy, _ctx: GameContext, dir: Vector2, _dist: float, delta: float) -> Vector2:
	var phase := enemy.state_value + frequency * delta
	enemy.state_value = phase
	return (dir + dir.orthogonal() * sin(phase) * amplitude) * enemy.speed
