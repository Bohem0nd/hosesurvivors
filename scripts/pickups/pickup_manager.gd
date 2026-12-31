class_name PickupManager
extends Node2D
## XP droplets, coins, healing cans, magnets, supply crates and quest items.
## Pickups idle until the player's pickup radius touches them, then home in.
## Only the ones in motion are updated every frame; the hundreds lying around are
## checked against the player in rotation.

const TEX_XP_SMALL := preload("res://assets/sprites/pickups/xp_small.png")
const TEX_XP_MEDIUM := preload("res://assets/sprites/pickups/xp_medium.png")
const TEX_XP_LARGE := preload("res://assets/sprites/pickups/xp_large.png")
const TEX_COIN := preload("res://assets/sprites/pickups/coin.png")
const TEX_HEAL := preload("res://assets/sprites/pickups/kristall.png")
const TEX_CRATE := preload("res://assets/sprites/pickups/supply_crate.png")
const TEX_MAGNET := preload("res://assets/sprites/pickups/magnet.png")

const MAX_XP_PICKUPS := 350
const COLLECT_DISTANCE := 7.0
const HEAL_DROP_CHANCE := 0.005
const MAGNET_DROP_CHANCE := 0.0015
const HEAL_AMOUNT := 25.0
const PICKUP_DELAY := 0.15
## Each idle pickup is checked once in this many frames (Jon walks ~1.5 px per frame).
const IDLE_STAGGER := 4

var ctx: GameContext
## What a QUEST pickup looks like in this run.
var quest_texture: Texture2D
var active: Array[Pickup] = []
var _moving: Array[Pickup] = []
var _clock: float = 0.0
var _frame: int = 0
var _pool: ObjectPool
var _xp_count: int = 0
## XP that could not get its own pickup (cap reached); folded into the next drop.
var _overflow_xp: float = 0.0


func setup(p_ctx: GameContext, prewarm: int = MAX_XP_PICKUPS) -> void:
	ctx = p_ctx
	_pool = ObjectPool.new(self, func() -> Node: return Pickup.new(), prewarm)


func drop_rewards(data: EnemyData, pos: Vector2) -> void:
	if data.xp_value > 0:
		if data.tier == EnemyData.Tier.NORMAL:
			spawn(Pickup.Kind.XP, pos, data.xp_value)
		else:
			# Elites and bosses burst into a shower of droplets.
			var pieces := 6 if data.tier == EnemyData.Tier.ELITE else 16
			for i in pieces:
				spawn(Pickup.Kind.XP, pos, float(data.xp_value) / pieces, 30.0)
	if randf() < data.coin_chance:
		spawn(Pickup.Kind.COIN, pos, 1.0 if data.tier == EnemyData.Tier.NORMAL else 10.0, 12.0)
	if data.drops_crate:
		spawn(Pickup.Kind.CRATE, pos, 1.0)
	elif randf() < HEAL_DROP_CHANCE:
		spawn(Pickup.Kind.HEAL, pos, HEAL_AMOUNT, 10.0)
	elif randf() < MAGNET_DROP_CHANCE:
		spawn(Pickup.Kind.MAGNET, pos, 1.0, 10.0)


func spawn(kind: Pickup.Kind, pos: Vector2, value: float, scatter: float = 0.0) -> void:
	if kind == Pickup.Kind.XP:
		if _xp_count >= MAX_XP_PICKUPS:
			_overflow_xp += value
			return
		value += _overflow_xp
		_overflow_xp = 0.0
		_xp_count += 1
	var p: Pickup = _pool.acquire()
	p.kind = kind
	p.value = value
	p.attracted = false
	p.speed = 0.0
	p.ready_at = _clock + PICKUP_DELAY
	p.position = pos
	p.scatter = Vector2.from_angle(randf() * TAU) * randf_range(scatter * 0.5, scatter) * 4.0
	p.texture = _texture_for(kind, value)
	p.index = active.size()
	active.append(p)
	p.moving = false
	if p.scatter != Vector2.ZERO:
		_set_moving(p)


