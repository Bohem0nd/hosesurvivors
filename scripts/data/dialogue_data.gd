class_name DialogueData
extends Resource
## A conversation, written as plain text so it can be edited without touching code:
##
##   HOSI: By the Holy Hose… a person?!        a spoken line (speakers: DialoguePanel.SPEAKERS)
##   * weapon                                  a stage cue, acted out by the hub
##   # NEW QUEST | THE LAST SHOPKEEPER | Enter the Dry Wastelands.    a full-width card:
##                                             heading | title | text | upgrade icon
##
## Blank lines are ignored.

enum Kind { LINE, CUE, CARD }

class Step:
	var kind: Kind
	## Speaker id for a line, cue name for a cue.
	var who: StringName
	var text: String
	## Card fields: heading, title, text, icon.
	var fields: PackedStringArray

@export_multiline var script_text: String


func steps() -> Array[Step]:
	var out: Array[Step] = []
	for raw in script_text.split("\n"):
		var line := raw.strip_edges()
		if line == "":
			continue
		var step := Step.new()
		if line.begins_with("*"):
			step.kind = Kind.CUE
			step.who = line.substr(1).strip_edges()
		elif line.begins_with("#"):
			step.kind = Kind.CARD
			for field in line.substr(1).split("|"):
				step.fields.append(field.strip_edges())
			step.fields.resize(4)
		else:
			step.kind = Kind.LINE
			step.who = line.get_slice(":", 0)
			step.text = line.substr(line.find(":") + 1).strip_edges()
		out.append(step)
	return out
