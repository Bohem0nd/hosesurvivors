class_name TruckWreck
extends Node2D
## Beggo's red truck and the sign beside it. While its quest is on, debris covers the
## truck and has to be hosed away to get at his tools (see QuestRun). `position` is the
## middle of the truck's front edge on the ground.

## The hero has come close enough to see it. Only while it is buried.
signal found
signal pile_cleared(left: int)

const TRUCK := preload("res://assets/sprites/environment/red_truck.png")
const SIGN := preload("res://assets/sprites/environment/wreck_sign.png")
## Heaps at both ends, in two rows along the front, and on the bed, cab and hood. x and y
## are the spot on the ground (y > 0 is in front of the truck), z is how high up it lies.
const PILES: Array[Vector3] = [
	Vector3(-48, -3, 0), Vector3(-26, 7, 0), Vector3(2, 9, 0), Vector3(29, 7, 0), Vector3(50, -2, 0),
	Vector3(-28, 1, 22), Vector3(-4, 1, 34), Vector3(33, 1, 18),
	Vector3(-66, 10, 0), Vector3(-38, 20, 0), Vector3(-8, 23, 0), Vector3(22, 22, 0), Vector3(48, 17, 0), Vector3(70, 7, 0),
]
const SIGN_AT := Vector2(-104, 14)
## Radius kept free of stage props.
const CLEARING := 120.0
const FOUND_RANGE := 170.0
const SIGN_REACH := 28.0
## Weapons only bother with debris this close to the hero.
const AIM_RANGE := 70.0
## Projectiles further away than this cannot touch any pile.
const HIT_RANGE := 130.0

var sign_text: String
var piles: Array[DebrisPile] = []

var _ctx: GameContext
var _found: bool = false


func setup(ctx: GameContext, quest: QuestData, buried: bool) -> void:
	_ctx = ctx
	position = quest.site
	sign_text = quest.sign_text
	y_sort_enabled = true
	_prop(TRUCK, Vector2.ZERO)
	_prop(SIGN, SIGN_AT)
	set_process(buried)
	if not buried:
		return
	for i in PILES.size():
		var pile := DebrisPile.new(i, PILES[i].z)
		pile.position = Vector2(PILES[i].x, PILES[i].y)
		add_child(pile)
		piles.append(pile)


func _process(_delta: float) -> void:
	if not _found and _ctx.player.position.distance_to(position) < FOUND_RANGE:
		_found = true
		# As tough as the enemies are by now, or a late build would blow it all away.
		for pile in piles:
			pile.harden(_ctx.enemies.health_scale)
		set_process(false)
		found.emit()


func piles_left() -> int:
	return piles.size()


## Just above the cab, for the arrow.
func marker_position() -> Vector2:
	return position - Vector2(0, TRUCK.get_height() + 2.0)


func sign_in_reach(point: Vector2) -> bool:
	return point.distance_to(position + SIGN_AT) < SIGN_REACH


## Nearest pile still standing within max_distance, or null.
func nearest_pile(point: Vector2, max_distance: float) -> DebrisPile:
	var best: DebrisPile = null
	for pile in piles:
		var distance := point.distance_to(pile.global_position)
		if distance < max_distance:
			max_distance = distance
			best = pile
	return best


## Lets a player projectile hit the debris. Returns true if that used it up.
func take_hit(p: Projectile) -> bool:
	if piles.is_empty() or p.position.distance_squared_to(position) > HIT_RANGE * HIT_RANGE:
		return false
	for pile: DebrisPile in piles.duplicate():
		var reach := p.radius + DebrisPile.RADIUS
		if p.position.distance_squared_to(pile.middle()) > reach * reach or p.hit_uids.has(pile.uid):
			continue
		p.hit_uids.append(pile.uid)
		_ctx.particles.burst(p.position, 2, DebrisPile.DUST, 25.0, 80.0, 0.35, 2.0, -p.velocity, PI)
		AudioManager.play(p.config.hit_sfx, -10.0, 0.12)
		if pile.damage(p.damage):
			_clear(pile)
		p.pierce_left -= 1
		if p.pierce_left < 0:
			return true
	return false


func _clear(pile: DebrisPile) -> void:
	piles.erase(pile)
	_ctx.particles.burst(pile.middle(), 26, DebrisPile.DUST, 30.0, 130.0, 0.6, 3.0)
	_ctx.camera.shake(3.0 if not piles.is_empty() else 6.0)
	AudioManager.play(&"crate_open", -4.0)
	pile_cleared.emit(piles.size())


func _prop(texture: Texture2D, at: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.offset.y = -texture.get_height() * 0.5
	sprite.position = at
	add_child(sprite)
