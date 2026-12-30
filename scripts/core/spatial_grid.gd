class_name SpatialGrid
extends RefCounted
## Uniform grid over enemies. Rebuilt once per frame by EnemyManager and used for
## projectile hits, weapon targeting and enemy separation.
##
## A fixed window of cells centred on the player, each holding a linked list threaded
## through flat packed arrays, so rebuilding allocates nothing per cell. Anything
## outside the window lands in its border cells: slower to search, never wrong.
## Searches read the position snapshot taken by the rebuild and only touch an Enemy
## object once it matches.

const SIDE := 64
const LAST := Vector2i(SIDE - 1, SIDE - 1)

var cell_size: float
## Cell -> newest entry in it, or -1. EnemyManager's separation loop walks these.
var head := PackedInt32Array()
## Entry -> next entry in the same cell, or -1.
var next := PackedInt32Array()
var positions := PackedVector2Array()
var radii := PackedFloat32Array()
var items: Array[Enemy] = []

var _inv: float
var _origin: Vector2   # top-left corner of the window
var _max_radius: float = 0.0


func _init(p_cell_size: float = 32.0) -> void:
	cell_size = p_cell_size
	_inv = 1.0 / p_cell_size
	head.resize(SIDE * SIDE)
	clear()


func clear(center: Vector2 = Vector2.ZERO) -> void:
	head.fill(-1)
	next.clear()
	positions.clear()
	radii.clear()
	items.clear()
	_max_radius = 0.0
	_origin = center - Vector2.ONE * (SIDE * cell_size * 0.5)


func insert(enemy: Enemy) -> void:
	var cell := cell_index(enemy.position)
	next.append(head[cell])
	head[cell] = items.size()
	positions.append(enemy.position)
	radii.append(enemy.radius)
	items.append(enemy)
	_max_radius = maxf(_max_radius, enemy.radius)


## Replaces the contents with `enemies`, whose positions and radii are given as
## matching packed arrays. Same result as clear() + insert() for each, but faster.
func rebuild(center: Vector2, enemies: Array[Enemy], p_positions: PackedVector2Array,
		p_radii: PackedFloat32Array) -> void:
	var n := enemies.size()
	head.fill(-1)
	next.resize(n)
	positions = p_positions.duplicate()
	radii = p_radii.duplicate()
	items.assign(enemies)
	_origin = center - Vector2.ONE * (SIDE * cell_size * 0.5)
	_max_radius = 0.0
	for i in n:
		var c := Vector2i((positions[i] - _origin) * _inv).clamp(Vector2i.ZERO, LAST)
		var cell := c.y * SIDE + c.x
		next[i] = head[cell]
		head[cell] = i
		if radii[i] > _max_radius:
			_max_radius = radii[i]


func cell_index(pos: Vector2) -> int:
	var c := _cell(pos)
	return c.y * SIDE + c.x


func _cell(pos: Vector2) -> Vector2i:
	return Vector2i((pos - _origin) * _inv).clamp(Vector2i.ZERO, LAST)


## Appends every enemy whose body overlaps the circle to `out`.
func query_circle(pos: Vector2, radius: float, out: Array[Enemy]) -> void:
	var reach := Vector2.ONE * (radius + _max_radius)
	var from := _cell(pos - reach)
	var to := _cell(pos + reach)
	for cy in range(from.y, to.y + 1):
		for cell in range(cy * SIDE + from.x, cy * SIDE + to.x + 1):
			var i := head[cell]
			while i >= 0:
				var r := radius + radii[i]
				if positions[i].distance_squared_to(pos) <= r * r and _is_current(i):
					out.append(items[i])
				i = next[i]


## Nearest enemy within max_distance, or null. Searches ring by ring so the common
## case (something close) stays cheap.
func nearest(pos: Vector2, max_distance: float) -> Enemy:
	var best := -1
	var best_d2 := max_distance * max_distance
	var center := _cell(pos)
	var max_ring := mini(ceili(max_distance * _inv), SIDE)
	for ring in range(0, max_ring + 1):
		# Once something is found, one more ring guarantees correctness.
		if best >= 0 and float(ring - 1) * cell_size > sqrt(best_d2):
			break
		for cy in range(maxi(center.y - ring, 0), mini(center.y + ring, SIDE - 1) + 1):
			var edge_row := cy == center.y - ring or cy == center.y + ring
			var step := 1 if edge_row else maxi(ring * 2, 1)
			for cx in range(center.x - ring, center.x + ring + 1, step):
				if cx < 0 or cx >= SIDE:
					continue
				var i := head[cy * SIDE + cx]
				while i >= 0:
					var d2 := positions[i].distance_squared_to(pos)
					if d2 < best_d2 and _is_current(i):
						best_d2 = d2
						best = i
					i = next[i]
	return items[best] if best >= 0 else null


## False once an enemy has died and been respawned elsewhere since the last rebuild.
func _is_current(i: int) -> bool:
	return items[i].position == positions[i]
