class_name ScrapheapBehavior
extends EnemyBehavior
## Guardian: The Scrapheap. Drags itself after the player and takes turns between
##   1. Scrap Rain - danger circles on and around the player.
##   2. Ram        - strobes on the spot, then charges in a straight line.
## Below half health it attacks more often.

@export var attack_interval: float = 3.0
@export var zone_count: int = 3
@export var zone_radius: float = 26.0
@export var zone_delay: float = 1.0
@export var zone_damage: float = 14.0
@export var ram_windup: float = 0.7
@export var ram_time: float = 0.8
@export var ram_speed: float = 170.0


func start(enemy: Enemy, _ctx: GameContext) -> void:
	enemy.state[&"timer"] = 1.5
	enemy.state[&"ram_next"] = false
	enemy.state[&"windup"] = 0.0
	enemy.state[&"ram"] = 0.0
	enemy.state[&"heading"] = Vector2.ZERO


func update(enemy: Enemy, ctx: GameContext, dir: Vector2, _dist: float, delta: float) -> Vector2:
	var windup: float = enemy.state[&"windup"]
	if windup > 0.0:
		windup -= delta
		enemy.state[&"windup"] = windup
		enemy.set_flash(int(windup * 16.0) % 2 == 0)
		if windup <= 0.0:
			enemy.set_flash(false)
			enemy.state[&"ram"] = ram_time
			enemy.state[&"heading"] = dir
			AudioManager.play(&"boss_attack")
		return Vector2.ZERO
	var ram: float = enemy.state[&"ram"]
	if ram > 0.0:
		enemy.state[&"ram"] = ram - delta
		ctx.particles.burst(enemy.position + Vector2(0, enemy.radius), 1, enemy.data.death_color, 10.0, 40.0, 0.4, 2.0)
		return (enemy.state[&"heading"] as Vector2) * ram_speed

	var timer: float = enemy.state[&"timer"] - delta
	if timer <= 0.0:
		timer = attack_interval * (0.65 if enemy.hp < enemy.max_hp * 0.5 else 1.0)
		if enemy.state[&"ram_next"]:
			enemy.state[&"windup"] = ram_windup
			AudioManager.play(&"telegraph")
		else:
			_scrap_rain(ctx)
		enemy.state[&"ram_next"] = not enemy.state[&"ram_next"]
	enemy.state[&"timer"] = timer
	return dir * enemy.speed


func _scrap_rain(ctx: GameContext) -> void:
	AudioManager.play(&"telegraph")
	for i in zone_count:
		var pos := ctx.player.position + ctx.player.velocity * 0.5
		if i > 0:
			pos = ctx.player.position + Vector2.from_angle(randf() * TAU) * randf_range(35.0, 90.0)
		var zone := TelegraphZone.new()
		zone.setup(ctx, pos, zone_radius, zone_delay + 0.1 * i, zone_damage)
		ctx.hazards.add_child(zone)
