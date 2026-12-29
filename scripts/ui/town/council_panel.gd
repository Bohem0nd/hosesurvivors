class_name CouncilPanel
extends BuildingPanel
## The Church of the Holy Hose: also shows who sits on the Council of Hose.


func _build_services(info: VBoxContainer) -> void:
	add_text(info, "THE COUNCIL OF HOSE   %d/%d" % [Town.seated_count(), Town.data.roster.size()], UiTheme.BRASS)
	var seats := VBoxContainer.new()
	seats.add_theme_constant_override("separation", 1)
	info.add_child(seats)
	for character in Town.data.roster:
		if Town.is_seated(character):
			add_text(seats, "%s - %s" % [character.display_name.to_upper(), character.town_role])
		else:
			add_text(seats, "%s - SEAT EMPTY" % character.display_name.to_upper(), UiTheme.TEXT_DIM)
