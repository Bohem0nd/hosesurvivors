extends TestSuite

const DRY_ONE := "res://resources/enemies/dry_one.tres"
const WELLKEEPER := "res://resources/enemies/wellkeeper.tres"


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
	var elite := ctx.enemies.spawn(load(WELLKEEPER), Vector2(300, 0))
	var hp := elite.hp
	ctx.enemies.damage(elite, elite.shield - 5.0)
	check_near(elite.hp, hp, "shield soaks damage")
	ctx.enemies.damage(elite, 15.0)   # 5 breaks shield, 10 spills over
	check_near(elite.shield, 0.0, "shield broken")
	check_near(elite.hp, hp - 10.0, "overflow damage applied")
	await free_game(game)


## Killing swaps the last enemy into the free slot; its state has to move with it.
func test_horde_bookkeeping_survives_kills_and_respawns() -> void:
	var game := make_game()
	var ctx := game.ctx
	game.director.set_process(false)
	ctx.player.weapons.set_active(false)
	var types: Array[EnemyData] = [load(DRY_ONE), load(WELLKEEPER),
			load("res://resources/enemies/thirsty.tres"), load("res://resources/enemies/mirage.tres")]
	# Away from the loot: a level-up or crate screen would pause the game.
	ctx.player.position = Vector2(0, 500)
	seed(9)
	for frame in 60:
		for i in 5:
			ctx.enemies.spawn(types.pick_random(), Vector2(randf_range(-250, 250), randf_range(-150, 150)))
		await tree.process_frame
		for i in 4:
			ctx.enemies.damage(ctx.enemies.active.pick_random(), 5000.0 if i < 3 else 1.0, Vector2(20, 0))
	var m := ctx.enemies
	check_eq(m.count(), 60 * 5 - RunState.kills, "every enemy accounted for")
	for list: Variant in [m._positions, m._knock, m._radii, m._chase_speed]:
		check_eq(list.size(), m.count(), "parallel array length")
	for i in m.count():
		var enemy := m.active[i]
		var straight := enemy.data.behavior is ChaseBehavior
		check(enemy.index == i and enemy.alive and enemy.visible, "slot %d" % i)
		check(m._positions[i] == enemy.position and is_equal_approx(m._radii[i], enemy.radius), "body %d" % i)
		check_near(m._chase_speed[i], enemy.speed if straight else -1.0, "speed %d" % i, 0.001)
	check(not tree.paused, "still running")
	for i in 280:   # longer than a shield takes to regenerate
		await tree.process_frame
	check(m._timed.is_empty(), "timers wind down")
	for enemy in m.active:
		check(not enemy._flash, "hit flash ends")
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


func test_magnet_pulls_in_distant_xp() -> void:
	var game := make_game()
	var ctx := game.ctx
	game.director.set_process(false)
	for i in 40:
		ctx.pickups.spawn(Pickup.Kind.COIN, Vector2.from_angle(i) * 200.0, 1.0, 10.0 if i % 2 == 0 else 0.0)
	for i in 30:
		await tree.process_frame
	check_eq(ctx.pickups.active.size(), 40, "out of reach")
	ctx.pickups.spawn(Pickup.Kind.MAGNET, ctx.player.position + Vector2(5, 0), 1.0)
	for i in 120:
		await tree.process_frame
	check_eq(ctx.pickups.active.size(), 0, "everything collected")
	check(ctx.pickups._moving.is_empty(), "nothing left in motion")
	check_eq(RunState.coins, 40, "each coin counted once")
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


