class_name BuildingData
extends Resource
## A building in the hub. It starts as a ruin; each entry in `tiers` is one restoration.
## Add a building by making one of these and listing it in resources/town/hosetown.tres.

enum Kind { WORKPLACE, HOME }

@export var id: StringName
@export var display_name: String
@export var kind: Kind = Kind.WORKPLACE
## Who lives or works here. Restoring a HOME brings its keeper back to town,
## seats them on the Council of Hose and unlocks them as a playable hero.
@export var keeper: CharacterData
## Ids of buildings that must be restored before this one can be.
@export var requires: Array[StringName] = []
@export var tiers: Array[BuildingTier] = []

@export_group("Ruin")
@export var ruin_texture: Texture2D
@export_multiline var ruin_description: String

@export_group("Placement")
## Middle of the front wall's foot, in town coordinates (the portal is at 0, 0).
@export var position: Vector2
## Solid ground area: full width, and depth going back from the front wall.
@export var footprint: Vector2 = Vector2(80, 30)

@export_group("Extension")
## Optional script extending BuildingPanel, for buildings with their own services.
@export var panel_script: Script
