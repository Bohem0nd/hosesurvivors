class_name TownGuide
extends TownObject

const HOSI := preload("res://assets/sprites/town/hosi.png")
const BOOK := preload("res://assets/sprites/town/quest_book.png")

var is_book: bool


func _init(book: bool = false) -> void:
	is_book = book
	var shadow := Sprite2D.new()
	shadow.texture = TownNpc.SHADOW
	add_child(shadow)
	var sprite := Sprite2D.new()
	sprite.texture = BOOK if is_book else HOSI
	sprite.offset.y = 2.0 - sprite.texture.get_height() * 0.5
	add_child(sprite)


func distance_to(point: Vector2) -> float:
	return maxf(0.0, super(point) - TownNpc.PRIORITY)


func prompt() -> String:
	return "OPEN QUEST LOG" if is_book else "TALK: HÓSI HJÁLPARÁLFUR"


func interact(hub: TownHub) -> void:
	if not is_book and not SaveManager.data["met_hosi"]:
		SaveManager.data["met_hosi"] = true
		SaveManager.save_game()
	var panel := GuidePanel.new()
	panel.is_book = is_book
	hub.open_panel(panel)
