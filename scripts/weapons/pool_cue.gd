extends Weapon

var cooldown := 0.0


func _draw() -> void:
	draw_line(Vector2(-19, 0), Vector2(18, 0), Color("231420"), 3)
	draw_line(Vector2(-18, 0), Vector2(-5, 0), Color("b66335"), 2)
	draw_line(Vector2(-5, 0), Vector2(18, 0), Color("ffdc92"), 2)
	draw_rect(Rect2(17, -1, 2, 2), Color.CYAN)


func _process(delta: float) -> void:
	cooldown -= delta
	var target := ctx.enemies.nearest(player.position, get_range())
	var aim := player.facing
	if target != null:
		aim = player.position.direction_to(target.position)
		if aim.is_zero_approx():
			aim = Vector2.RIGHT
	rotation = aim.angle()
	position = aim * (4.0 * clampf(cooldown / get_cooldown(), 0, 1))
	if target == null or cooldown > 0:
		return
	cooldown = get_cooldown()
	AudioManager.play(data.fire_sfx, -5.0)
	var count := get_projectile_count()
	var reach := minf(18, player.position.distance_to(target.position))
	for i in count:
		var dir := aim.rotated((i - floori(count / 2.0)) * 0.24)
		var ball := ctx.projectiles.spawn(data.projectile, player.position + dir * reach,
				dir, get_damage(), get_knockback(), get_pierce(), get_area(), get_duration())
		if ball != null:
			ball.velocity *= 1.0 + 0.12 * (level - 1)
