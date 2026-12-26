class_name FieldSkillCatalog
extends Node

signal changed
signal level_up_requested(skill_id: String)

const COMBAT_SKILLS_SCRIPT = preload("res://A Story of Growth/core/CombatSkills.gd")

var field: FieldWindows
var category_id: String = "all"
var favorites: Dictionary = {}
var learned_entries: Array[Dictionary] = []
var category_values: Array[String] = []

func setup(p_field: FieldWindows, p_category: String) -> void:
	field = p_field
	category_id = p_category

# Future skill integration point: append dictionaries here or provide data via FieldWindows.set_skill_entries().
# Required keys: id, name, level, category, effect, desc; optional icon, small_icon, favorite, can_level_up, learn_order.
func get_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var active: Array = field._party.active_members() if field._party != null else []
	var skill_owner: FieldUnit = active[0] as FieldUnit if not active.is_empty() else null
	var skill_ids: Array = skill_owner.skills if skill_owner != null else []
	var order: int = 0
	for raw_id in skill_ids:
		var id: String = str(raw_id)
		var definition: Dictionary = COMBAT_SKILLS_SCRIPT.get_skill(id)
		var entry: Dictionary = definition.duplicate(true)
		entry["id"] = id
		entry["name"] = str(entry.get("name", id))
		entry["level"] = int(entry.get("level", 1))
		entry["category"] = str(entry.get("category", entry.get("kind", "기타")))
		entry["effect"] = str(entry.get("effect", "위력 %d · 사거리 %d칸 · 기력 %d" % [int(entry.get("power", 0)), int(entry.get("range", 0)), int(entry.get("cost", 0))]))
		entry["desc"] = str(entry.get("desc", "설명이 등록되지 않았습니다."))
		entry["learn_order"] = order
		entry["favorite"] = bool(favorites.get(id, false))
		entry["can_level_up"] = bool(entry.get("can_level_up", false))
		if category_id == "favorite" and not bool(entry["favorite"]):
			order += 1
			continue
		if category_id != "all" and category_id != "favorite" and str(entry["category"]) != category_id:
			order += 1
			continue
		entries.append(entry)
		order += 1
	for raw_entry in learned_entries:
		var entry: Dictionary = raw_entry.duplicate(true)
		entry["learn_order"] = int(entry.get("learn_order", order))
		entry["favorite"] = bool(favorites.get(str(entry.get("id", "")), entry.get("favorite", false)))
		if category_id == "favorite" and not bool(entry["favorite"]):
			continue
		if category_id != "all" and category_id != "favorite" and str(entry.get("category", "기타")) != category_id:
			continue
		entries.append(entry)
	return entries

func add_skill_entry(entry: Dictionary) -> void:
	learned_entries.append(entry.duplicate(true))
	changed.emit()

func toggle_favorite(skill_id: String) -> void:
	if skill_id.is_empty():
		return
	favorites[skill_id] = not bool(favorites.get(skill_id, false))
	changed.emit()

func request_level_up(skill_id: String) -> void:
	if skill_id.is_empty():
		return
	level_up_requested.emit(skill_id)
