class_name TownNpc
extends TownObject
## A hero who is back in town. Stands outside their workplace, or their house until
## the workplace is restored, and has something to say.

const SHADOW := preload("res://assets/sprites/effects/shadow.png")
## People win over the building they stand next to.
const PRIORITY := 12.0

var character: CharacterData
var _next_line: int = 0


func setup(p_character: CharacterData, p_position: Vector2) -> void:
	character = p_character
	position = p_position
	var shadow := Sprite2D.new()
	shadow.texture = SHADOW
	add_child(shadow)
	var body := Sprite2D.new()
	var feet := 0.0
	if character.town_sprite != null:
		body.texture = character.town_sprite
	else:
		body.texture = character.portrait()
		feet = body.texture.get_height() * 0.5 - character.foot_offset
	body.offset.y = 2.0 + feet - body.texture.get_height() * 0.5
	body.flip_h = position.x > 0.0  # face the portal
	add_child(body)


func distance_to(point: Vector2) -> float:
	return maxf(0.0, super(point) - PRIORITY)


func prompt() -> String:
	return "TALK: %s" % character.display_name.to_upper()


func interact(hub: TownHub) -> void:
	if character.town_lines.is_empty():
		return
	hub.hud.say(character, character.town_lines[_next_line % character.town_lines.size()])
	_next_line += 1
