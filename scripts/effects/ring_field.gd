class_name RingField
extends Node2D
## Ground-level effects: expanding shockwave rings and fading puddles. Every one is a
## plain quad that ring.gdshader turns into a circle: draw_arc/draw_circle would build
## and upload a new polygon per ring per frame, each with its own draw call.

const MAX_ITEMS := 90
const RING_SHADER := preload("res://assets/shaders/ring.gdshader")

static var _material: ShaderMaterial
static var _pixel: ImageTexture

class Item:
	var pos: Vector2
	var r0: float
	var r1: float
	var life: float
	var max_life: float
	var color: Color
	var filled: bool
	var width: float

var _items: Array[Item] = []


func _init() -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = RING_SHADER
		var image := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_pixel = ImageTexture.create_from_image(image)
	material = _material


func ring(pos: Vector2, r0: float, r1: float, life: float, color: Color, width: float = 1.0) -> void:
	_add(pos, r0, r1, life, color, false, width)


func puddle(pos: Vector2, radius: float, life: float, color: Color) -> void:
	_add(pos, radius * 0.5, radius, life, color, true, 1.0)


func _add(pos: Vector2, r0: float, r1: float, life: float, color: Color, filled: bool, width: float) -> void:
	if _items.size() >= MAX_ITEMS:
		_items.remove_at(0)
	var it := Item.new()
	it.pos = pos
	it.r0 = r0
	it.r1 = r1
	it.life = life
	it.max_life = life
	it.color = color
	it.filled = filled
	it.width = width
	_items.append(it)


func _process(delta: float) -> void:
	if _items.is_empty():
		return
	var i := _items.size() - 1
	while i >= 0:
		_items[i].life -= delta
		if _items[i].life <= 0.0:
			_items.remove_at(i)
		i -= 1
	queue_redraw()


func _draw() -> void:
	for it in _items:
		var t := 1.0 - it.life / it.max_life
		var c := it.color
		var extent: Vector2
		var width := 0.0
		if it.filled:
			var grow := minf(1.0, t * 6.0)
			c.a *= 1.0 - t
			# Squashed circle reads as a puddle on the ground plane.
			extent = Vector2(1.0, 0.6) * lerpf(it.r0, it.r1, grow)
		else:
			c.a *= 1.0 - t * t
			width = maxf(1.0, roundf(it.width))
			extent = Vector2.ONE * (lerpf(it.r0, it.r1, 1.0 - (1.0 - t) * (1.0 - t)) + width * 0.5)
		# The texture is 1x1, so this source rect is the quad's UV range (see the shader).
		draw_texture_rect_region(_pixel, Rect2(it.pos - extent, extent * 2.0),
				Rect2(width * 2.0, 0.0, 1.0, 1.0), c, false, false)
