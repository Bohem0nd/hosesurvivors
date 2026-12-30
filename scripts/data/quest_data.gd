class_name QuestData
extends Resource
## Something Hósi has asked for: fetch an item from a map. State lives in Quests.

@export var id: StringName
@export var title: String
@export var objective: String

@export_group("Item")
@export var item_name: String
@export var item_texture: Texture2D
## Map the item is found on, dropped by the first elite or boss beaten there.
@export var stage_id: StringName
