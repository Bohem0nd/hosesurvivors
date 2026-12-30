class_name EnemyAtlas
extends RefCounted
## Packs every enemy sheet, its white hit-flash silhouette and the shadow into one
## texture at runtime. The renderer can only batch sprites that share a texture and
## material, so this is what turns a horde into a handful of draw calls instead of one
## or more per enemy. Source art stays as separate files.

const SHADOW := preload("res://assets/sprites/effects/shadow.png")
const START_SIZE := Vector2i(512, 256)
const PAD := 1

var texture: ImageTexture
var shadow_region: Rect2

var _image: Image
var _regions: Dictionary = {}   # Texture2D -> [normal: Rect2, flash: Rect2]
var _cursor := Vector2i.ZERO
var _shelf := 0


func _init() -> void:
	_image = Image.create_empty(START_SIZE.x, START_SIZE.y, false, Image.FORMAT_RGBA8)
	texture = ImageTexture.create_from_image(_image)
	shadow_region = _pack(_read(SHADOW))


## Atlas rects of a sheet: [normal, white silhouette]. Packs it on first use.
func regions(sheet: Texture2D) -> Array:
	if not _regions.has(sheet):
		add([sheet])
	return _regions[sheet]


## Packs several sheets with a single texture upload (called while a run loads).
func add(sheets: Array[Texture2D]) -> void:
	var changed := false
	for sheet in sheets:
		if _regions.has(sheet):
			continue
		var image := _read(sheet)
		_regions[sheet] = [_pack(image), _pack(_silhouette(image))]
		changed = true
	if not changed:
		return
	if Vector2i(texture.get_size()) == _image.get_size():
		texture.update(_image)
	else:
		texture.set_image(_image)


func _read(sheet: Texture2D) -> Image:
	var image := sheet.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _silhouette(image: Image) -> Image:
	var bytes := image.get_data()
	for i in range(0, bytes.size(), 4):
		bytes[i] = 255
		bytes[i + 1] = 255
		bytes[i + 2] = 255
	return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, bytes)


## Places an image on the current shelf, growing the atlas when it is full.
func _pack(image: Image) -> Rect2:
	var size := image.get_size()
	var bounds := _image.get_size()
	if _cursor.x + size.x > bounds.x:
		_cursor = Vector2i(0, _cursor.y + _shelf)
		_shelf = 0
	while bounds.x < size.x:
		bounds.x *= 2
	while bounds.y < _cursor.y + size.y:
		bounds.y *= 2
	if bounds != _image.get_size():
		_image.crop(bounds.x, bounds.y)
	_image.blit_rect(image, Rect2i(Vector2i.ZERO, size), _cursor)
	var region := Rect2(_cursor, size)
	_cursor.x += size.x + PAD
	_shelf = maxi(_shelf, size.y + PAD)
	return region
