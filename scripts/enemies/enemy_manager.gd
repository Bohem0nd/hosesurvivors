class_name EnemyManager
extends Node2D
## Owns every enemy: pooling, the per-frame update loop, the spatial grid,
## damage resolution and death rewards. One loop here replaces hundreds of
## per-node _process calls.
##
## Everything the movement loop reads for every enemy lives in packed arrays that
## parallel `active` (same index). Touching an Enemy object costs several times more
## than an array read, so the loop only does so for writes and rare cases.

const CONTACT_COOLDOWN := 0.8
const DESPAWN_DISTANCE := 620.0
const RESPAWN_DISTANCE := 400.0
const NUMBER_FLUSH_TIME := 0.18
const MAX_NEIGHBOURS := 5
## Walk frames and facing are refreshed for one enemy in this many per frame.
const ANIM_STAGGER := 4

var ctx: GameContext
var active: Array[Enemy] = []
var grid := SpatialGrid.new(32.0)
## Difficulty multipliers, set by the SpawnDirector as the run progresses.
var health_scale: float = 1.0
var damage_scale: float = 1.0
var speed_scale: float = 1.0
## Seconds of simulated time, for cooldowns and animation.
var clock: float = 0.0

var _positions := PackedVector2Array()
var _knock := PackedVector2Array()
var _radii := PackedFloat32Array()
## Speed of enemies that walk straight at the player, or -1 to ask their behavior.
var _chase_speed := PackedFloat32Array()
## Enemies with a flash, damage number or shield timer running.
var _timed: Array[Enemy] = []
var _frame: int = 0

var _pool: ObjectPool
var _next_uid: int = 1


func setup(p_ctx: GameContext) -> void:
	ctx = p_ctx
	y_sort_enabled = true
	# Create nodes and pack textures while loading, not in the middle of a fight.
	_pool = ObjectPool.new(self, func() -> Node: return Enemy.new(), ctx.stage.max_enemies)
	var sheets: Array[Texture2D] = []
	for wave in ctx.stage.waves:
		sheets.append(wave.enemy.texture)
	for event in ctx.stage.events:
		sheets.append(event.enemy.texture)
	if ctx.stage.final_boss != null:
		sheets.append(ctx.stage.final_boss.texture)
	Enemy.atlas().add(sheets)


func spawn(data: EnemyData, pos: Vector2) -> Enemy:
	var enemy: Enemy = _pool.acquire()
	enemy.uid = _next_uid
	_next_uid += 1
	# Bosses are tuned directly: only their damage follows the clock.
	var is_boss := data.tier == EnemyData.Tier.BOSS
	enemy.activate(data, pos, 1.0 if is_boss else health_scale, damage_scale,
			1.0 if is_boss else speed_scale)
	enemy.index = active.size()
	active.append(enemy)
	_positions.append(pos)
	_knock.append(Vector2.ZERO)
	_radii.append(enemy.radius)
	var straight := data.behavior == null or data.behavior is ChaseBehavior
	_chase_speed.append(enemy.speed if straight else -1.0)
	if data.behavior != null:
		data.behavior.start(enemy, ctx)
	if data.tier == EnemyData.Tier.BOSS:
		Events.boss_spawned.emit(enemy)
	return enemy


func count() -> int:
	return active.size()


func nearest(pos: Vector2, max_distance: float) -> Enemy:
	return grid.nearest(pos, max_distance)


## Applies damage (shield first). Returns true if the enemy died.
func damage(enemy: Enemy, amount: float, knockback: Vector2 = Vector2.ZERO) -> bool:
	if not enemy.alive:
		return false
	if enemy.shield > 0.0:
		enemy.shield_t = enemy.data.shield_regen_delay
		_run_timers(enemy)
		enemy.shield -= amount
		enemy.queue_redraw()
		if enemy.shield > 0.0:
			return false
		amount = -enemy.shield
		enemy.shield = 0.0
		ctx.rings.ring(enemy.position, enemy.radius, enemy.radius + 14.0, 0.25, Color(0.6, 0.85, 1.0), 2.0)
	elif enemy.shield_max > 0.0:
		enemy.shield_t = enemy.data.shield_regen_delay
	enemy.hp -= amount
	_knock[enemy.index] += knockback * (1.0 - enemy.data.knockback_resist)
	enemy.flash_t = 0.07
	enemy.set_flash(true)
	enemy.dmg_accum += amount
	if enemy.dmg_accum_t <= 0.0:
		enemy.dmg_accum_t = NUMBER_FLUSH_TIME
	_run_timers(enemy)
	if enemy.data.tier == EnemyData.Tier.ELITE:
		enemy.queue_redraw()
	if enemy.hp <= 0.0:
		_kill(enemy)
		return true
	return false


func _flush_number(enemy: Enemy) -> void:
	if enemy.dmg_accum >= 0.5:
		var big := enemy.dmg_accum >= 40.0
		ctx.numbers.show_number(enemy.position + Vector2(0.0, -enemy.radius),
				enemy.dmg_accum, Color(1.0, 0.85, 0.3) if big else Color.WHITE)
	enemy.dmg_accum = 0.0


