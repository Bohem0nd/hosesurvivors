extends Node
## Hosetown's progress: what has been restored, what can be, and who is back on the
## Council of Hose. Rules only; the hub scene and its panels read from here.

const DATA_PATH := "res://resources/town/hosetown.tres"

var data: TownData


func _ready() -> void:
	data = load(DATA_PATH)


func find(id: StringName) -> BuildingData:
	for building in data.buildings:
		if building.id == id:
			return building
	return null


## Number of tiers built; 0 is a ruin.
func level(building: BuildingData) -> int:
	var saved := int((SaveManager.data["buildings"] as Dictionary).get(String(building.id), 0))
	return clampi(saved, 0, building.tiers.size())


func is_restored(building: BuildingData) -> bool:
	return level(building) > 0


func current_tier(building: BuildingData) -> BuildingTier:
	var built := level(building)
	return building.tiers[built - 1] if built > 0 else null


## The next restoration, or null when there is nothing left to build.
func next_tier(building: BuildingData) -> BuildingTier:
	var built := level(building)
	return building.tiers[built] if built < building.tiers.size() else null


func texture(building: BuildingData) -> Texture2D:
	var tier := current_tier(building)
	return tier.texture if tier != null else building.ruin_texture


func missing_requirements(building: BuildingData) -> Array[BuildingData]:
	var missing: Array[BuildingData] = []
	for id in building.requires:
		var other := find(id)
		if other != null and not is_restored(other):
			missing.append(other)
	return missing


## Requirements met and something left to build, whether or not it is affordable.
func is_available(building: BuildingData) -> bool:
	return next_tier(building) != null and missing_requirements(building).is_empty()


func can_restore(building: BuildingData) -> bool:
	return is_available(building) and SaveManager.get_coins() >= next_tier(building).cost


## Pays for and builds the next tier. Returns false if that isn't possible.
func restore(building: BuildingData) -> bool:
	if not can_restore(building):
		return false
	var saved := SaveManager.data["buildings"] as Dictionary
	SaveManager.data["coins"] = SaveManager.get_coins() - next_tier(building).cost
	saved[String(building.id)] = level(building) + 1
	if building.kind == BuildingData.Kind.HOME and building.keeper != null:
		SaveManager.unlock(building.keeper)
	SaveManager.save_game()
	Events.building_restored.emit(building)
	return true


func restored_count() -> int:
	return data.buildings.filter(is_restored).size()


# --- The Council of Hose ----------------------------------------------------

func home_of(character: CharacterData) -> BuildingData:
	for building in data.buildings:
		if building.kind == BuildingData.Kind.HOME and building.keeper == character:
			return building
	return null


## A hero is back in town, and seated on the Council, once their house stands.
func is_seated(character: CharacterData) -> bool:
	var home := home_of(character)
	return home != null and is_restored(home)


func seated_count() -> int:
	return data.roster.filter(is_seated).size()


func council_restored() -> bool:
	return seated_count() == data.roster.size()


# --- Guidance and run bonuses -----------------------------------------------

## The cheapest building that could be restored next; null once the town is whole.
func next_goal() -> BuildingData:
	var best: BuildingData = null
	for building in data.buildings:
		if is_available(building) and (best == null or next_tier(building).cost < next_tier(best).cost):
			best = building
	return best


## Stat changes from every tier built so far.
func perks() -> Array[StatModifier]:
	var all: Array[StatModifier] = []
	for building in data.buildings:
		for i in level(building):
			all.append_array(building.tiers[i].perks)
	return all
