class_name QuestRun
extends Node
## Plays an active quest on its map: follow the tyre tracks, clear the debris off the
## truck through a few ambushes, beat what the debris turns into, pick up the item.

enum Step { SEARCH, DIG, RISING, GUARDIAN, ITEM, DONE }

## Further than this from any tracks counts as lost: they are well off screen by then.
const LOST_RANGE := 520.0
const BACK_RANGE := 110.0
const LOST_CHECK := 0.25
## Between the last heap going and the guardian standing there.
const RISE_TIME := 1.8
const RISE_DISTANCE := 70.0
## Where the healing can rolls out of the truck.
const STOCK_LANDS := Vector2(2, 26)

var step := Step.SEARCH
var lost: bool = false
var guardian: Enemy

var _ctx: GameContext
var _quest: QuestData
var _hud: Hud
var _director: SpawnDirector
var _next_ambush: int = 0
var _timer: float = 0.0
var _rise_at: Vector2


func setup(ctx: GameContext, quest: QuestData, hud: Hud, director: SpawnDirector) -> void:
	_ctx = ctx
	_quest = quest
	_hud = hud
	_director = director
	ctx.pickups.quest_texture = quest.item_texture
	# Pack the art now, not in the middle of the fight.
	var sheets: Array[Texture2D] = [quest.guardian.texture]
	for ambush in quest.ambushes:
		sheets.append(ambush.enemy.texture)
	Enemy.atlas().add(sheets)
	ctx.trail.clue_found.connect(_on_clue_found)
	ctx.wreck.found.connect(_on_wreck_found)
	ctx.wreck.pile_cleared.connect(_on_pile_cleared)
	# Deferred: it fires from inside the projectile loop.
	Events.enemy_killed.connect(_on_enemy_killed, CONNECT_DEFERRED)
	Events.quest_item_collected.connect(_on_item_collected)
	_show_search()


func _process(delta: float) -> void:
	if not _ctx.player.alive:
		return
	match step:
		Step.SEARCH:
			_timer -= delta
			if _timer <= 0.0:
				_timer = LOST_CHECK
				_check_lost()
		Step.RISING:
			_timer -= delta
			_ctx.particles.burst(_rise_at + Vector2(randf_range(-26.0, 26.0), randf_range(-6.0, 6.0)), 2,
					DebrisPile.DUST, 20.0, 90.0, 0.5, 3.0)
			if _timer <= 0.0:
				_raise_guardian()
		Step.GUARDIAN:
			if guardian.alive:
				_hud.point_at(guardian.position - Vector2(0, 34))


# --- Following the tracks -------------------------------------------------------

func _show_search() -> void:
	var way := "" if _ctx.trail.found == 0 else " " + _ctx.trail.heading()
	_hud.set_objective("Follow the tyre tracks" + way)


## The arrow never leads ahead, only back to tracks he could already have seen.
func _check_lost() -> void:
	var tracks := _ctx.trail.nearest_tracks(_ctx.player.position)
	var distance := _ctx.player.position.distance_to(tracks)
	if lost and distance < BACK_RANGE:
		lost = false
		_show_search()
	elif lost or distance > LOST_RANGE:
		lost = true
		_hud.set_objective("Get back to the tyre tracks", tracks)


func _on_clue_found(index: int) -> void:
	if step != Step.SEARCH:
		return
	lost = false
	_show_search()
	AudioManager.play(&"crate_open", -4.0)
	Events.announcement.emit(_ctx.trail.clues[index].title.to_upper(),
			"It fell off the truck. The trail goes on %s." % _ctx.trail.heading(), false)


# --- The truck --------------------------------------------------------------------

func _on_wreck_found() -> void:
	step = Step.DIG
	_ctx.trail.set_process(false)
	_show_debris_left()
	Events.announcement.emit("THE RED TRUCK", "Something is buried here. Hose the debris away.", false)


func _on_pile_cleared(left: int) -> void:
	if left == 0:
		step = Step.RISING
		_timer = RISE_TIME
		var away := _ctx.wreck.position - _ctx.player.position
		_rise_at = _ctx.wreck.position + (away.normalized() if away != Vector2.ZERO else Vector2.UP) * RISE_DISTANCE
		_hud.set_objective("Something is moving", _rise_at)
		# Something from the shop's stock, to get ready with.
		_ctx.pickups.spawn(Pickup.Kind.HEAL, _ctx.wreck.position + STOCK_LANDS, PickupManager.HEAL_AMOUNT)
		_ctx.camera.shake(7.0)
		AudioManager.play(&"telegraph")
		return
	_show_debris_left()
	var total := TruckWreck.PILES.size()
	if _next_ambush < _quest.ambushes.size() \
			and (total - left) * (_quest.ambushes.size() + 1) >= total * (_next_ambush + 1):
		_next_ambush += 1
		_ambush.call_deferred(_quest.ambushes[_next_ambush - 1])


## Deferred by the caller: heaps are cleared from inside the projectile loop.
func _ambush(event: StageEvent) -> void:
	_director.run_event(event)


func _show_debris_left() -> void:
	var total := TruckWreck.PILES.size()
	_hud.set_objective("Clear the debris  %d/%d" % [total - _ctx.wreck.piles_left(), total], _ctx.wreck.marker_position())


# --- The guardian -----------------------------------------------------------------

func _raise_guardian() -> void:
	step = Step.GUARDIAN
	guardian = _ctx.enemies.spawn(_quest.guardian, _rise_at)
	_hud.set_objective("Defeat %s" % _quest.guardian.display_name, _rise_at)
	_ctx.particles.burst(_rise_at, 50, DebrisPile.DUST, 40.0, 200.0, 0.8, 3.0)
	_ctx.rings.ring(_rise_at, 12.0, 110.0, 0.5, DebrisPile.DUST, 3.0)
	_ctx.camera.shake(8.0)
	AudioManager.play(&"elite_intro")
	Events.announcement.emit(_quest.guardian.display_name.to_upper(), _quest.guardian_subtitle, false)


func _on_enemy_killed(data: EnemyData, pos: Vector2) -> void:
	if step != Step.GUARDIAN or data != _quest.guardian:
		return
	step = Step.ITEM
	_ctx.pickups.spawn(Pickup.Kind.QUEST, pos, 1.0)
	_ctx.particles.burst(pos, 50, DebrisPile.DUST, 40.0, 220.0, 0.9, 3.0)
	_hud.set_objective("Pick up %s" % _quest.item_name, pos + Vector2(0, -12))
	Events.announcement.emit("SCRAPPED", "%s fell out of the wreckage." % _quest.item_name, false)


func _on_item_collected() -> void:
	step = Step.DONE
	Quests.complete(_quest)
	_hud.set_objective("")
	Events.announcement.emit(_quest.item_name.to_upper(), "Recovered from the sands. Quest complete.", false)
