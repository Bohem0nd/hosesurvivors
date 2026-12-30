class_name Pickup
extends Sprite2D
## Pooled pickup instance. Updated by PickupManager.

enum Kind { XP, COIN, HEAL, CRATE, MAGNET, QUEST }

var kind: Kind
var value: float
var attracted: bool = false
var speed: float = 0.0
var ready_at: float = 0.0   # PickupManager clock value from which it can be attracted
var index: int = -1
var scatter: Vector2 = Vector2.ZERO
var moving: bool = false     # in PickupManager's per-frame list
