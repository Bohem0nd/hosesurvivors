class_name TownData
extends Resource
## The hub: its buildings, and the heroes and maps its portal offers.

@export var id: StringName
@export var display_name: String
@export var tagline: String
## Everyone with a seat on the Council of Hose, in portal order.
@export var roster: Array[CharacterData] = []
@export var stages: Array[StageData] = []
@export var buildings: Array[BuildingData] = []

@export_group("Layout")
@export var bounds: Rect2 = Rect2(-560, -360, 1120, 760)
## Out of reach of the portal, so mashing a button on arrival cannot start a run.
@export var spawn_point: Vector2 = Vector2(0, 66)
@export var ground_texture: Texture2D
## Bottom-centre anchors for non-blocking street furniture.
@export var decor: Dictionary[Texture2D, PackedVector2Array] = {}
@export var music: AudioStream
