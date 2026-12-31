extends TestSuite
## Hosetown: restoration rules, the Council, the hub scene and its panels.


## A heap with none in front of it.
const FRONT_PILE := 10


func _fresh(coins: int = 0) -> void:
	SaveManager.data = SaveManager._defaults()
	SaveManager.data["coins"] = coins
	SaveManager.data["town_visited"] = true
	SaveManager.data["met_hosi"] = true


func _make_hub() -> TownHub:
	var hub: TownHub = (load("res://scenes/town.tscn") as PackedScene).instantiate()
	host.add_child(hub)
	hub.hero.input_override = func() -> Vector2: return Vector2.ZERO
	return hub


func _free_hub(hub: TownHub) -> void:
	tree.paused = false
	hub.queue_free()
	await tree.process_frame
	_fresh()


func _press(action: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	return ev


func test_town_data_is_complete() -> void:
	var ids := {}
	var homes := 0
	for b in Town.data.buildings:
		check(not ids.has(b.id), "duplicate building id %s" % b.id)
		ids[b.id] = true
		check(b.ruin_texture != null and b.ruin_description != "", "%s has a ruin" % b.id)
		check(not b.tiers.is_empty(), "%s can be restored" % b.id)
		for tier in b.tiers:
			check(tier.texture != null and tier.cost > 0 and tier.description != "", "%s tier is filled in" % b.id)
		for id in b.requires:
			check(Town.find(id) != null, "%s requires unknown building %s" % [b.id, id])
		homes += int(b.kind == BuildingData.Kind.HOME)
	check_eq(homes, 7, "houses")
	check_eq(Town.data.buildings.size() - homes, 8, "workplaces")
	check_eq(Town.data.roster.size(), 7, "heroes")
	for c in Town.data.roster:
		check(Town.home_of(c) != null, "%s has a house" % c.id)
		check(c.town_role != "" and not c.town_lines.is_empty(), "%s has a role in town" % c.id)
		check(Town.data.buildings.any(func(b: BuildingData) -> bool:
			return b.kind == BuildingData.Kind.WORKPLACE and b.keeper == c), "%s has a workplace" % c.id)


func test_town_scenery_leaves_landmarks_clear() -> void:
	_fresh()
	var hub := _make_hub()
	var desert := load("res://resources/stages/dry_wastelands.tres") as StageData
	check(Town.data.ground_texture != desert.ground_texture, "Hosetown has its own paving")
	check(not Town.data.decor.is_empty(), "street furniture is configured")
	for texture in Town.data.decor:
		check(not desert.decor.has(texture), "town props are distinct from wasteland props")
		var size := texture.get_size()
		for at in Town.data.decor[texture]:
			var rect := Rect2(at - Vector2(size.x * 0.5, size.y), size)
			for object in [hub.hero, hub.portal, hub.hosi, hub.quest_book]:
				check(not rect.has_point(object.position), "scenery at %s covers a landmark" % at)
			for building in hub.buildings:
				check(not rect.has_point(building.position), "scenery at %s covers %s" % [at, building.data.id])
	check_eq(hub.hero.solids.size(), hub.buildings.size() + 1, "only buildings and the portal block movement")
	await _free_hub(hub)


func test_layout_is_walkable() -> void:
	_fresh()
	var hub := _make_hub()
	var solids := hub.hero.solids
	for i in solids.size():
		check(Town.data.bounds.encloses(solids[i]), "solid %d inside the town" % i)
		for j in i:
			check(not solids[i].grow(TownHero.RADIUS * 2.0).intersects(solids[j]), "solids %d and %d leave room to pass" % [i, j])
	check(not hub.hero._blocked(hub.hero.position), "hero does not spawn inside something")
	await tree.process_frame
	check(hub.focus == null, "nothing is in reach on arrival, so mashing a button cannot start a run")
	hub.use_focus()
	check(hub.panel == null, "interacting on arrival does nothing")
	hub.hero.position = hub.portal.position + Vector2(0, 20)
	await tree.process_frame
	check_eq(hub.focus, hub.portal, "a few steps up reaches the portal")
	await _free_hub(hub)


func test_restoring_costs_coins_and_needs_requirements() -> void:
	_fresh(60)
	var home := Town.find(&"house_jon_hose")
	var church := Town.find(&"church")
	check_eq(Town.next_goal(), home, "first goal")
	check(not Town.restore(church), "church needs Jon's house first")
	check_eq(SaveManager.get_coins(), 60, "a refused restoration is free")
	check(Town.restore(home), "Jon's house can be restored")
	check_eq(SaveManager.get_coins(), 60 - home.tiers[0].cost, "cost is paid")
	check(not Town.restore(home), "nothing left to build")
	check_eq(Town.next_goal(), church, "church comes next")
	check(not Town.restore(church), "church is too expensive")
	check_eq(Town.level(church), 0, "church still a ruin")
	_fresh()


func test_whole_town_can_be_restored() -> void:
	_fresh(100000)
	var guard := 0
	while Town.next_goal() != null and guard < 100:
		guard += 1
		check(Town.restore(Town.next_goal()), "goal is restorable")
	check_eq(Town.restored_count(), Town.data.buildings.size(), "every building")
	check(Town.council_restored(), "council is whole")
	for c in Town.data.roster:
		check(SaveManager.is_unlocked(c), "%s unlocked by their house" % c.id)
		check_eq(PortalPanel.is_playable(c), c.implemented, "%s playable only if built" % c.id)
	check(Town.perks().is_empty(), "the town does not change combat yet")
	# Survives a trip through the JSON save, where numbers come back as floats.
	SaveManager.data = JSON.parse_string(JSON.stringify(SaveManager.data))
	check_eq(Town.restored_count(), Town.data.buildings.size(), "restored after reload")
	_fresh()


func test_perks_reach_the_hero() -> void:
	_fresh(1000)
	var home := Town.find(&"house_jon_hose")
	var perk := StatModifier.new()
	perk.stat = Stats.MAX_HEALTH
	perk.mode = StatModifier.Mode.FLAT
	perk.amount = 10.0
	home.tiers[0].perks = [perk] as Array[StatModifier]
	var game := make_game()
	check_near(game.ctx.player.health.max_health, 100.0, "ruins give nothing")
	await free_game(game)
	Town.restore(home)
	game = make_game()
	check_near(game.ctx.player.health.health, 110.0, "perk applied")
	await free_game(game)
	home.tiers[0].perks = [] as Array[StatModifier]
	_fresh()


func test_restore_through_the_hub() -> void:
	_fresh(5000)
	for id: StringName in [&"house_jon_hose", &"church"]:
		Town.restore(Town.find(id))
	var hub := _make_hub()
	var home := Town.find(&"house_ass_man")
	hub.hero.position = home.position + Vector2(0, 12)
	await tree.process_frame
	check(hub.focus is TownBuilding and (hub.focus as TownBuilding).data == home, "standing at the house")
	hub._unhandled_input(_press(&"interact"))
	check(hub.panel is BuildingPanel and tree.paused, "panel opens and pauses the town")
	check(hub.npcs.is_empty(), "nobody else is home yet")
	Town.restore(home)
	check(hub.panel == null and not tree.paused, "panel closes after restoring")
	check_eq(hub.npcs.size(), 1, "the resident is back")
	var by_house := hub.npcs[0].position
	Town.restore(Town.find(&"glute_force"))
	check(hub.npcs[0].position != by_house, "moves to work once the gym stands")
	hub.hero.position = hub.npcs[0].position + Vector2(0, 8)
	await tree.process_frame
	check_eq(hub.focus, hub.npcs[0], "people win over buildings")
	hub.use_focus()
	check(hub.hud._speech.visible, "they talk")
	await _free_hub(hub)


func test_hero_is_stopped_by_walls() -> void:
	_fresh()
	var hub := _make_hub()
	var church := Town.find(&"church")
	hub.hero.position = church.position + Vector2(0, 20)
	hub.hero.input_override = func() -> Vector2: return Vector2(0.3, -1)
	for i in 30:
		await tree.process_frame
	check(hub.hero.position.y > church.position.y, "church is solid")
	check(hub.hero.position.x > 2.0, "slides along the wall")
	await _free_hub(hub)


func test_portal_selection() -> void:
	_fresh()
	var hub := _make_hub()
	hub.portal.interact(hub)
	var panel := hub.panel as PortalPanel
	var jon := panel.character
	check_eq(jon.id, &"jon_hose", "Jon is preselected")
	check(panel.stage.implemented, "an open map is preselected")
	for c in Town.data.roster:
		panel.select_hero(c)
		check_eq(panel.character == c, PortalPanel.is_playable(c), "%s can be chosen only if playable" % c.id)
	panel.select_hero(jon)
	var open := panel.stage
	for s in Town.data.stages:
		if not s.implemented:
			panel.select_stage(s)
	check_eq(panel.stage, open, "sealed maps cannot be chosen")
	check_eq(panel._hero_cards.size(), 7, "all seven heroes shown")
	panel._unhandled_input(_press(&"ui_cancel"))
	check(hub.panel == null and not tree.paused, "cancel returns to town")
	await _free_hub(hub)


func test_arrival_plays_once_and_can_be_skipped() -> void:
	SaveManager.data = SaveManager._defaults()
	var hub := _make_hub()
	check(not hub.hero.can_move and not hub.hero.visible, "Jon has not arrived yet")
	check_eq(hub.portal.opening, 0.0, "the portal is dormant")
	hub._unhandled_input(_press(&"interact"))
	check(hub.hero.can_move and hub.hero.visible and hub.panel == null, "interact skips it")
	check_eq(hub.portal.opening, 1.0, "the portal works now")
	check_eq(hub.hero.position, Town.data.spawn_point, "he lies where he was thrown")
	check(SaveManager.data["town_visited"], "remembered")
	hub.queue_free()
	await tree.process_frame
	hub = _make_hub()
	check(hub.hero.can_move, "no cutscene the second time")
	check(hub.hosi._arrow.visible, "the arrow still points at Hósi")
	await _free_hub(hub)


func test_arrival_plays_through() -> void:
	SaveManager.data = SaveManager._defaults()
	var hub := _make_hub()
	for i in 60 * 20:
		await tree.process_frame
		if hub.hero.can_move:
			break
	check(hub.hero.can_move, "the cutscene ends by itself")
	check_eq(hub.hero.position, Town.data.spawn_point, "thrown clear of the portal")
	check_eq(hub.hero._body.rotation, 0.0, "back on his feet")
	check_eq(hub.hero._body.texture, hub.hero.data.unarmed_sheet, "without a hose")
	check(hub.hud._status.visible, "the HUD is back")
	check(hub.hosi._arrow.visible, "an arrow points at Hósi")
	hub.portal.interact(hub)
	check(hub.panel == null, "no runs before he has a hose")
	hub.hero.position = hub.quest_book.position + Vector2(20, 4)
	await tree.process_frame
	check(hub.focus != hub.quest_book, "the book can wait")
	await _free_hub(hub)


## Talks to Hósi for the first time, returning the open conversation.
func _meet(hub: TownHub) -> DialoguePanel:
	hub.hero.position = hub.hosi.position + Vector2(0, 14)
	await tree.process_frame
	check_eq(hub.focus, hub.hosi, "Hósi is in reach")
	hub.use_focus()
	return hub.panel as DialoguePanel


func _check_after_meeting(hub: TownHub) -> void:
	check(hub.panel == null and not tree.paused and hub.hero.can_move, "back in control")
	check_eq(hub.process_mode, Node.PROCESS_MODE_INHERIT, "the town pauses with its panels again")
	check_eq(hub.hero._body.texture, hub.hero.data.sprite_sheet, "wielding the hose")
	check(SaveManager.data["met_hosi"], "meeting Hósi counts")
	check(Quests.is_active(Quests.find(&"the_last_shopkeeper")), "the first quest is on")
	check(not hub.hosi._arrow.visible, "the arrow is gone")


func test_first_encounter_word_for_word() -> void:
	_fresh()
	SaveManager.data["met_hosi"] = false
	var hub := _make_hub()
	var talk := await _meet(hub)
	check(talk != null and tree.paused, "the conversation opens")
	var lines := 0
	var cards: Array[String] = []
	var seen := -1
	for i in 60 * 60:
		if hub.panel == null:
			break
		await tree.process_frame
		if talk._busy or talk._index == seen:
			talk._age = 1.0
			talk.advance()
			continue
		seen = talk._index
		var step := talk._steps[seen]
		if step.kind == DialogueData.Kind.CARD:
			cards.append(step.fields[1])
			if cards.size() == 1:
				check_eq(hub.hero._body.texture, hub.hero.data.sprite_sheet, "the hose is in his hands by its card")
		elif step.kind == DialogueData.Kind.LINE:
			lines += 1
			check(talk._portrait.texture != null and talk._name.text != "", "portrait and name shown")
			check_eq(talk._text.text, step.text, "the line is shown")
			check(talk._text.get_minimum_size().y <= 76.0, "line fits the box: %s" % step.text)
			if cards.is_empty():
				check(hub.hero._body.texture == hub.hero.data.unarmed_sheet, "unarmed until then")
			check(step.who != &"JON" or cards.has("JON HOSE"), "no name before he is given one")
	check_eq(cards, ["THE HOSE", "JON HOSE", "THE LAST SHOPKEEPER"] as Array[String], "cards in order")
	check_eq(lines, 76, "every line is spoken")
	_check_after_meeting(hub)
	await _free_hub(hub)


func test_first_encounter_can_be_skipped() -> void:
	_fresh()
	SaveManager.data["met_hosi"] = false
	var hub := _make_hub()
	var talk := await _meet(hub)
	talk.skip()
	check_eq(talk._index, 0, "not while someone is walking")
	for i in 240:
		await tree.process_frame
		if not talk._busy:
			break
	talk.skip()
	check_eq(talk._index, 1, "asks first")
	talk.skip()
	check(talk._card.visible and talk._card_labels[1].text == "THE LAST SHOPKEEPER", "straight to the quest")
	talk._age = 1.0
	talk.advance()
	_check_after_meeting(hub)
	await _free_hub(hub)


func _quest_items(game: Game) -> Array[Pickup]:
	return game.ctx.pickups.active.filter(func(p: Pickup) -> bool: return p.kind == Pickup.Kind.QUEST)


func _frames(count: int) -> void:
	for i in count:
		await tree.process_frame


func test_tyre_tracks_lead_to_the_truck() -> void:
	_fresh()
	var quest := Quests.find(&"the_last_shopkeeper")
	Quests.start(quest)
	var game := make_game()
	game.director.set_process(false)
	var trail := game.ctx.trail
	var player := game.ctx.player
	var objective := game.hud._objective
	await _frames(2)
	check(quest.site.length() > 3000.0, "the truck is far from the start")
	check(not game.hud._marker.visible, "nothing points at it")
	check(objective.text.contains("tyre tracks"), "only the tracks to go by")
	check(trail.nearest_tracks(Vector2.ZERO).length() < 100.0, "they start on the first screen")
	check(trail.nearest_tracks(trail.point_on(0, 0.6)).distance_to(trail.point_on(0, 0.6)) > 100.0, "the wind took some of them")

	# Wandering off brings up an arrow, back to the tracks rather than on to the truck.
	player.position = Vector2(1500, 1500)
	await _frames(20)
	check(game.hud._marker.visible, "a lost hero gets an arrow")
	check(game.hud._marker.target.length() < 100.0, "back to where the tracks began")
	player.position = trail.nearest_tracks(player.position)
	await _frames(20)
	check(not game.hud._marker.visible, "which goes once he is back")

	for i in quest.clues.size():
		for t: float in [0.2, 0.5, 0.6, 0.7, 0.9]:
			player.position = trail.point_on(i, t)
			await _frames(16)
			check(not game._quest_run.lost, "following leg %d is not being lost" % i)
		player.position = quest.clues[i].position + Vector2(0, 20)
		await _frames(2)
		check_eq(trail.found, i + 1, "clue %d is found" % i)
		check(game.hud._prompt.visible, "and has a note")
		game._read_sign()
		check(game._sign_panel != null and game._sign_panel.text == quest.clues[i].note, "the right one")
		check(quest.clues[i].note.contains(trail.heading()), "which tells the way")
		check(objective.text.contains(trail.heading()), "as does the objective")
		if game._sign_panel != null:
			game._sign_panel.close()
	player.position = quest.site + Vector2(-100, 60)
	await _frames(2)
	check_eq(game._quest_run.step, QuestRun.Step.DIG, "and there is the truck")
	check_eq(game.hud._marker.target, game.ctx.wreck.marker_position(), "marked now that it is found")
	await free_game(game)
	_fresh()


func test_clues_can_be_skipped() -> void:
	_fresh()
	Quests.start(Quests.ALL[0])
	var game := make_game()
	game.director.set_process(false)
	game.ctx.player.position = Quests.ALL[0].clues[2].position
	await _frames(2)
	check_eq(game.ctx.trail.found, 3, "a later clue covers the ones before it")
	await free_game(game)
	_fresh()


func test_tools_are_won_from_the_truck() -> void:
	_fresh()
	var quest := Quests.find(&"the_last_shopkeeper")
	Quests.start(quest)
	var game := make_game()
	var wreck := game.ctx.wreck
	var player := game.ctx.player
	game.director.set_process(false)
	check_eq(wreck.position, quest.site, "the truck stands where the quest says")
	check_eq(wreck.piles_left(), TruckWreck.PILES.size(), "buried in debris")

	game.ctx.enemies.health_scale = 2.0
	player.position = wreck.position + Vector2(0, 60)
	await _frames(2)
	check_near(wreck.piles[0]._health, DebrisPile.HEALTH * 2.0, "debris is as tough as the enemies are by now")

	# Standing by the debris is enough: the hose turns to it on its own.
	var before := wreck.piles_left()
	for i in 3000:
		player.position = wreck.piles[0].global_position + Vector2(0, 40)
		await tree.process_frame
		if wreck.piles_left() < before:
			break
	check(wreck.piles_left() < before, "the hose washes the debris away")

	# The rest goes quickly, to see what it sets off. Enemies only come from ambushes here.
	var banners: Array[String] = []
	var listen := func(title: String, _sub: String, _boss: bool) -> void: banners.append(title)
	Events.announcement.connect(listen)
	while wreck.piles_left() > 0:
		wreck.piles[0].damage(INF)
		wreck._clear(wreck.piles[0])
		await tree.process_frame
	for ambush in quest.ambushes:
		check_eq(banners.count(ambush.announcement), 1, "%s happens once" % ambush.announcement)
	check(game.ctx.enemies.count() > 0, "somebody objects to the digging")
	check_eq(_quest_items(game).size(), 0, "clearing it all is not enough")

	for i in 300:
		await tree.process_frame
		if game._quest_run.step == QuestRun.Step.GUARDIAN:
			break
	Events.announcement.disconnect(listen)
	var guardian := game._quest_run.guardian
	check(guardian != null and guardian.data == quest.guardian, "the debris fights back")
	if guardian != null:
		check(guardian.position.distance_to(player.position) > 60.0, "at a fair distance")
		await _frames(2)
		check(game.hud._marker.target.distance_to(guardian.position) < 60.0, "with the arrow on it")
		var at := guardian.position
		game.ctx.enemies.damage(guardian, 1.0e6)
		await _frames(2)
		check_eq(_quest_items(game).size(), 1, "beating it frees the tools, once")
		if not _quest_items(game).is_empty():
			check(_quest_items(game)[0].texture == quest.item_texture, "it looks like the tools")
			check(_quest_items(game)[0].position.distance_to(at) < 30.0, "where it fell")
			player.position = _quest_items(game)[0].position
	for i in 120:
		if tree.paused:   # the guardian's crate and experience offer upgrades
			game.level_up_screen._open_time = 0
			(game.level_up_screen._cards.get_child(0) as Button).pressed.emit()
		await tree.process_frame
		if Quests.is_done(quest):
			break
	check(Quests.is_done(quest), "picking them up completes the quest")
	check(not game.hud._marker.visible and game.hud._objective.text == "", "nothing left to point at")
	await free_game(game)

	game = make_game()
	check(game.ctx.wreck != null and game.ctx.wreck.piles_left() == 0, "next time the truck is there, dug out")
	check(game.ctx.trail == null, "without a trail to follow")
	check(not game.hud._marker.visible, "and not marked")
	await free_game(game)
	_fresh()


func test_every_weapon_clears_debris() -> void:
	_fresh()
	Quests.start(Quests.ALL[0])
	Router.pending_character = load("res://resources/characters/the_slayer.tres")
	Router.pending_stage = null
	var game: Game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	host.add_child(game)
	game.director.set_process(false)
	var pile := game.ctx.wreck.piles[FRONT_PILE]
	game.ctx.player.position = pile.global_position + Vector2(0, 40)
	for i in 900:
		await tree.process_frame
		if pile.cleared:
			break
	check(pile.cleared, "8-balls work too")
	await free_game(game)
	Router.pending_character = null
	_fresh()


func test_enemies_come_before_debris() -> void:
	_fresh()
	Quests.start(Quests.ALL[0])
	var game := make_game()
	game.director.set_process(false)
	var player := game.ctx.player
	var pile := game.ctx.wreck.piles[FRONT_PILE]
	player.position = pile.global_position + Vector2(0, 40)
	var weapon: Weapon = player.weapons.weapons[0]
	check(weapon.nearest_target(150.0) == pile, "debris when nothing is closer")
	var enemy := game.ctx.enemies.spawn(load("res://resources/enemies/dry_one.tres"), player.position + Vector2(0, 20))
	await tree.process_frame
	check(weapon.nearest_target(150.0) == enemy, "but a closer enemy goes first")
	await free_game(game)
	_fresh()


func test_sign_by_the_truck() -> void:
	_fresh()
	Quests.start(Quests.ALL[0])
	var game := make_game()
	game.director.set_process(false)
	await tree.process_frame
	check(not game.hud._prompt.visible, "no sign at the start")
	game.ctx.player.position = game.ctx.wreck.position + TruckWreck.SIGN_AT + Vector2(0, 10)
	await tree.process_frame
	await tree.process_frame
	check(game.hud._prompt.visible, "offers to read it")
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	game.get_viewport().push_input(press)
	check(game._sign_panel != null and tree.paused, "reading pauses the run")
	if game._sign_panel != null:
		check_eq(game._sign_panel.text, "Somebody get this Beggo out of here!\n-F", "what it says")
		check(not game.pause_menu.can_pause.call(), "no pause menu on top")
		game.get_viewport().push_input(press)
	check(game._sign_panel == null and not tree.paused, "the same key puts it down")
	game.hud.interact_pressed.emit()
	check(game._sign_panel != null, "the button on screen works as well")
	if game._sign_panel != null:
		game._sign_panel.close()
	await free_game(game)
	_fresh()


func test_church_guide_and_quest_book() -> void:
	_fresh()
	var hub := _make_hub()
	for object: TownGuide in [hub.quest_book, hub.hosi, hub.quest_book]:
		hub.hero.position = object.position + Vector2(0, 10)
		await tree.process_frame
		check_eq(hub.focus, object, "guide and book have distinct prompts")
		hub.use_focus()
		check(hub.panel is GuidePanel and tree.paused, "guide panel pauses town")
		check_eq((hub.panel as GuidePanel).is_book, object.is_book, "correct page")
		hub.panel.close()
	hub.hero.position = Town.find(&"church").position + Vector2(0, 10)
	await tree.process_frame
	check(hub.focus is TownBuilding, "church entrance remains accessible")
	await _free_hub(hub)
