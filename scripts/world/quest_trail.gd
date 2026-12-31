class_name QuestTrail
extends Node2D
## Tyre tracks from the start of a map to a quest's site, past the things that fell off
## on the way. The wind has swept away a stretch between every two stops, so the hero has
## to search a little for where they go on.

## The hero has reached clue number `index`.
signal clue_found(index: int)

const STAMP := preload("res://assets/sprites/environment/tyre_tracks.png")
const STEP := 8.0
## Tracks start this far from the hero, and stop this far short of the site.
const START_AT := 40.0
const STOP_SHORT := 60.0
## How far the tracks weave to either side between two stops.
const SWAY := 80.0
## Stretch of each leg (0-1) without any tracks, and how long they take to fade.
const GAP := Vector2(0.48, 0.72)
const FADE := 0.1
const FOUND_RANGE := 90.0
const READ_REACH := 30.0
## Radius kept free of stage props around each clue.
const CLEARING := 60.0
const COMPASS: Array[String] = ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]

var clues: Array[QuestClue] = []
## Clues found so far. One that was skipped counts as found with the next.
var found: int = 0

var _ctx: GameContext
var _stops: PackedVector2Array
## Points along each leg where tracks can be seen.
var _visible: Array[PackedVector2Array] = []


func setup(ctx: GameContext, quest: QuestData) -> void:
	_ctx = ctx
	clues = quest.clues
	y_sort_enabled = true
	_stops.append(Vector2.ZERO)
	for clue in clues:
		_stops.append(clue.position)
		var sprite := Sprite2D.new()
		sprite.texture = clue.texture
		sprite.offset.y = -clue.texture.get_height() * 0.5
		sprite.position = clue.position
		add_child(sprite)
	_stops.append(quest.site)
	for leg in _stops.size() - 1:
		var tracks := Tracks.new()
		tracks.z_index = -9   # just above the ground
		_lay(leg, tracks)
		add_child(tracks)


func _process(_delta: float) -> void:
	for i in range(clues.size() - 1, found - 1, -1):
		if _ctx.player.position.distance_to(clues[i].position) < FOUND_RANGE:
			found = i + 1
			clue_found.emit(i)
			return


## Which way the next stop lies from the last one found.
func heading() -> String:
	var way := _stops[found + 1] - _stops[found]
	return COMPASS[posmod(roundi(way.angle() / (TAU / 8.0)), 8)]


## The spot on the tracks closest to `point`, leaving out legs not reached yet.
func nearest_tracks(point: Vector2) -> Vector2:
	var best := _stops[0]
	for leg in found + 1:
		for spot in _visible[leg]:
			if point.distance_squared_to(spot) < point.distance_squared_to(best):
				best = spot
	return best


## The clue whose note can be read from `point`, or null.
func clue_in_reach(point: Vector2) -> QuestClue:
	for clue in clues:
		if point.distance_to(clue.position) < READ_REACH:
			return clue
	return null


## A spot on a leg; t runs from 0 to 1.
func point_on(leg: int, t: float) -> Vector2:
	var line := _stops[leg + 1] - _stops[leg]
	var side := SWAY if leg % 2 == 0 else -SWAY
	return _stops[leg] + line * t + line.orthogonal().normalized() * sin(t * TAU) * side


func legs() -> int:
	return _visible.size()


func _lay(leg: int, tracks: Tracks) -> void:
	var length := _stops[leg].distance_to(_stops[leg + 1])
	var from := START_AT if leg == 0 else 0.0
	var to := length - (STOP_SHORT if leg == _stops.size() - 2 else 0.0)
	var spots := PackedVector2Array()
	var along := from
	while along < to:
		var t := along / length
		var wear := clampf(maxf(GAP.x - t, t - GAP.y) / FADE, 0.0, 1.0)
		if wear > 0.0:
			var at := point_on(leg, t)
			var way := (point_on(leg, t + 0.002) - at).angle()
			tracks.stamps.append([Transform2D(way, at), wear])
			spots.append(at)
		along += STEP
	_visible.append(spots)


class Tracks extends Node2D:
	## [where: Transform2D, opacity: float]
	var stamps: Array[Array] = []

	func _draw() -> void:
		for stamp in stamps:
			draw_set_transform_matrix(stamp[0])
			draw_texture(STAMP, -STAMP.get_size() * 0.5, Color(1.0, 1.0, 1.0, stamp[1]))
