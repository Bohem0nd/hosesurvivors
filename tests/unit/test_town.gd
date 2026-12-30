extends TestSuite
## Hosetown: restoration rules, the Council, the hub scene and its panels.


func _fresh(coins: int = 0) -> void:
	SaveManager.data = SaveManager._defaults()
	SaveManager.data["coins"] = coins
	SaveManager.data["town_visited"] = true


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


func test_first_visit_intro_plays_once() -> void:
	_fresh()
	SaveManager.data["town_visited"] = false
	var hub := _make_hub()
	check(not hub.hero.can_move, "hero waits during the intro")
	hub._unhandled_input(_press(&"interact"))
	check(hub.hero.can_move and hub.panel == null, "interact skips it")
	await _free_hub(hub)
	SaveManager.data["town_visited"] = true
	hub = _make_hub()
	check(hub.hero.can_move, "no intro the second time")
	await _free_hub(hub)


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
		if object == hub.hosi:
			check(SaveManager.data["met_hosi"], "meeting Hósi counts")
	hub.hero.position = Town.find(&"church").position + Vector2(0, 10)
	await tree.process_frame
	check(hub.focus is TownBuilding, "church entrance remains accessible")
	await _free_hub(hub)
