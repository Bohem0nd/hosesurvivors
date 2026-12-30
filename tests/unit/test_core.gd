extends TestSuite


func _enemies(n: int, spread: float, rng: RandomNumberGenerator) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in n:
		var e := Enemy.new()
		e.position = Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))
		e.radius = rng.randf_range(4.0, 10.0)
		e.uid = i
		out.append(e)
	return out


func test_grid_query_matches_brute_force() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var enemies := _enemies(300, 400.0, rng)
	var grid := SpatialGrid.new(32.0)
	for e in enemies:
		grid.insert(e)
	for trial in 40:
		var pos := Vector2(rng.randf_range(-400, 400), rng.randf_range(-400, 400))
		var radius := rng.randf_range(2.0, 60.0)
		var got: Array[Enemy] = []
		grid.query_circle(pos, radius, got)
		var expected := 0
		for e in enemies:
			if e.position.distance_to(pos) <= radius + e.radius:
				expected += 1
		check_eq(got.size(), expected, "query_circle trial %d" % trial)
	for e in enemies:
		e.free()


func test_grid_nearest_matches_brute_force() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var enemies := _enemies(200, 500.0, rng)
	var grid := SpatialGrid.new(32.0)
	for e in enemies:
		grid.insert(e)
	for trial in 40:
		var pos := Vector2(rng.randf_range(-500, 500), rng.randf_range(-500, 500))
		var max_d := rng.randf_range(20.0, 300.0)
		var best: Enemy = null
		var best_d := max_d
		for e in enemies:
			var d := e.position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = e
		check(grid.nearest(pos, max_d) == best, "nearest trial %d" % trial)
	for e in enemies:
		e.free()


func test_grid_clear() -> void:
	var grid := SpatialGrid.new(32.0)
	var e := Enemy.new()
	grid.insert(e)
	grid.clear()
	check(grid.nearest(Vector2.ZERO, 100.0) == null, "empty after clear")
	e.free()


func test_object_pool_reuses_nodes() -> void:
	var parent := Node.new()
	host.add_child(parent)
	var pool := ObjectPool.new(parent, func() -> Node: return Node2D.new(), 3)
	check_eq(pool.total_created, 3, "prewarm")
	var a := pool.acquire()
	var b := pool.acquire()
	check_eq(pool.free_count(), 1, "free after two acquires")
	pool.release(a)
	pool.release(b)
	var c := pool.acquire()
	check(c == a or c == b, "acquire returns a released node")
	check_eq(pool.total_created, 3, "no new allocations")
	for i in 5:
		pool.acquire()
	check_eq(pool.total_created, 6, "grows on demand")
	parent.free()


func test_health_component() -> void:
	var h := HealthComponent.new()
	h.setup(100.0)
	var died := [false]
	h.died.connect(func() -> void: died[0] = true)
	h.damage(30.0)
	check_near(h.health, 70.0, "after damage")
	check_near(h.heal(50.0), 30.0, "heal clamps to max")
	h.set_max(120.0)
	check_near(h.health, 120.0, "raising max grants the difference")
	h.damage(500.0)
	check(died[0] and h.is_dead(), "dies at zero")
	check_near(h.heal(10.0), 0.0, "no healing the dead")
	h.free()


func test_combat_blips_do_not_cut_off_jingles() -> void:
	AudioManager.play(&"boss_intro")
	var intro := AudioManager.get_stream(&"boss_intro")
	var voice: AudioStreamPlayer = null
	for v in AudioManager._voices:
		if v.stream == intro:
			voice = v
	check(voice != null, "boss intro got a voice")
	# Heavy combat for 0.8 s of the 1.6 s intro.
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 800:
		for id: StringName in [&"water_hit", &"enemy_death", &"xp_pickup", &"coin_pickup"]:
			AudioManager.play(id)
		await tree.create_timer(0.02, true, false, true).timeout
	check(voice != null and voice.stream == intro, "boss intro kept its voice")


func test_every_sound_hook_has_a_file() -> void:
	var stage: StageData = load("res://resources/stages/dry_wastelands.tres")
	for event in stage.events:
		if event.sfx != &"":
			check(AudioManager.get_stream(event.sfx) != null, "event sound %s" % event.sfx)
	for id: String in ["holy_hose", "hose_of_judgment", "break_shot", "inferno"]:
		var weapon: WeaponData = load("res://resources/weapons/%s.tres" % id)
		check(AudioManager.get_stream(weapon.fire_sfx) != null, "%s fire sound" % id)
		check(AudioManager.get_stream(weapon.projectile.hit_sfx) != null, "%s hit sound" % id)
