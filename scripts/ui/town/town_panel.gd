class_name TownPanel
extends CanvasLayer
## Base for everything that opens over the hub. Pauses the town while it is up;
## Esc / B closes it. Subclasses build their content in _build().

signal closed

## Centred 640x360 design area to lay content out in.
var frame: Control


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.theme  # themes do not propagate through CanvasLayers
	add_child(root)
	root.add_child(MenuHelpers.dim())
	frame = MenuHelpers.frame()
	root.add_child(frame)
	get_tree().paused = true
	_build()


func _build() -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	queue_free()
	closed.emit()