func _texture_for(kind: Pickup.Kind, value: float) -> Texture2D:
	match kind:
		Pickup.Kind.COIN:
			return TEX_COIN
		Pickup.Kind.HEAL:
			return TEX_HEAL
		Pickup.Kind.CRATE:
			return TEX_CRATE
		Pickup.Kind.MAGNET:
			return TEX_MAGNET
		Pickup.Kind.QUEST:
			return quest_texture
	if value >= 20.0:
		return TEX_XP_LARGE
	return TEX_XP_MEDIUM if value >= 4.0 else TEX_XP_SMALL


## Pulls every XP droplet, coin and quest item on the map to the player.
func attract_all() -> void:
	for p in active:
		if p.kind in [Pickup.Kind.XP, Pickup.Kind.COIN, Pickup.Kind.QUEST]:
			p.attracted = true
			_set_moving(p)


func _set_moving(p: Pickup) -> void:
	if not p.moving:
		p.moving = true
		_moving.append(p)


func _process(delta: float) -> void:
	if ctx == null or not ctx.player.alive:
		return
	var player := ctx.player
	var target := player.position
	var radius := player.stats.get_stat(Stats.PICKUP_RADIUS)
	var radius2 := radius * radius
	_clock += delta
	_frame += 1
	for i in range(_frame % IDLE_STAGGER, active.size(), IDLE_STAGGER):
		var p := active[i]
		if not p.attracted and p.position.distance_squared_to(target) < radius2 and _clock > p.ready_at:
			p.attracted = true
			p.speed = -60.0  # brief recoil before it rushes in
			_set_moving(p)

	# Backwards, because a finished pickup is replaced by the last one. Collecting a
	# magnet appends to the list meanwhile, which is fine: those join in next frame.
	for i in range(_moving.size() - 1, -1, -1):
		var p := _moving[i]
		if p.scatter != Vector2.ZERO:
			p.position += p.scatter * delta
			p.scatter *= maxf(0.0, 1.0 - 8.0 * delta)
			if p.scatter.length_squared() < 4.0:
				p.scatter = Vector2.ZERO
		if p.attracted:
			var d2 := p.position.distance_squared_to(target)
			p.speed = minf(p.speed + 700.0 * delta, 420.0)
			p.position = p.position.move_toward(target, p.speed * delta) if p.speed > 0.0 \
					else p.position - (target - p.position).normalized() * -p.speed * delta
			if d2 >= COLLECT_DISTANCE * COLLECT_DISTANCE:
				continue
			_collect(p)
		elif p.scatter != Vector2.ZERO:
			continue
		p.moving = false
		_moving[i] = _moving[_moving.size() - 1]
		_moving.pop_back()


func _collect(p: Pickup) -> void:
	var player := ctx.player
	match p.kind:
		Pickup.Kind.XP:
			_xp_count -= 1
			RunState.add_xp(maxi(1, roundi(p.value * player.stats.get_stat(Stats.XP_GAIN))))
			AudioManager.play(&"xp_pickup", -8.0, 0.06)
		Pickup.Kind.COIN:
			RunState.add_coins(maxi(1, roundi(p.value * player.stats.get_stat(Stats.COIN_GAIN))))
			AudioManager.play(&"coin_pickup", -6.0)
		Pickup.Kind.HEAL:
			player.heal(p.value)
			AudioManager.play(&"heal")
		Pickup.Kind.MAGNET:
			attract_all()
			AudioManager.play(&"crate_open", -4.0)
		Pickup.Kind.CRATE:
			AudioManager.play(&"crate_open")
			Events.crate_collected.emit()
		Pickup.Kind.QUEST:
			AudioManager.play(&"crate_open")
			Events.quest_item_collected.emit()
	var last: Pickup = active[active.size() - 1]
	active[p.index] = last
	last.index = p.index
	active.pop_back()
	p.index = -1
	_pool.release(p)
