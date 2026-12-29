class_name BuildingTier
extends Resource
## One step of restoring a building: what it costs and what the town gets.

@export var cost: int = 100
@export var texture: Texture2D
@export_multiline var description: String
## Applied to the hero at the start of every run once this tier is built.
## Empty on everything for now: Hosetown does not change combat yet.
@export var perks: Array[StatModifier] = []
