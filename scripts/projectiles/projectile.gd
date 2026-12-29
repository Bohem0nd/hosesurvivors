class_name Projectile
extends Sprite2D
## Pooled projectile. Updated by ProjectileManager.

var config: ProjectileConfig
var velocity: Vector2
var damage: float
var knockback: float
var pierce_left: int
var life: float
var radius: float
var team: int
var index: int = -1
var hit_uids: PackedInt32Array = PackedInt32Array()


func _draw() -> void:
	if config == null or not config.flaming:
		return
	var tail := -velocity.normalized().rotated(-rotation)
	var side := tail.orthogonal()
	for i in range(-1, 2):
		var tip := tail * (24 - 8 * absi(i)) + side * i * 7
		draw_colored_polygon(PackedVector2Array([tail * 5 + side * 6, tip, tail * 5 - side * 6]), Color("ff4914"))
	draw_colored_polygon(PackedVector2Array([tail * 5 + side * 4, tail * 17, tail * 5 - side * 4]), Color("ffda3a"))
