extends Node
## Stress benchmark: holds a fixed number of enemies on screen around a fully
## upgraded hero and reports where the frame time goes.
##
##   godot --headless res://tests/bench.tscn -- [--counts=150,450,1000] [--frames=300] [--hero=the_slayer] [--effects]
##
## The simulation is stepped at a fixed 60 Hz whatever the real frame rate, so two
## builds do the same work. Headless shows script cost only; run it with a display, or
## as a web build (see ARCHITECTURE.md, section 7), to include rendering.
## --effects also keeps puddles, particles, damage numbers and pickups near their caps.
##
##   script  all _process callbacks        draw  _draw callbacks + render submission

const ENEMIES: Array[String] = ["dry_one", "dry_one", "unregistered_hours", "thirsty",
		"corrupted_meme", "outlook_demon"]
const WARMUP := 120

var counts: Array[int] = [150, 450, 1000]
var frames := 300
var effects := false
var game: Game
var step := -1
var frame := 0
var _data: Array[EnemyData] = []
var _script: Array[float] = []
var _total: Array[float] = []
var _calls := 0.0
var _projectiles := 0.0
var _begin := 0
var _script_end := 0


## Runs after everything else in the frame, to time the script part.
class Tail extends Node:
	var bench: Node

	func _process(_delta: float) -> void:
		bench._script_end = Time.get_ticks_usec()


func _ready() -> void:
	process_priority = -1000
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--counts="):
			counts.clear()
			for part in arg.get_slice("=", 1).split(","):
				counts.append(int(part))
		elif arg.begins_with("--frames="):
			frames = int(arg.get_slice("=", 1))
		elif arg == "--effects":
			effects = true
		elif arg.begins_with("--hero="):
			Router.pending_character = load("res://resources/characters/%s.tres" % arg.get_slice("=", 1))
	seed(7)
	SaveManager.persist = false
	SaveManager.load_game()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for id in ENEMIES:
		_data.append(load("res://resources/enemies/%s.tres" % id))

	game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(game)
	game.director.set_process(false)
	var player := game.ctx.player
	player.invulnerable = true
	player.input_override = func() -> Vector2: return Vector2.from_angle(RunState.time * 0.5)
	# A late-game build: evolved weapon, extra jets, damage that kills about as fast
	# as the horde can be refilled.
	player.weapons.evolve(player.weapons.weapons[0].data.id)
	player.stats.add_modifier(Stats.PROJECTILE_COUNT, StatModifier.Mode.FLAT, 2.0)
	game.ctx.enemies.health_scale = 6.0
	var tail := Tail.new()
	tail.bench = self
	tail.process_priority = 1000
	add_child(tail)
	if DisplayServer.get_name() == "headless":
		get_tree().process_frame.connect(_on_frame_drawn)   # nothing is ever drawn
	else:
		RenderingServer.frame_post_draw.connect(_on_frame_drawn)
	_next_step()


func _next_step() -> void:
	step += 1
	frame = 0
	_script.clear()
	_total.clear()
	_calls = 0.0
	_projectiles = 0.0
	if step >= counts.size():
		_log("BENCH DONE")
		set_process(false)
		get_tree().quit()


func _process(_delta: float) -> void:
	# No level-up screens: they would pause the run.
	RunState.level = 1
	RunState.xp = -1000000
	var enemies := game.ctx.enemies
	while enemies.count() < counts[step]:
		var pos := game.director.edge_position()
		if frame < 2:   # start with the screen already full
			pos = game.ctx.player.position + (pos - game.ctx.player.position) * sqrt(randf_range(0.05, 1.0))
		enemies.spawn(_data[enemies.count() % _data.size()], pos)
	_begin = Time.get_ticks_usec()
	if effects:
		_add_effects()


## Enough of everything per frame to stay close to each system's cap.
func _add_effects() -> void:
	var ctx := game.ctx
	ctx.rings.puddle(_on_screen(), 7.0, 1.4, Color(0.2, 0.42, 0.75, 0.45))
	ctx.rings.ring(_on_screen(), 3.0, 11.0, 0.25, Color(1, 1, 1, 0.8))
	for i in 4:
		ctx.particles.burst(_on_screen(), 7, Color(0.5, 0.8, 1.0), 25.0, 90.0, 0.35, 1.0)
	for i in 2:
		ctx.numbers.show_number(_on_screen(), randf_range(1.0, 60.0))
	while ctx.pickups.active.size() < 300:
		ctx.pickups.spawn(Pickup.Kind.XP, _on_screen(), 1.0)


func _on_screen() -> Vector2:
	var half := Device.view_size() * 0.5
	return game.ctx.player.position + Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y))


func _on_frame_drawn() -> void:
	if step >= counts.size() or _begin == 0:
		return
	var now := Time.get_ticks_usec()
	frame += 1
	if frame <= WARMUP:
		return
	_script.append((_script_end - _begin) / 1000.0)
	_total.append((now - _begin) / 1000.0)
	_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_projectiles += game.ctx.projectiles.active.size()
	if frame < WARMUP + frames:
		return
	var script := _mean(_script)
	var total := _mean(_total)
	_total.sort()
	_log("[bench] enemies=%4d  script=%6.2f ms  draw=%6.2f ms  total=%6.2f ms  p95=%6.2f ms  draw_calls=%4d  projectiles=%d" % [
		counts[step], script, total - script, total, _total[int(_total.size() * 0.95)],
		_calls / frames, _projectiles / frames])
	_next_step()


func _mean(values: Array[float]) -> float:
	var sum := 0.0
	for v in values:
		sum += v
	return sum / values.size()


func _log(text: String) -> void:
	if OS.has_feature("web"):
		print(text)
	else:
		printerr(text)
