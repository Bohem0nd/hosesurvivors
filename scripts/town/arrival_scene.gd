class_name ArrivalScene
extends Node
## Opening cutscene: Hosetown in ruins, the long dead portal stirs, bursts open and
## throws out a man with no hose and no memory. Plays once per save.

signal finished

## The moonlit keep on the skyline; the pan down passes the church and Hósi.
const KEEP_VIEW := Vector2(0, -340)
const DUST := Color("8b97b4")
const PORTAL_VIEW := Vector2(0, 0)
## Seconds in the air, and how high above a straight line from ring to ground.
const FLIGHT := 0.8
const ARC := 46.0

var _hub: TownHub
var _tween: Tween
var _landing: Vector2


func play(hub: TownHub) -> void:
	_hub = hub
	_landing = hub.hero.position
	hub.hero.can_move = false
	hub.hero.visible = false
	hub.portal.opening = 0.0
	hub.camera.target = null
	hub.camera.position = KEEP_VIEW
	hub.hud.set_cinematic(true)
	hub.hud.announce("HOSETOWN", "What is left of it.")
	AudioManager.stop_music()

	_tween = create_tween()
	_tween.tween_interval(2.8)
	_tween.tween_property(hub.camera, "position", PORTAL_VIEW, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_interval(1.1)
	_tween.tween_callback(AudioManager.play.bind(&"boss_intro"))
	_tween.tween_method(_stir, 0.0, 1.0, 1.7)
	_tween.tween_callback(AudioManager.play.bind(&"telegraph"))
	_tween.tween_method(_open, 0.0, 1.0, 1.1)
	_tween.tween_callback(_burst)
	_tween.tween_interval(0.7)
	_tween.tween_callback(_throw_out)
	_tween.tween_method(_fly, 0.0, 1.0, FLIGHT)
	_tween.tween_callback(_land)
	_tween.tween_interval(1.5)
	_tween.tween_callback(_get_up)
	for left: bool in [true, false]:
		_tween.tween_interval(0.6)
		_tween.tween_callback(hub.hero.face.bind(left))
	_tween.tween_interval(0.6)
	_tween.tween_callback(finish)


## Ends the scene, from wherever it is.
func finish() -> void:
	if _tween == null:
		return
	_tween.kill()
	_tween = null
	var hero := _hub.hero
	hero.position = _landing
	hero.visible = true
	hero.can_move = true
	hero.stand_up()
	hero.face(false)
	_hub.portal.opening = 1.0
	_hub.camera.target = hero
	_hub.hud.set_cinematic(false)
	AudioManager.play_music(Town.data.music)
	finished.emit()
	queue_free()


## Sparks and coughs along the ring; the pane flickers but does not hold.
func _stir(t: float) -> void:
	_hub.camera.shake(1.0 + t * 2.0)
	_hub.portal.opening = 0.1 if randf() < t * 0.4 else 0.0
	if randf() < 0.2 + t * 0.5:
		var angle := randf() * TAU
		_hub.particles.burst(_hub.portal.eye() + Vector2.from_angle(angle) * 29.0, 3,
				UiTheme.WATER_LIGHT, 20.0, 70.0, 0.4, 1.0, Vector2.from_angle(angle), 1.6)
	if randf() < 0.3:  # dust shaken off the ring
		_hub.particles.emit(_hub.portal.eye() + Vector2(randf_range(-30, 30), randf_range(-26, 26)),
				Vector2(0, 40), 0.6, DUST, 1.0)


func _open(t: float) -> void:
	_hub.portal.opening = minf(t * t, 0.99)
	_hub.camera.shake(3.0)
	_hub.particles.burst(_hub.portal.eye(), 2, UiTheme.WATER, 40.0, 120.0, 0.5, 2.0)


func _burst() -> void:
	var eye := _hub.portal.eye()
	_hub.portal.opening = 1.0
	_hub.camera.shake(9.0)
	_hub.hud.flash()
	_hub.rings.ring(eye, 20.0, 190.0, 0.9, UiTheme.WATER_LIGHT, 3.0)
	_hub.rings.ring(eye, 10.0, 120.0, 0.7, UiTheme.WATER, 2.0)
	_hub.particles.burst(eye, 90, UiTheme.WATER, 60.0, 300.0, 1.0, 2.0)
	AudioManager.play(&"evolution")
	AudioManager.play_music(Town.data.music)


func _throw_out() -> void:
	_hub.hero.visible = true
	_hub.hud.flash(0.4)
	_hub.camera.shake(5.0)
	AudioManager.play(&"hose_spray")
	_fly(0.0)


func _fly(t: float) -> void:
	# On the ground he slides from the steps to the plaza; the rest is height.
	var start := _hub.portal.position + Vector2(0, 2)
	_hub.hero.position = start.lerp(_landing, t)
	var lift := 26.0 * (1.0 - t) + ARC * 4.0 * t * (1.0 - t)
	_hub.hero.tumble(lift, floori(t * 5.0), minf(1.0, 0.35 + t * 2.0))
	if randf() < 0.6:
		_hub.particles.burst(_hub.hero.position - Vector2(0, lift + 18.0), 2, UiTheme.WATER, 10.0, 50.0, 0.5, 2.0)


func _land() -> void:
	_hub.hero.lie_down()
	_hub.camera.shake(6.0)
	_hub.rings.ring(_landing, 4.0, 40.0, 0.4, DUST.lightened(0.3), 2.0)
	_hub.rings.puddle(_landing, 22.0, 3.0, Color(UiTheme.WATER, 0.6))
	_hub.particles.burst(_landing, 24, DUST, 30.0, 120.0, 0.6, 2.0)
	AudioManager.play(&"boss_attack")


func _get_up() -> void:
	_hub.hero.stand_up()
	_hub.particles.burst(_landing, 8, DUST, 10.0, 40.0, 0.5, 1.0)
	AudioManager.play(&"ui_move")