func _kill(enemy: Enemy) -> void:
	var data := enemy.data
	var pos := enemy.position
	_flush_number(enemy)
	var big := data.tier != EnemyData.Tier.NORMAL
	ctx.particles.burst(pos, 22 if big else 7, data.death_color, 20.0, 120.0 if big else 80.0, 0.45, 2.0)
	ctx.rings.ring(pos, enemy.radius * 0.5, enemy.radius * (3.0 if big else 1.8), 0.25, Color(1, 1, 1, 0.8))
	if big:
		ctx.camera.shake(6.0 if data.tier == EnemyData.Tier.BOSS else 3.5)
	AudioManager.play(&"enemy_death", -6.0, 0.1)
	ctx.pickups.drop_rewards(data, pos)
	RunState.register_kill()
	_release(enemy)
	Events.enemy_killed.emit(data, pos)
	if data.tier == EnemyData.Tier.BOSS:
		Events.boss_defeated.emit(data)


## Swap-removes the enemy from `active` and every array that parallels it.
func _release(enemy: Enemy) -> void:
	enemy.alive = false
	var slot := enemy.index
	var end := active.size() - 1
	var last: Enemy = active[end]
	active[slot] = last
	last.index = slot
	_positions[slot] = _positions[end]
	_knock[slot] = _knock[end]
	_radii[slot] = _radii[end]
	_chase_speed[slot] = _chase_speed[end]
	active.resize(end)
	_positions.resize(end)
	_knock.resize(end)
	_radii.resize(end)
	_chase_speed.resize(end)
	enemy.index = -1
	enemy.set_flash(false)
	_pool.release(enemy)


## Removes every non-boss enemy without rewards (used when the boss arrives).
func clear_normals() -> void:
	for i in range(active.size() - 1, -1, -1):
		var enemy := active[i]
		if enemy.data.tier == EnemyData.Tier.NORMAL:
			ctx.particles.burst(enemy.position, 4, enemy.data.death_color, 10.0, 50.0, 0.4, 2.0)
			_release(enemy)


func _process(delta: float) -> void:
	if ctx == null:
		return
	var player := ctx.player
	var player_pos := player.position
	var player_radius := player.radius
	# Keep the wrap-around ring just off-screen, however much of the world is visible.
	var respawn_distance := maxf(RESPAWN_DISTANCE, Device.view_size().length() * 0.5 + 24.0)
	var despawn_distance := maxf(DESPAWN_DISTANCE, respawn_distance + 160.0)
	clock += delta
	_frame += 1
	var damp := maxf(0.0, 1.0 - 7.0 * delta)
	var push := minf(1.0, 8.0 * delta)
	# Last frame's grid, for separation.
	var cells := grid.head
	var next := grid.next
	var others := grid.positions
	var other_radii := grid.radii

	# Behaviors may spawn enemies meanwhile; those join in from the next frame.
	for i in active.size():
		var pos := _positions[i]
		var radius := _radii[i]
		var to_player := player_pos - pos
		var dist := to_player.length()
		var dir := to_player / dist if dist > 0.001 else Vector2.RIGHT
		var enemy := active[i]

		var chase_speed := _chase_speed[i]
		if chase_speed >= 0.0:
			pos += dir * (chase_speed * delta)
		else:
			pos += enemy.data.behavior.update(enemy, ctx, dir, dist, delta) * delta
		var knock := _knock[i]
		if knock != Vector2.ZERO:
			pos += knock * delta
			knock *= damp
			_knock[i] = knock if knock.length_squared() > 0.25 else Vector2.ZERO

		# Soft separation against a few neighbours in the same cell.
		var other := cells[grid.cell_index(pos)]
		var checks := MAX_NEIGHBOURS
		while other >= 0 and checks > 0:
			checks -= 1
			var diff := pos - others[other]
			var min_dist := radius + other_radii[other]
			var d2 := diff.length_squared()
			if d2 < min_dist * min_dist and d2 > 0.0001 and grid.items[other] != enemy:
				var d := sqrt(d2)
				pos += diff * ((min_dist - d) / d * push)
			other = next[other]

		# Contact damage.
		if dist < radius + player_radius and clock >= enemy.attack_ready and player.alive:
			enemy.attack_ready = clock + CONTACT_COOLDOWN
			player.take_damage(enemy.damage)

		# Left far behind? Wrap back to the spawn ring instead of wasting a slot.
		if dist > despawn_distance and enemy.data.tier != EnemyData.Tier.BOSS:
			pos = player_pos + Vector2.from_angle(randf() * TAU) * respawn_distance

		_positions[i] = pos
		enemy.set_position(pos)
		if (i + _frame) % ANIM_STAGGER == 0:
			enemy.animate(clock, dir.x)

	_update_timers(delta)
	grid.rebuild(player_pos, active, _positions, _radii)


func _run_timers(enemy: Enemy) -> void:
	if not enemy.timed:
		enemy.timed = true
		_timed.append(enemy)


func _update_timers(delta: float) -> void:
	for i in range(_timed.size() - 1, -1, -1):
		var enemy := _timed[i]
		var running := false
		if enemy.alive:
			if enemy.flash_t > 0.0:
				enemy.flash_t -= delta
				if enemy.flash_t <= 0.0:
					enemy.set_flash(false)
				running = true
			if enemy.dmg_accum_t > 0.0:
				enemy.dmg_accum_t -= delta
				if enemy.dmg_accum_t <= 0.0:
					_flush_number(enemy)
				running = true
			if enemy.shield < enemy.shield_max:
				enemy.shield_t -= delta
				if enemy.shield_t <= 0.0:
					enemy.shield = enemy.shield_max
					enemy.queue_redraw()
				running = true
		if not running:
			enemy.timed = false
			_timed[i] = _timed[_timed.size() - 1]
			_timed.pop_back()
