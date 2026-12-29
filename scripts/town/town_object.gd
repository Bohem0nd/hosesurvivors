class_name TownObject
extends Node2D
## Anything in the hub the player can walk up to and use. `position` is the middle of
## its front edge on the ground, so objects y-sort against the hero's feet.

## Set by the hub when the player is close enough to use this.
var focused: bool = false


## Ground area nobody can walk through, in town coordinates. Empty = not solid.
func solid_rect() -> Rect2:
	return Rect2()


## How far `point` is from being on top of this object.
func distance_to(point: Vector2) -> float:
	var rect := solid_rect()
	if not rect.has_area():
		return point.distance_to(position)
	return point.distance_to(point.clamp(rect.position, rect.end))


## Text on the interact button.
func prompt() -> String:
	return ""


func interact(_hub: TownHub) -> void:
	pass
