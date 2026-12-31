class_name QuestData
extends Resource
## Something Hósi has asked for: fetch an item from a map. State lives in Quests.

@export var id: StringName
@export var title: String
@export var objective: String

@export_group("Item")
@export var item_name: String
@export var item_texture: Texture2D
## Map the item is found on, buried with the red truck.
@export var stage_id: StringName

@export_group("Site")
## Where the truck stands on that map; the hero starts at (0, 0).
@export var site: Vector2
## Written on the sign beside it.
@export_multiline var sign_text: String
## Tyre tracks lead from the start past each of these, in order, to the site.
@export var clues: Array[QuestClue] = []

@export_group("Fight")
## Spread evenly over the digging; their `time` is not used.
@export var ambushes: Array[StageEvent] = []
## Rises from the debris once it is all cleared, and carries the item.
@export var guardian: EnemyData
@export var guardian_subtitle: String
