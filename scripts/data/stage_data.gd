class_name StageData
extends Resource

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## False for maps that are announced in the portal but not built yet.
@export var implemented: bool = true
@export var duration: float = 600.0
@export var max_enemies: int = 350
@export var ground_texture: Texture2D
@export var ground_tint: Color = Color.WHITE
## Props scattered deterministically; weights[i] pairs with decor[i].
@export var decor: Array[Texture2D] = []
@export var decor_weights: Array[float] = []
@export var decor_per_chunk: int = 3
@export var music: AudioStream

@export_group("Spawning")
@export var waves: Array[SpawnWave] = []
@export var events: Array[StageEvent] = []
@export var final_boss: EnemyData
@export var boss_announcement: String
@export var boss_subtitle: String
@export var health_scale_per_minute: float = 0.15
## Extra health growth that barely shows early and bites late, when builds snowball.
@export var health_scale_per_minute_squared: float = 0.0
@export var damage_scale_per_minute: float = 0.05
@export var speed_scale_per_minute: float = 0.0
