extends Node
## Captures screenshots of any scene for visual review (needs a display, e.g. xvfb-run).
##
##   xvfb-run -a godot --fixed-fps 60 res://tests/screenshot.tscn -- \
##       --scene=res://scenes/game.tscn --at=5,30,90 --out=/tmp/shots [--god] [--bot=kite|wander|idle|quest] [--skip-to=590] [--hold-levelup] [--pause-at-end] [--touch]
##
## Add --resolution=WxH (a Godot flag, before --) to check other screen shapes; --touch
## switches to the touch layout (pause button, bigger buttons, joystick hint).
##
## For the hub (--scene=res://scenes/town.tscn): --coins=N, --restore=all or a list of
## building ids, --town-at=x,y to place the hero, --open=portal, menu or a building id,
## --first-visit to see the intro, --before-hosi for the state right after it,
## --open=hosi for the first talk or --open=book for the quest log. --talk-from=N starts
## the first talk at its Nth step.
##
## --hero=<character id> picks the hero, in the hub and in a run.
##
## --player-at=x,y starts a run somewhere else on the map; --read-sign opens the sign there.
##
## In the game scene a bot plays and auto-picks upgrades.

var scene_path := "res://scenes/ui/main_menu.tscn"
var out_dir := "user://shots"
var times: Array[float] = [1.0]
var god := false
var skip_to := -1.0
var hold_levelup := false
var bot := "kite"
var t := 0.0
var started := false
var game: Game
var shot_index := 0
var pause_at_end := false
var town_at := Vector2.INF
var town_open := ""
var player_at := Vector2.INF
var read_sign := false
var talk_from := -1
var hub: TownHub


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.persist = false
	SaveManager.load_game()
	SaveManager.data["town_visited"] = true
	SaveManager.data["met_hosi"] = true
	Quests.start(Quests.ALL[0])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			scene_path = arg.get_slice("=", 1)
		elif arg.begins_with("--out="):
			out_dir = arg.get_slice("=", 1)
		elif arg.begins_with("--at="):
			times.clear()
			for part in arg.get_slice("=", 1).split(","):
				times.append(float(part))
		elif arg.begins_with("--skip-to="):
			skip_to = float(arg.get_slice("=", 1))
		elif arg == "--god":
			god = true
		elif arg.begins_with("--bot="):
			bot = arg.get_slice("=", 1)
		elif arg == "--pause-at-end":
			pause_at_end = true
		elif arg == "--touch":
			Device._set_touch_mode(true)
		elif arg == "--hold-levelup":
			hold_levelup = true
		elif arg.begins_with("--hero="):
			SaveManager.data["last_character"] = arg.get_slice("=", 1)
			Router.pending_character = load("res://resources/characters/%s.tres" % arg.get_slice("=", 1))
		elif arg.begins_with("--coins="):
			SaveManager.data["coins"] = int(arg.get_slice("=", 1))
		elif arg.begins_with("--restore="):
			var ids := arg.get_slice("=", 1).split(",")
			for building in Town.data.buildings:
				if ids[0] == "all" or ids.has(String(building.id)):
					SaveManager.data["buildings"][String(building.id)] = building.tiers.size()
		elif arg.begins_with("--town-at="):
			var xy := arg.get_slice("=", 1).split(",")
			town_at = Vector2(float(xy[0]), float(xy[1]))
		elif arg == "--read-sign":
			read_sign = true
		elif arg.begins_with("--player-at="):
			var spot := arg.get_slice("=", 1).split(",")
			player_at = Vector2(float(spot[0]), float(spot[1]))
		elif arg.begins_with("--open="):
			town_open = arg.get_slice("=", 1)
		elif arg == "--first-visit":
			SaveManager.data["town_visited"] = false
			SaveManager.data["met_hosi"] = false
			SaveManager.data["quests"] = {}
		elif arg == "--before-hosi":
			SaveManager.data["met_hosi"] = false
			SaveManager.data["quests"] = {}
		elif arg.begins_with("--talk-from="):
			talk_from = int(arg.get_slice("=", 1))
	DirAccess.make_dir_recursive_absolute(out_dir)
	(func() -> void: get_tree().current_scene = null).call_deferred()


func _process(delta: float) -> void:
	if not started:
		if get_tree().current_scene == self:
			return
		started = true
		get_tree().change_scene_to_file(scene_path)
		return
	t += delta
	if game == null and get_tree().current_scene is Game:
		game = get_tree().current_scene
		game.ctx.player.invulnerable = god
		game.ctx.player.input_override = _bot
		if player_at != Vector2.INF:
			game.ctx.player.position = player_at
		if skip_to > 0.0:
			RunState.time = skip_to
	if read_sign and game != null and t > 0.3:
		read_sign = false
		game._read_sign()
	if hub == null and get_tree().current_scene is TownHub:
		hub = get_tree().current_scene
		if town_at != Vector2.INF:
			hub.hero.position = town_at
		_open_in_town()
	if game != null and game.level_up_screen.visible and not (hold_levelup and shot_index == times.size() - 1):
		var cards := game.level_up_screen._cards
		if cards.get_child_count() > 0:
			game.level_up_screen._open_time = 0
			(cards.get_child(TestBot.choose_card(game.level_up_screen.current_offers)) as Button).pressed.emit()
	if pause_at_end and game != null and shot_index == times.size() - 1 and t >= times[shot_index] - 0.5 \
			and not game.pause_menu.visible and not get_tree().paused:
		game.pause_menu.open()
	if shot_index < times.size() and t >= times[shot_index]:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := "%s/shot_%02d.png" % [out_dir, shot_index]
		img.save_png(path)
		printerr("saved ", path)
		shot_index += 1
		if shot_index >= times.size():
			get_tree().quit()


func _open_in_town() -> void:
	match town_open:
		"":
			pass
		"portal":
			hub.portal.interact(hub)
		"menu":
			hub.open_menu()
		"saves":
			hub.open_panel(SavesPanel.new(SavesPanel.Mode.SAVE))
		"book":
			hub.quest_book.interact(hub)
		"hosi":
			hub.hosi.interact(hub)
			if talk_from >= 0:
				hub.hero.position = hub.hosi.position + HosiEncounter.CLOSER
				hub.camera.position = hub.hosi.position + HosiEncounter.VIEW
				var talk := hub.panel as DialoguePanel
				talk._index = talk_from - 1
				talk._busy = false
				talk._next()
		_:
			for building in hub.buildings:
				if String(building.data.id) == town_open:
					building.interact(hub)


func _bot() -> Vector2:
	return TestBot.input(bot, game.ctx, t)
