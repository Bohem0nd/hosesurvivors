class_name BuildingPanel
extends TownPanel
## Shows a building and lets the player restore it. Buildings with services of their own
## extend this, override _build_services(), and are named in BuildingData.panel_script.

var building: BuildingData


func _build() -> void:
	var restored := Town.is_restored(building)
	var tier := Town.next_tier(building)

	var panel := PanelContainer.new()
	panel.position = Vector2(60, 34)
	panel.custom_minimum_size = Vector2(520, 250)
	frame.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	column.add_child(UiTheme.label(building.display_name.to_upper(), 16, UiTheme.BRASS, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)

	var picture := TextureRect.new()
	picture.texture = Town.texture(building)
	picture.custom_minimum_size = Vector2(176, 200)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(picture)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 7)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UiTheme.label("RESTORED" if restored else "IN RUINS", 8,
			UiTheme.GOOD if restored else UiTheme.DANGER, true))
	add_text(info, Town.current_tier(building).description if restored else building.ruin_description)
	if building.keeper != null:
		var home := building.kind == BuildingData.Kind.HOME
		add_text(info, "%s: %s" % ["RESIDENT" if home else "KEEPER", building.keeper.display_name.to_upper()],
				UiTheme.WATER_LIGHT)
		if home and not restored:
			add_text(info, "Restoring this house brings them back to the Council of Hose.", UiTheme.TEXT_DIM)
	if restored:
		_build_services(info)

	var buttons := HBoxContainer.new()
	buttons.position = Vector2(60, 300)
	buttons.size = Vector2(520, 20)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 10)
	frame.add_child(buttons)
	var leave := MenuHelpers.button("LEAVE", close, 100)
	var first := leave
	if tier != null:
		var missing := Town.missing_requirements(building)
		for other in missing:
			add_text(info, "RESTORE FIRST: %s" % other.display_name.to_upper(), UiTheme.DANGER)
		add_text(info, "COST: %d HOSE COINS   (YOU HAVE %d)" % [tier.cost, SaveManager.get_coins()], UiTheme.BRASS)
		var restore := MenuHelpers.button("UPGRADE" if restored else "RESTORE", Town.restore.bind(building), 160)
		restore.disabled = not Town.can_restore(building)
		buttons.add_child(restore)
		if not restore.disabled:
			first = restore
		elif missing.is_empty():
			add_text(info, "Earn more Hose Coins beyond the portal.", UiTheme.TEXT_DIM)
	buttons.add_child(leave)
	first.grab_focus.call_deferred()


## Override to add what a restored building offers.
func _build_services(_info: VBoxContainer) -> void:
	pass


func add_text(parent: Control, text: String, color: Color = UiTheme.TEXT) -> void:
	var label := UiTheme.label(text, 8, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 310.0
	parent.add_child(label)
