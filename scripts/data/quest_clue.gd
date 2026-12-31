class_name QuestClue
extends Resource
## Something lost along the way to a quest's site. Finding it confirms the trail and
## tells which way it goes on.

@export var title: String
@export var position: Vector2
@export var texture: Texture2D
## What the note on it says.
@export_multiline var note: String
