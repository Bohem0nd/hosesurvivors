class_name TownMenu
extends TownPanel
## Small menu for the hub.

signal save_pressed


func _build() -> void:
	frame.add_child(MenuHelpers.centered_label("HOSETOWN", 110, 24, UiTheme.BRASS, true))
	var box := VBoxContainer.new()
	box.position = Vector2(245, 160)
	box.add_theme_constant_override("separation", 6)
	frame.add_child(box)
	var resume := MenuHelpers.button("BACK TO TOWN", close)
	box.add_child(resume)
	box.add_child(MenuHelpers.button("SAVE GAME", func() -> void:
		close()
		save_pressed.emit()))
	box.add_child(MenuHelpers.sfx_controls())
	box.add_child(MenuHelpers.button("TITLE SCREEN", Router.goto_menu))
	resume.grab_focus.call_deferred()
