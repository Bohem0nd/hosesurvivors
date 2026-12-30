class_name HosiEncounter
extends Node
## The first talk with Hósi: acts out the cues in the dialogue, then leaves Jon with a
## name, the hose and his first quest. Saved only at the end, so leaving halfway means
## starting the conversation again.

const DIALOGUE := preload("res://resources/dialogue/hosi_first_encounter.tres")
const QUEST := preload("res://resources/quests/the_last_shopkeeper.tres")
## Where Jon stands, relative to Hósi (the quest book is on the other side).
const AT_FIRST := Vector2(-46, 3)
const CLOSER := Vector2(-27, 3)
const AWAY := Vector2(-20, 84)
## Keeps both of them above the text box.
const VIEW := Vector2(-14, 32)

var _hub: TownHub


func play(hub: TownHub) -> void:
	_hub = hub
	hub.hero.can_move = false
	hub.hosi.set_marked(false)
	hub.camera.target = null
	hub.process_mode = Node.PROCESS_MODE_ALWAYS  # the town keeps moving behind the text
	hub.open_panel(DialoguePanel.new(DIALOGUE, _act))
	hub.panel.closed.connect(_finish)


func _act(cue: StringName) -> void:
	var hero := _hub.hero
	match cue:
		&"approach":
			var pan := create_tween()
			pan.tween_property(_hub.camera, "position", _hub.hosi.position + VIEW, 0.6) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			await _walk(AT_FIRST)
			if pan.is_running():
				await pan.finished
		&"closer":
			await _walk(CLOSER)
		&"weapon":
			hero.set_armed(true)
			_hub.rings.ring(hero.position, 6.0, 60.0, 0.6, UiTheme.WATER_LIGHT, 2.0)
			_hub.particles.burst(hero.position - Vector2(0, 16), 40, UiTheme.BRASS, 30.0, 130.0, 0.8, 2.0)
			_hub.particles.burst(hero.position - Vector2(0, 16), 30, UiTheme.WATER, 30.0, 150.0, 0.8, 2.0)
			AudioManager.play(&"evolution")
			await _wait(0.8)
		&"spray":
			AudioManager.play(&"hose_spray")
			var jet := create_tween()
			jet.tween_method(_spray, 0.0, 1.0, 1.5)
			await jet.finished
			hero.aim(0.0)
			await _wait(0.4)
		&"leave":
			await _walk(AWAY)
			await _wait(0.4)
		_:
			push_warning("Unknown cue: %s" % cue)


func _walk(to: Vector2) -> void:
	_hub.hero.walk_to(_hub.hosi.position + to)
	await _hub.hero.arrived
	_hub.hero.face(false)


func _wait(seconds: float) -> void:
	await create_tween().tween_interval(seconds).finished


## Swings the jet up over Hósi's hat and back.
func _spray(t: float) -> void:
	var angle := -sin(t * PI) * 1.25 - 0.15
	_hub.hero.aim(angle)
	var tip := _hub.hero.nozzle(angle)
	for i in 5:
		var way := Vector2.from_angle(angle + randf_range(-0.08, 0.08))
		_hub.particles.emit(tip, way * randf_range(260.0, 420.0), randf_range(0.35, 0.7),
				UiTheme.WATER.lightened(randf() * 0.5), 2.0)
	if fmod(t, 0.34) < 0.03:
		AudioManager.play(&"hose_spray")


func _finish() -> void:
	SaveManager.data["met_hosi"] = true
	Quests.start(QUEST)
	SaveManager.save_game()
	_hub.process_mode = Node.PROCESS_MODE_INHERIT
	_hub.hero.set_armed(true)
	_hub.hero.can_move = true
	_hub.follow_hero()
	_hub.hud.refresh()
	queue_free()
