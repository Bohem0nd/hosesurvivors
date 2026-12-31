class_name TestBot
## Simple autopilots shared by the headless simulation and the screenshot tool.
##   kite    collects XP and dodges precisely - better than most humans
##   wander  collects XP but never dodges - a rough "inattentive player" proxy
##   idle    stands still
##   quest   follows the tracks to the truck, digs it out and fights what comes of it;
##           kites once that is done


static func input(mode: String, ctx: GameContext, t: float) -> Vector2:
	if mode == "idle":
		return Vector2.ZERO
	var me := ctx.player.position
	if mode == "quest" and ctx.trail != null and ctx.pickups.quest_texture != null:
		var goal := _quest_goal(ctx)
		if goal != Vector2.INF:
			var way := (goal - me).limit_length(20.0) / 20.0
			var close: Array[Enemy] = []
			ctx.enemies.grid.query_circle(me, 34.0, close)
			for enemy in close:
				way += (me - enemy.position).normalized() * 1.2
			# Out of danger circles, and aside when the guardian winds up to ram.
			for hazard in ctx.hazards.get_children():
				var zone := hazard as TelegraphZone
				if zone != null and me.distance_to(zone.position) < zone.radius + 12.0:
					way += (me - zone.position + Vector2(0.1, 0.0)).normalized() * 3.0
			for enemy in ctx.enemies.active:
				if enemy.data.id == &"scrapheap" and (enemy.state[&"windup"] > 0.0 or enemy.state[&"ram"] > 0.0):
					way = way * 0.3 + (me - enemy.position).normalized().orthogonal() * 2.0
			return way.limit_length(1.0)
	var dir := Vector2(cos(t * 0.35), sin(t * 0.35)) * 0.5
	var best_d2 := 150.0 * 150.0
	var best := Vector2.INF
	for pickup in ctx.pickups.active:
		var d2 := pickup.position.distance_squared_to(me)
		if d2 < best_d2:
			best_d2 = d2
			best = pickup.position
	if best != Vector2.INF:
		dir += (best - me).normalized()
	if mode == "wander":
		return dir.normalized()
	var near: Array[Enemy] = []
	ctx.enemies.grid.query_circle(me, 46.0, near)
	for enemy in near:
		dir += (me - enemy.position).normalized() * 1.2
	return dir.normalized()


## Where the quest bot wants to stand. Knows the way, but walks all of it.
static func _quest_goal(ctx: GameContext) -> Vector2:
	var me := ctx.player.position
	for pickup in ctx.pickups.active:
		if pickup.kind == Pickup.Kind.QUEST:
			return pickup.position
	if me.distance_to(ctx.wreck.position) < TruckWreck.FOUND_RANGE * 1.5:
		var pile := ctx.wreck.nearest_pile(me, INF)
		if pile != null:
			return pile.global_position + Vector2(0, 34)
		for enemy in ctx.enemies.active:
			if enemy.data.id == &"scrapheap":
				return enemy.position + (me - enemy.position).normalized().rotated(0.5) * 80.0
		return Vector2.INF
	var leg := ctx.trail.found
	var from := ctx.trail.point_on(leg, 0.0)
	var to := ctx.trail.point_on(leg, 1.0)
	var t := clampf((me - from).dot(to - from) / from.distance_squared_to(to), 0.0, 1.0)
	return ctx.trail.point_on(leg, minf(t + 0.05, 1.0))


## Picks like a sensible player: evolution > weapon > damage passive > first card.
static func choose_card(offers: Array[UpgradeOffer]) -> int:
	var best := 0
	var best_score := -1
	for i in offers.size():
		var score := 0
		match offers[i].kind:
			UpgradeOffer.Kind.EVOLUTION:
				score = 4
			UpgradeOffer.Kind.WEAPON_LEVEL, UpgradeOffer.Kind.NEW_WEAPON:
				score = 3
			UpgradeOffer.Kind.PASSIVE:
				score = 2 if offers[i].upgrade.id == &"industrial_pressure" else 1
		if score > best_score:
			best_score = score
			best = i
	return best
