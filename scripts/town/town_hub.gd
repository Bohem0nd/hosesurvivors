class_name TownHub
extends Node2D
## Hosetown: the walkable hub between runs. Builds the town from TownData, finds what
## the player is standing next to, and opens panels.

const REACH := 26.0

var hero: TownHero
var hud: TownHud
var portal: TownPortal
var buildings: Array[TownBuilding] = []
var npcs: Array[TownNpc] = []
var hosi: TownGuide
var quest_book: TownGuide
var focus: TownObject
var panel: TownPanel

var _camera: GameCamera
var _entities: Node2D
var _rings: RingField
var _particles: ParticleField
var _intro: Tween


func _ready() -> void:
	var town := Town.data
	_rings = RingField.new()
	_rings.z_index = -5
	add_child(_rings)
	_entities = Node2D.new()
	_entities.y_sort_enabled = true
	add_child(_entities)
	_particles = ParticleField.new()
	_particles.z_index = 3
	add_child(_particles)

	hero = TownHero.new()
	hero.position = town.spawn_point
	_entities.add_child(hero)
	hero.setup(PortalPanel.last_character(), town.bounds)

	portal = TownPortal.new()
	portal.position = Vector2(0, 12)
	_entities.add_child(portal)
	hero.solids.append(portal.solid_rect())
	for data in town.buildings:
		var building := TownBuilding.new()
		_entities.add_child(building)
		building.setup(data, hero)
		buildings.append(building)
		hero.solids.append(building.solid_rect())
	var church := Town.find(&"church")
	hosi = TownGuide.new()
	hosi.position = church.position + Vector2(-church.footprint.x * 0.5, 22)
	_entities.add_child(hosi)
	quest_book = TownGuide.new(true)
	quest_book.position = hosi.position + Vector2(30, 0)
	_entities.add_child(quest_book)
	_place_npcs()

	var ground := TownGround.new()
	ground.z_index = -10
	add_child(ground)
	ground.setup(town, _entities, hero)

	_camera = GameCamera.new()
	add_child(_camera)
	var margin := 40.0
	_camera.limit_left = int(town.bounds.position.x - margin)
	_camera.limit_top = int(town.bounds.position.y - TownGround.SKYLINE.get_height() + 10)
	_camera.limit_right = int(town.bounds.end.x + margin)
	_camera.limit_bottom = int(town.bounds.end.y + margin)
	_camera.target = hero
	_camera.position = hero.position
	_camera.make_current()

	add_child(TouchControls.new())
	hud = TownHud.new()
	add_child(hud)
	hud.interact_pressed.connect(use_focus)
	hud.menu_pressed.connect(open_menu)
	hud.refresh()

	Events.building_restored.connect(_on_building_restored)
	AudioManager.play_music(town.music)
	if SaveManager.data["town_visited"]:
		hud.announce(town.display_name.to_upper(), "%d of %d buildings restored" % [Town.restored_count(), town.buildings.size()])
	else:
		_play_intro()


func _process(_delta: float) -> void:
	var nearest: TownObject = null
	if hero.can_move:
		var best := REACH
		for object: TownObject in _objects():
			var distance := object.distance_to(hero.position)
			if distance < best:
				best = distance
				nearest = object
	if nearest != focus:
		focus = nearest
		hud.set_prompt(focus.prompt() if focus != null else "")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		if _intro != null:
			_end_intro()
		else:
			use_focus()
	elif event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		open_menu()


func use_focus() -> void:
	if focus != null and panel == null:
		focus.interact(self)


func open_menu() -> void:
	open_panel(TownMenu.new())


func open_panel(p_panel: TownPanel) -> void:
	if panel != null:
		p_panel.free()
		return
	panel = p_panel
	panel.closed.connect(_on_panel_closed)
	hud.visible = false
	add_child(panel)


func _on_panel_closed() -> void:
	panel = null
	hud.visible = true
	hud.refresh()
	hud.set_prompt(focus.prompt() if focus != null else "")


func _objects() -> Array:
	var all: Array = [portal, hosi, quest_book]
	all.append_array(buildings)
	all.append_array(npcs)
	return all


# --- Residents ---------------------------------------------------------------

func _place_npcs() -> void:
	for npc in npcs:
		npc.queue_free()
	npcs.clear()
	focus = null
	for character in Town.data.roster:
		if character == hero.data or not Town.is_seated(character):
			continue
		var spot := Town.home_of(character)
		for building in Town.data.buildings:
			if building.keeper == character and building.kind == BuildingData.Kind.WORKPLACE \
					and Town.is_restored(building):
				spot = building
		var npc := TownNpc.new()
		_entities.add_child(npc)
		npc.setup(character, spot.position + Vector2(spot.footprint.x * 0.5 - 8.0, 14.0))
		npcs.append(npc)


func _on_building_restored(data: BuildingData) -> void:
	var council_whole := Town.council_restored()
	if panel != null:
		panel.close()
	for building in buildings:
		building.refresh()
	_place_npcs()
	hud.refresh()
	AudioManager.play(&"evolution")
	_camera.shake(5.0)
	var middle := data.position - Vector2(0, 30)
	_rings.ring(data.position, 10.0, 130.0, 0.8, UiTheme.WATER_LIGHT, 3.0)
	_particles.burst(middle, 70, UiTheme.WATER, 40.0, 220.0, 1.0, 2.0)
	_particles.burst(middle, 40, UiTheme.BRASS, 30.0, 160.0, 1.2, 2.0)
	if data.kind == BuildingData.Kind.HOME and council_whole:
		hud.announce("THE COUNCIL IS WHOLE", "All seven seats are filled. The Council of Hose is restored.")
	elif data.kind == BuildingData.Kind.HOME:
		hud.announce("RESTORED", "%s takes a seat on the Council of Hose." % data.keeper.display_name)
	else:
		hud.announce("RESTORED", "%s stands again." % data.display_name)


# --- First visit -------------------------------------------------------------

## Pans from the moonlit keep and ruined church down to the portal, once ever.
func _play_intro() -> void:
	SaveManager.data["town_visited"] = true
	SaveManager.save_game()
	hero.can_move = false
	_camera.target = null
	_camera.position = Vector2(0, -340)
	hud.announce("HOSETOWN", "What is left of it.")
	_intro = create_tween()
	_intro.tween_interval(1.8)
	_intro.tween_property(_camera, "position", hero.position, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_intro.tween_callback(_end_intro)


func _end_intro() -> void:
	_intro.kill()
	_intro = null
	_camera.target = hero
	hero.can_move = true
	hud.announce("REBUILD HOSETOWN", "Walk north to meet Hósi by the church.")