func test_wastelands_enemy_sheets() -> void:
	var stage: StageData = load("res://resources/stages/dry_wastelands.tres")
	var roster := {stage.final_boss.id: stage.final_boss}
	for wave in stage.waves:
		roster[wave.enemy.id] = wave.enemy
	for event in stage.events:
		roster[event.enemy.id] = event.enemy
	var expected := {
		&"dry_one": Vector2i(16, 16), &"tumblehose": Vector2i(16, 16),
		&"thirsty": Vector2i(16, 16), &"mirage": Vector2i(16, 16),
		&"silt_ram": Vector2i(20, 21), &"wellkeeper": Vector2i(20, 25),
		&"great_drying": Vector2i(64, 64),
	}
	check_eq(roster.size(), expected.size(), "Wastelands roster size")
	for id in expected:
		var enemy: EnemyData = roster.get(id)
		check(enemy != null and enemy.texture != null, "%s has a sheet" % id)
		if enemy == null or enemy.texture == null:
			continue
		check_eq(enemy.hframes, 2, "%s frame count" % id)
		var size: Vector2i = expected[id]
		var sheet := enemy.texture.get_image()
		check_eq(sheet.get_size(), Vector2i(size.x * 2, size.y), "%s sheet size" % id)
		var first := sheet.get_region(Rect2i(Vector2i.ZERO, size))
		var second := sheet.get_region(Rect2i(Vector2i(size.x, 0), size))
		check(not first.is_invisible() and not second.is_invisible(), "%s visible frames" % id)
		check(first.get_data() != second.get_data(), "%s distinct frames" % id)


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


func test_enemies_toughen_over_the_run() -> void:
	var game := make_game()
	var ctx := game.ctx
	var data: EnemyData = load(DRY_ONE)
	RunState.time = 0.0
	game.director._process(0.0)
	var early := ctx.enemies.spawn(data, Vector2(300, 0))
	check_near(early.speed, data.speed, "base speed at the start")
	RunState.time = 540.0
	game.director._next_event = game.director._events.size()
	game.director._process(0.0)
	var late := ctx.enemies.spawn(data, Vector2(300, 0))
	check(late.max_hp > early.max_hp * 4.0, "late enemies have far more health")
	check(late.speed > early.speed, "late enemies are faster")
	check(late.damage > early.damage, "late enemies hit harder")
	await free_game(game)


## An enemy faster than Jon latches on and hits until he dies, whatever the player does.
func test_no_enemy_outruns_jon() -> void:
	var stage: StageData = load("res://resources/stages/dry_wastelands.tres")
	var jon: CharacterData = load("res://resources/characters/jon_hose.tres")
	var scale := 1.0 + stage.speed_scale_per_minute * stage.duration / 60.0
	for wave in stage.waves:
		var top := wave.enemy.speed * scale
		if wave.enemy.behavior is AccelerateNearBehavior:
			top *= (wave.enemy.behavior as AccelerateNearBehavior).speed_multiplier
		check(top < jon.move_speed, "%s tops out at %d" % [wave.enemy.id, top])


func test_boss_arrival_clears_the_horde() -> void:
	var game := make_game()
	var ctx := game.ctx
	for i in 10:
		ctx.enemies.spawn(load(DRY_ONE), Vector2(300 + i * 10, 0))
	game.director._spawn_boss()
	check_eq(ctx.enemies.count(), 1, "only the boss remains")
	check(ctx.enemies.active[0].data.tier == EnemyData.Tier.BOSS, "and it is the boss")
	await free_game(game)


## Otherwise the horde soaks up every droplet and the boss fight never ends.
func test_horde_stays_small_during_the_boss() -> void:
	var game := make_game()
	var director := game.director
	RunState.boss_phase = true
	director._spawn_batch(load(DRY_ONE), SpawnDirector.BOSS_PHASE_MAX_ENEMIES + 50, false)
	check_eq(game.ctx.enemies.count(), SpawnDirector.BOSS_PHASE_MAX_ENEMIES, "capped during the boss")
	RunState.boss_phase = false
	director._spawn_batch(load(DRY_ONE), 10, false)
	check_eq(game.ctx.enemies.count(), SpawnDirector.BOSS_PHASE_MAX_ENEMIES + 10, "not before")
	await free_game(game)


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
