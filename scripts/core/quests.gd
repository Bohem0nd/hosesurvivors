class_name Quests
## Which quests have been given and finished. Rules only; stored in the save.

const ALL: Array[QuestData] = [
	preload("res://resources/quests/the_last_shopkeeper.tres"),
]


static func find(id: StringName) -> QuestData:
	for quest in ALL:
		if quest.id == id:
			return quest
	return null


static func is_active(quest: QuestData) -> bool:
	return _state(quest) == "active"


static func is_done(quest: QuestData) -> bool:
	return _state(quest) == "done"


## Every quest given so far, finished ones included.
static func given() -> Array[QuestData]:
	return ALL.filter(func(quest: QuestData) -> bool: return _state(quest) != "")


## The quest to show as the current goal, or null.
static func current() -> QuestData:
	for quest in ALL:
		if is_active(quest):
			return quest
	return null


## The quest that takes place on this map, whatever its state, or null.
static func set_on(stage: StageData) -> QuestData:
	for quest in ALL:
		if quest.stage_id == stage.id:
			return quest
	return null


## The active quest whose item lies on this map, or null.
static func on_stage(stage: StageData) -> QuestData:
	for quest in ALL:
		if is_active(quest) and quest.stage_id == stage.id:
			return quest
	return null


static func start(quest: QuestData) -> void:
	if _state(quest) == "":
		SaveManager.data["quests"][String(quest.id)] = "active"


static func complete(quest: QuestData) -> void:
	SaveManager.data["quests"][String(quest.id)] = "done"
	SaveManager.save_game()


static func _state(quest: QuestData) -> String:
	return str((SaveManager.data["quests"] as Dictionary).get(String(quest.id), ""))
