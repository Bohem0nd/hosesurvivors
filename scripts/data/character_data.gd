class_name CharacterData
extends Resource
## Data-driven playable character. Passive logic lives in `passive_script`
## (a script extending PassiveAbility) so generic systems stay character-agnostic.

@export var id: StringName
@export var display_name: String
@export var title: String
@export_multiline var description: String
@export var sprite_sheet: Texture2D
## Optional picture for the character select card; without one the card shows
## the first idle frame.
@export var select_portrait: Texture2D
@export var frame_count: int = 6
@export var idle_frames: Vector2i = Vector2i(0, 1)   # first, last
@export var walk_frames: Vector2i = Vector2i(2, 5)
@export var walk_fps: float = 8.0                    # at base move speed
## Distance from the frame's centre down to the soles (0 = bottom of the frame).
@export var foot_offset: float = 0.0

@export_group("Held hose")
## Above 1, the sheet has one row per hose aim angle, straight up to straight
## down, and the character is drawn holding the hose. 1 = plain strip.
@export var aim_rows: int = 1
## Rear end of the drawn nozzle from the frame's centre, facing right: when
## aiming level, and when aiming straight up or down.
@export var aim_pivot: Vector2 = Vector2.ZERO
@export var aim_pivot_steep: Vector2 = Vector2.ZERO
@export var muzzle_length: float = 14.0
## The same idle and walk frames before the character has a weapon, in a single row.
@export var unarmed_sheet: Texture2D

@export_group("Stats")
@export var max_health: float = 100.0
@export var move_speed: float = 90.0
@export var damage_multiplier: float = 1.0
@export var starting_weapon: WeaponData
## Shown on the roster for characters whose weapon is not built yet.
@export var weapon_preview: String

@export_group("Passive")
@export var passive_name: String
@export_multiline var passive_description: String
@export var passive_script: Script
@export var passive_params: Dictionary = {}

@export_group("Unlock")
@export var implemented: bool = false
@export var unlocked_by_default: bool = false

@export_group("Hosetown")
## Their job in the hub, e.g. "Chief Engineer, CrackleGrid".
@export var town_role: String
## Standing picture for the hub, feet at the bottom. Without one, the first idle frame.
@export var town_sprite: Texture2D
## Things they say when talked to in the hub.
@export var town_lines: Array[String] = []


## Sheet row for a hose aimed at `angle` (its left/right side is up to the caller).
func aim_row(angle: float) -> int:
	return roundi((asin(sin(angle)) / PI + 0.5) * (aim_rows - 1))    # 0 = up, last = down


## Tip of the drawn nozzle from the frame's centre, facing right.
func nozzle_tip(angle: float) -> Vector2:
	var elevation := asin(sin(angle))
	return aim_pivot.lerp(aim_pivot_steep, absf(sin(elevation))) + Vector2.from_angle(elevation) * muzzle_length


## First idle frame (hose level), for menus.
func portrait() -> AtlasTexture:
	var size := Vector2(sprite_sheet.get_width() / frame_count, sprite_sheet.get_height() / aim_rows)
	var atlas := AtlasTexture.new()
	atlas.atlas = sprite_sheet
	atlas.region = Rect2(Vector2(size.x * idle_frames.x, size.y * (aim_rows / 2)), size)
	return atlas
