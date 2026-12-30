extends TestSuite

const DRY_ONE := "res://resources/enemies/dry_one.tres"
const BUREAUCRAT := "res://resources/enemies/bureaucrat.tres"


func test_weapon_stats_follow_levels_and_player_stats() -> void:
	var game := make_game()
	var player := game.ctx.player
	var hose := player.weapons.get_weapon(&"holy_hose")
	var base_damage := hose.get_damage()
	var base_count := hose.get_projectile_count()
	var base_cd := hose.get_cooldown()
	check_near(base_damage, hose.data.damage, "level 1 damage")
	player.weapons.level_up(&"holy_hose")   # +2 damage
	check_near(hose.get_damage(), base_damage + 2.0, "level 2 damage")
	player.weapons.level_up(&"holy_hose")   # +1 jet
	check_eq(hose.get_projectile_count(), base_count + 1, "level 3 jets")
	player.stats.add_modifier(&"damage_water", StatModifier.Mode.PERCENT, 0.2)
	check_near(hose.get_damage(), (base_damage + 2.0) * 1.2, "water tag multiplier", 0.001)
	player.stats.add_modifier(Stats.ATTACK_SPEED, StatModifier.Mode.PERCENT, 0.5)
	check_near(hose.get_cooldown(), base_cd / 1.5, "attack speed shortens cooldown", 0.001)
	await free_game(game)


func test_enemy_damage_kill_and_rewards() -> void:
	var game := make_game()
	var ctx := game.ctx
	var kills_before := RunState.kills
	var enemy := ctx.enemies.spawn(load(DRY_ONE), Vector2(300, 0))
	check_eq(ctx.enemies.count(), 1, "spawned")
	check(not ctx.enemies.damage(enemy, enemy.hp - 1.0), "survives non-lethal damage")
	check(ctx.enemies.damage(enemy, 5.0), "dies on lethal damage")
	check_eq(ctx.enemies.count(), 0, "removed from active list")
	check_eq(RunState.kills, kills_before + 1, "kill counted")
	check(ctx.pickups.active.size() >= 1, "dropped a pickup")
	check(not ctx.enemies.damage(enemy, 5.0), "dead enemies ignore damage")
	await free_game(game)


func test_shield_absorbs_then_breaks() -> void:
	var game := make_game()
	var ctx := game.ctx
	var elite := ctx.enemies.spawn(load(BUREAUCRAT), Vector2(300, 0))
	var hp := elite.hp
	ctx.enemies.damage(elite, elite.shield - 5.0)
	check_near(elite.hp, hp, "shield soaks damage")
	ctx.enemies.damage(elite, 15.0)   # 5 breaks shield, 10 spills over
	check_near(elite.shield, 0.0, "shield broken")
	check_near(elite.hp, hp - 10.0, "overflow damage applied")
	await free_game(game)


func test_projectile_hits_and_pierces() -> void:
	var game := make_game()
	var ctx := game.ctx
	var data: EnemyData = load(DRY_ONE)
	var a := ctx.enemies.spawn(data, Vector2(200, 0))
	var b := ctx.enemies.spawn(data, Vector2(230, 0))
	await tree.process_frame   # let the grid pick them up
	var config: ProjectileConfig = load("res://resources/projectiles/water_droplet.tres")
	ctx.projectiles.spawn(config, Vector2(170, 0), Vector2.RIGHT, 1.0, 0.0, 1, 1.0, 1.0)
	for i in 30:
		await tree.process_frame
	check(a.hp < a.max_hp, "first enemy hit")
	check(b.hp < b.max_hp, "pierced through to second enemy")
	check_eq(ctx.projectiles.active.size(), 0, "projectile consumed after pierce budget")
	await free_game(game)


func test_xp_pickup_is_collected() -> void:
	var game := make_game()
	var ctx := game.ctx
	var xp_before := RunState.xp
	ctx.pickups.spawn(Pickup.Kind.XP, ctx.player.position + Vector2(12, 0), 1.0)
	for i in 60:
		await tree.process_frame
	check_eq(ctx.pickups.active.size(), 0, "pickup collected")
	check_eq(RunState.xp, xp_before + 1, "xp granted")
	await free_game(game)


func test_player_armor_and_death() -> void:
	var game := make_game()
	var player := game.ctx.player
	player.invulnerable = false
	player.stats.add_modifier(Stats.ARMOR, StatModifier.Mode.FLAT, 0.5)
	player.take_damage(20.0)
	check_near(player.health.health, 90.0, "armor halves damage")
	player.take_damage(20.0)
	check_near(player.health.health, 90.0, "i-frames block the immediate second hit")
	for i in 30:
		await tree.process_frame
	player.take_damage(1000.0)
	check(not player.alive, "player dies")
	await free_game(game)


func test_stage_data_is_sane() -> void:
	var stage: StageData = load("res://resources/stages/dry_wastelands.tres")
	check_near(stage.duration, 600.0, "10 minute stage")
	check(stage.final_boss != null and stage.final_boss.tier == EnemyData.Tier.BOSS, "has a boss")
	var types := {}
	var has_elite := false
	for wave in stage.waves:
		types[wave.enemy.id] = true
		check(wave.enemy.behavior != null, "%s has a behavior" % wave.enemy.id)
	for event in stage.events:
		has_elite = has_elite or event.enemy.tier == EnemyData.Tier.ELITE
	check(types.size() >= 3, "at least three basic enemy archetypes")
	check(has_elite, "has an elite event")


