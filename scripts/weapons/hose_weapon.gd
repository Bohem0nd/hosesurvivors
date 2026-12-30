class_name HoseWeapon
extends Weapon
## A hose: sweeps toward the nearest enemy and sprays bursts of piercing
## droplets. Used by The Holy Hose and (with different data) The Hose of Judgment.
##
## data.params:
##   stream_rate  droplets per second per jet while spraying
##   fan_deg      angle between adjacent jets
##   jitter_deg   random spread per droplet
##   turn_rate    radians/second the nozzle can swing
##   sweep_deg    side-to-side sweep while spraying
##   shake        camera shake per burst (for the big evolved hose)

## Jets start this far out when the nozzle tip would reach past the target.
const CLOSE_MUZZLE := 14.0
const CLOSE_RANGE := 30.0
const RETARGET_TIME := 0.12
const HISS_VOLUME_DB := -7.0
const HISS_FADE_TIME := 0.18

var _aim: float = 0.0
var _burst_left: float = 0.0
var _cooldown_left: float = 0.4
var _emit_accum: float = 0.0
var _retarget_t: float = 0.0
var _target: Enemy
var _spray_t: float = 0.0

var _nozzle: Sprite2D
var _hiss: AudioStreamPlayer
var _hiss_fade: Tween


func _on_setup() -> void:
	# The spray has its own player: it must last exactly as long as the burst and
	# go quiet with the weapon when the game pauses.
	_hiss = AudioStreamPlayer.new()
	_hiss.stream = AudioManager.get_stream(data.fire_sfx)
	add_child(_hiss)
	if player.holds_hose():
		return   # the character sprite already shows hose, nozzle and tank
	_nozzle = Sprite2D.new()
	_nozzle.texture = data.visual_texture
	_nozzle.offset = Vector2(6.0, 0.0)
	_nozzle.z_index = 1
	add_child(_nozzle)


func set_active(on: bool) -> void:
	super(on)
	if not on:
		_stop_hiss()


func _process(delta: float) -> void:
	_update_target(delta)
	var origin := player.position
	var desired := player.facing.angle()
	if _target != null:
		desired = (_target.position - origin).angle()
	_aim = rotate_toward(_aim, desired, float(data.params.get("turn_rate", 9.0)) * delta)
	if player.holds_hose():
		player.aim_hose(_aim)

	if _burst_left > 0.0:
		_spray(delta, origin)
	else:
		_cooldown_left -= delta
		if _cooldown_left <= 0.0 and _target != null:
			_burst_left = get_duration()
			_spray_t = 0.0
			_start_hiss()
			var shake: float = data.params.get("shake", 0.0)
			if shake > 0.0:
				ctx.camera.shake(shake)

	if _nozzle != null:
		_nozzle.rotation = _aim
		_nozzle.flip_v = absf(_aim) > PI * 0.5
		_nozzle.position = Vector2(0.0, 2.0) + Vector2.from_angle(_aim) * 3.0


func _update_target(delta: float) -> void:
	_retarget_t -= delta
	if _retarget_t > 0.0 and _target != null and _target.alive:
		return
	_retarget_t = RETARGET_TIME
	_target = ctx.enemies.nearest(player.position, get_range() * 1.05)


func _spray(delta: float, origin: Vector2) -> void:
	_burst_left -= delta
	_spray_t += delta
	_emit_accum += float(data.params.get("stream_rate", 20.0)) * delta
	var sweep := deg_to_rad(float(data.params.get("sweep_deg", 5.0))) * sin(_spray_t * 14.0)
	while _emit_accum >= 1.0:
		_emit_accum -= 1.0
		_emit(origin, _aim + sweep)
	if _burst_left <= 0.0:
		_cooldown_left = get_cooldown()
		_stop_hiss()


func _start_hiss() -> void:
	if _hiss_fade != null:
		_hiss_fade.kill()
	_hiss.volume_db = HISS_VOLUME_DB
	_hiss.pitch_scale = randf_range(0.94, 1.06)
	_hiss.play()


func _stop_hiss() -> void:
	_hiss_fade = create_tween()
	_hiss_fade.tween_property(_hiss, "volume_db", -50.0, HISS_FADE_TIME)
	_hiss_fade.tween_callback(_hiss.stop)


func _emit(origin: Vector2, aim: float) -> void:
	var count := get_projectile_count()
	var fan := deg_to_rad(float(data.params.get("fan_deg", 14.0)))
	var jitter := deg_to_rad(float(data.params.get("jitter_deg", 3.0)))
	var dmg := get_damage()
	var knock := get_knockback()
	var pierce := get_pierce()
	var size := get_area()
	var lifetime := get_range() / data.projectile.speed
	var muzzle := origin + Vector2(0.0, 2.0) + Vector2.from_angle(aim) * CLOSE_MUZZLE
	if player.holds_hose():
		var reach := get_range()
		if _target != null and _target.alive:
			reach = origin.distance_to(_target.position)
		if reach > CLOSE_RANGE:
			# The nozzle sits beside his body, so angle the jet to meet the aim line.
			muzzle = player.muzzle_position()
			aim = (origin + Vector2.from_angle(aim) * reach - muzzle).angle()
	for i in count:
		var ang := aim + (float(i) - float(count - 1) * 0.5) * fan + randf_range(-jitter, jitter)
		var dir := Vector2.from_angle(ang)
		ctx.projectiles.spawn(data.projectile, muzzle, dir, dmg, knock, pierce, size,
				lifetime * randf_range(0.9, 1.05))
		if randf() < 0.5:
			ctx.particles.emit(muzzle, dir.rotated(randf_range(-0.6, 0.6)) * randf_range(40.0, 110.0),
					0.22, Color(0.8, 0.93, 1.0), 1.0)
