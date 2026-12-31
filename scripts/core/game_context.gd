class_name GameContext
extends RefCounted
## References to the live systems of a run. Passed explicitly to anything that
## needs them (weapons, behaviors, passives) instead of scene-tree lookups.

var player: Player
var enemies: EnemyManager
var projectiles: ProjectileManager
var pickups: PickupManager
var particles: ParticleField
var rings: RingField
var numbers: DamageNumbers
var camera: GameCamera
var hazards: Node2D
## Beggo's truck; null on maps without one.
var wreck: TruckWreck
## Tyre tracks to it; null unless its quest is on.
var trail: QuestTrail
var stage: StageData