## Spawns per second summed over every wave active at time `t`, optionally weighted by enemy health.
func _pressure(stage: StageData, t: float, by_health: bool) -> float:
	var total := 0.0
	for wave in stage.waves:
		if t < wave.start_time or t > wave.end_time:
			continue
		var f := inverse_lerp(wave.start_time, wave.end_time, t)
		var rate := lerpf(wave.count_start, wave.count_end, f) / lerpf(wave.interval_start, wave.interval_end, f)
		total += rate * (wave.enemy.max_health if by_health else 1.0)
	return total


func test_waves_escalate() -> void:
	var stage: StageData = load("res://resources/stages/dry_wastelands.tres")
	for minute in range(1, 11):
		var now := minute * 60.0
		var before := now - 60.0
		check(_pressure(stage, now, false) > _pressure(stage, before, false), "more enemies at %d:00" % minute)
		check(_pressure(stage, now, true) / _pressure(stage, now, false)
				>= _pressure(stage, before, true) / _pressure(stage, before, false) * 0.8,
				"enemies do not get easier at %d:00" % minute)
	var early := _pressure(stage, 60.0, true) / _pressure(stage, 60.0, false)
	var late := _pressure(stage, 600.0, true) / _pressure(stage, 600.0, false)
	check(late > early * 2.0, "the average late enemy is much tougher")


func test_jon_holds_and_aims_the_hose() -> void:
	var game := make_game()
	var player := game.ctx.player
	var body := player._body
	check(player.holds_hose(), "Jon's sheet has aim rows")
	var middle := player.data.aim_rows / 2
	player.aim_hose(0.0)
	check(not body.flip_h, "aims right")
	check_eq(body.frame_coords.y, middle, "level row")
	check(player.muzzle_position().x > player.position.x + 10.0, "muzzle on the right")
	player.aim_hose(PI)
	check(body.flip_h, "aims left")
	check_eq(body.frame_coords.y, middle, "level row, mirrored")
	check(player.muzzle_position().x < player.position.x - 10.0, "muzzle on the left")
	player.aim_hose(-PI * 0.5)
	check_eq(body.frame_coords.y, 0, "top row aims up")
	check(body.flip_h, "straight up keeps the current side")
	player.aim_hose(PI * 0.5)
	check_eq(body.frame_coords.y, player.data.aim_rows - 1, "bottom row aims down")
	await free_game(game)


func test_hose_jet_reaches_a_lone_target_from_every_angle() -> void:
	var game := make_game()
	var ctx := game.ctx
	var hose := ctx.player.weapons.get_weapon(&"holy_hose") as HoseWeapon
	var origin := ctx.player.position
	for dist: float in [11.0, 20.0, 31.0, 45.0, 110.0]:
		for i in 24:
			var dir := Vector2.from_angle(TAU * i / 24.0)
			var enemy := ctx.enemies.spawn(load(DRY_ONE), origin + dir * dist)
			hose._target = enemy
			ctx.player.aim_hose(dir.angle())
			ctx.projectiles.clear_team(ProjectileManager.Team.PLAYER)
			hose._emit(origin, dir.angle())
			var drop := ctx.projectiles.active[0]
			var closest := Geometry2D.get_closest_point_to_segment(enemy.position, drop.position,
					drop.position + drop.velocity * drop.life)
			check(closest.distance_to(enemy.position) <= enemy.radius + drop.radius,
					"jet misses at %d px, %d degrees" % [dist, 15 * i])
			ctx.enemies.clear_normals()
	await free_game(game)


func test_slayer_bank_and_evolution() -> void:
	var game := make_game()
	var ctx := game.ctx
	var hero: CharacterData = load("res://resources/characters/the_slayer.tres")
	var cue := ctx.player.weapons.add_weapon(hero.starting_weapon)
	ctx.enemies.spawn(load(DRY_ONE), Vector2(120, 0))
	await tree.process_frame
	await tree.process_frame
	check(not ctx.projectiles.active.is_empty(), "cue auto-fires")
	if not ctx.projectiles.active.is_empty():
		var ball := ctx.projectiles.active[0]
		ball.hit_uids.append(123)
		ball.position = ctx.camera.position + Device.view_size() * 0.5
		ball.velocity = Vector2(100, 100)
		ctx.projectiles._process(0.01)
		check(ball.velocity.x < 0 and ball.velocity.y < 0, "corner rebounds both axes")
		check(ball.hit_uids.is_empty(), "bank resets prior targets")
	for i in 7:
		var duration := cue.get_duration()
		cue.level_up()
		check(cue.get_duration() > duration, "longer travel at each level")
	var evolved := ctx.player.weapons.evolve(cue.data.id)
	check(evolved.data.projectile.flaming and evolved.data.projectile.ricochet, "flaming banks")
	await free_game(game)


func test_hose_hiss_lasts_as_long_as_the_burst() -> void:
	var game := make_game()
	var hose := game.ctx.player.weapons.get_child(0) as HoseWeapon
	hose.set_process(false)
	for id: String in ["holy_hose", "hose_of_judgment"]:
		var weapon: WeaponData = load("res://resources/weapons/%s.tres" % id)
		check(AudioManager.get_stream(weapon.fire_sfx).get_length() > weapon.duration * 1.4, "%s hiss outlasts burst" % id)
	hose._start_hiss()
	check(hose._hiss.playing, "hiss plays while spraying")
	game.ctx.player.weapons.set_active(false)
	await tree.create_timer(HoseWeapon.HISS_FADE_TIME + 0.2).timeout
	check(not hose._hiss.playing, "hiss stops when the weapon does")
	await free_game(game)
