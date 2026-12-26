class_name FieldNPCServices
extends Node

const UPGRADE_PRICE := 220
const UPGRADE_ATK := 3

var party: FieldParty
var dialog: FieldDialog
var hud: FieldHUD
var control: FieldControl

func setup(p_party: FieldParty, p_dialog: FieldDialog, p_hud: FieldHUD, p_control: FieldControl) -> void:
	party = p_party
	dialog = p_dialog
	hud = p_hud
	control = p_control

func open_npc(npc: FieldNPC) -> void:
	party.set_paused(true)
	if control != null:
		control.enabled = false
	match npc.npc_type:
		"elder":
			_dialog_elder(npc)
		"blacksmith":
			_dialog_blacksmith(npc)
		"shop":
			_dialog_potions(npc, "잡화상")
		"supply":
			_dialog_potions(npc, "야영지 상인")
		"inn":
			_dialog_inn(npc)
		"trainer":
			_dialog_trainer(npc)
		"guild":
			_dialog_guild(npc)
		"storage":
			_dialog_storage(npc)
		"hunter":
			_dialog_hunter(npc)
		"guard":
			_dialog_guard(npc)
		_:
			_dialog_resident(npc)


func _on_dialog_closed() -> void:
	party.set_paused(false)
	if control != null:
		control.enabled = true


func _title_of(npc: FieldNPC) -> String:
	return "%s  (%s)" % [npc.npc_name, npc.role]


# --- 대화만 하는 NPC ---
func _dialog_resident(npc: FieldNPC) -> void:
	dialog.open_menu(
		_title_of(npc),
		npc.random_line(),
		[{"label": "다른 이야기", "action": _dialog_resident.bind(npc)}]
	)


func _dialog_guard(npc: FieldNPC) -> void:
	dialog.open_menu(
		_title_of(npc),
		"이 앞은 사냥터라네. 몬스터를 우클릭하면 용병단이 알아서 달려들지.\n%s" % npc.random_line(),
		[{"label": "알겠습니다", "action": dialog.close}]
	)


func _dialog_hunter(npc: FieldNPC) -> void:
	var lines: PackedStringArray = PackedStringArray()
	for region in FieldData.REGIONS:
		if (region.get("monsters", []) as Array).is_empty():
			continue
		lines.append("· %s : %s" % [region["name"], region["hint"]])
	dialog.open_menu(
		_title_of(npc),
		"이 대륙의 사냥터 정보일세.\n\n%s" % "\n".join(lines),
		[{"label": "닫기", "action": dialog.close}]
	)


# --- 촌장: 의뢰 ---
func _dialog_elder(npc: FieldNPC) -> void:
	var quest := party.quest
	var text := ""
	if quest.is_empty():
		text = "지금은 특별한 의뢰가 없네."
	else:
		text = (
			"의뢰: %s %d마리 처치\n진행: %d / %d\n보상: %d G\n\n%s"
			% [
				quest.get("monster", ""),
				int(quest.get("required", 1)),
				int(quest.get("progress", 0)),
				int(quest.get("required", 1)),
				int(quest.get("reward", 0)),
				(
					"보상을 받아 가시게!"
					if party.quest_ready_to_claim()
					else "들개 언덕에서 들개를 잡아 오게."
				),
			]
		)

	var options: Array = []
	if party.quest_ready_to_claim():
		options.append({"label": "의뢰 보상 받기", "action": _claim_quest.bind(npc)})
	options.append({"label": "닫기", "action": dialog.close})
	dialog.open_menu(_title_of(npc), text, options)


func _claim_quest(npc: FieldNPC) -> void:
	var reward := party.claim_quest()
	if reward > 0:
		hud.toast("의뢰 보상 +%d G" % reward)
	_dialog_elder(npc)


# --- 대장장이: 무기 교체 / 강화 ---
func _dialog_blacksmith(npc: FieldNPC) -> void:
	var members := party.members()
	var lines: PackedStringArray = PackedStringArray()
	for member in members:
		lines.append("· %s : %s" % [member.unit_name, FieldRules.weapon_label(member.weapon)])
	var options: Array = []
	for i in range(members.size()):
		var member: FieldUnit = members[i]
		options.append(
			{
				"label": "무기 교체 — %s" % member.unit_name,
				"detail": "현재 %s" % FieldRules.weapon_label(member.weapon),
				"action": _dialog_weapons.bind(npc, i),
			}
		)
		options.append(
			{
				"label": "무기 강화 — %s (+atk %d)" % [member.unit_name, UPGRADE_ATK],
				"price": UPGRADE_PRICE,
				"disabled": party.gold < UPGRADE_PRICE,
				"action": _upgrade_weapon.bind(npc, i),
			}
		)
	dialog.open_menu(
		_title_of(npc),
		(
			"무기마다 공격력과 사거리가 다르다네. 근접 무기는 붙어야 하고, 활은 멀리서도 쏠 수 있지.\n\n%s"
			% "\n".join(lines)
		),
		options
	)


func _dialog_weapons(npc: FieldNPC, member_index: int) -> void:
	var members := party.members()
	if member_index >= members.size():
		_dialog_blacksmith(npc)
		return
	var member: FieldUnit = members[member_index]
	var category := str(member.weapon.get("category", ""))
	var stock := _weapon_stock(category)

	var options: Array = []
	if stock.is_empty():
		options.append({"label": "이 무기 종류는 취급하지 않는다네", "disabled": true})
	else:
		for item in stock:
			var item_dict: Dictionary = item
			var is_current := str(item_dict.get("id", "")) == str(member.weapon.get("id", ""))
			options.append(
				{
					"label": "%s — 공격 %d / 사거리 %d칸%s"
					% [
						item_dict.get("name", "무기"),
						int(item_dict.get("atk", 0)),
						int(item_dict.get("range", 1)),
						"  (장착 중)" if is_current else "",
					],
					"price": int(item_dict.get("price", 0)),
					"disabled": is_current or party.gold < int(item_dict.get("price", 0)),
					"action": _buy_weapon.bind(npc, member_index, item_dict),
				}
			)
	options.append({"label": "돌아가기", "action": _dialog_blacksmith.bind(npc)})

	dialog.open_menu(
		"%s — %s" % [member.unit_name, category],
		"보유 골드 %d G\n현재 무기: %s" % [party.gold, FieldRules.weapon_label(member.weapon)],
		options
	)


func _buy_weapon(npc: FieldNPC, member_index: int, item: Dictionary) -> void:
	var members := party.members()
	if member_index >= members.size():
		return
	var member: FieldUnit = members[member_index]
	if not party.spend_gold(int(item.get("price", 0))):
		_dialog_weapons(npc, member_index)
		return
	party.stored_weapons.append(
		{"weapon": member.weapon.duplicate(true), "member_index": member_index}
	)
	member.set_weapon(item)
	hud.log_line(
		"%s: %s 장착! (기본공격 %d / 사거리 %d칸)"
		% [
			member.unit_name,
			item.get("name", "무기"),
			member.attack_damage(),
			int(member.weapon.get("range", 1)),
		],
		"아이템"
	)
	hud.toast("%s 장착!" % item.get("name", "무기"))
	hud.refresh()
	_dialog_weapons(npc, member_index)


func _upgrade_weapon(npc: FieldNPC, member_index: int) -> void:
	var members := party.members()
	if member_index >= members.size():
		return
	var member: FieldUnit = members[member_index]
	if not party.spend_gold(UPGRADE_PRICE):
		_dialog_blacksmith(npc)
		return
	member.weapon["atk"] = int(member.weapon.get("atk", 1)) + UPGRADE_ATK
	hud.log_line(
		"%s의 %s 강화! (공격 %d)"
		% [member.unit_name, member.weapon.get("name", "무기"), int(member.weapon["atk"])],
		"아이템"
	)
	hud.refresh()
	_dialog_blacksmith(npc)


# --- 잡화상 / 야영지 상인: 물약 ---
func _dialog_potions(npc: FieldNPC, _shop_kind: String) -> void:
	var options: Array = []
	for potion in FieldData.POTIONS:
		var potion_dict: Dictionary = potion
		options.append(
			{
				"label": "%s — %s" % [potion_dict["name"], potion_dict["desc"]],
				"price": int(potion_dict["price"]),
				"disabled": party.gold < int(potion_dict["price"]),
				"action": _buy_potion.bind(npc, potion_dict),
			}
		)
	options.append({"label": "닫기", "action": dialog.close})
	dialog.open_menu(
		_title_of(npc),
		"보유 골드 %d G · 보유 물약 %d개\n회복 물약은 [R] 키로 사용하네." % [party.gold, party.potion_total()],
		options
	)


func _buy_potion(npc: FieldNPC, potion: Dictionary) -> void:
	if party.spend_gold(int(potion.get("price", 0))):
		party.add_potion(str(potion.get("id", "small")), 1)
	_dialog_potions(npc, "잡화상")


# --- 여관: 휴식 ---
func _dialog_inn(npc: FieldNPC) -> void:
	var members := party.members()
	var hurt := 0
	for member in members:
		if member.hp < member.max_hp or not member.alive:
			hurt += 1
	var options: Array = [
		{
			"label": "휴식하기 — 용병단 전원 완전 회복",
			"price": FieldData.INN_PRICE,
			"disabled": party.gold < FieldData.INN_PRICE,
			"action": _rest.bind(npc),
		},
		{"label": "닫기", "action": dialog.close},
	]
	dialog.open_menu(
		_title_of(npc),
		"따뜻한 방이 준비되어 있네. (%d G)\n보유 골드 %d G · 회복이 필요한 용병 %d명"
		% [FieldData.INN_PRICE, party.gold, hurt],
		options
	)


func _rest(npc: FieldNPC) -> void:
	if not party.spend_gold(FieldData.INN_PRICE):
		_dialog_inn(npc)
		return
	party.heal_all(1.0)
	hud.log_line("여관에서 푹 쉬었습니다. 용병단 전원 완전 회복!", "시스템")
	hud.toast("전원 회복!", Color("#a8e6b0"))
	_dialog_inn(npc)


# --- 훈련교관: 공격력 훈련 (스킬 교습 자리는 준비 중) ---
func _dialog_trainer(npc: FieldNPC) -> void:
	var members := party.members()
	var options: Array = []
	for i in range(members.size()):
		var member: FieldUnit = members[i]
		options.append(
			{
				"label": "공격 훈련 — %s (atk %d)" % [member.unit_name, member.atk],
				"price": FieldData.TRAIN_PRICE,
				"disabled": party.gold < FieldData.TRAIN_PRICE,
				"action": _train_member.bind(npc, i),
			}
		)
	options.append(
		{
			"label": "스킬 교습 — 준비 중",
			"disabled": true,
			"detail": "스킬은 CombatSkills(SKILLS) 에 등록하면 전투 중 [Q] 로 쓸 수 있습니다.",
		}
	)
	options.append({"label": "닫기", "action": dialog.close})
	dialog.open_menu(
		_title_of(npc),
		"몸으로 익히게. 훈련 한 번에 공격력이 +3 오른다네. (%d G)" % FieldData.TRAIN_PRICE,
		options
	)


func _train_member(npc: FieldNPC, member_index: int) -> void:
	var members := party.members()
	if member_index >= members.size():
		return
	if not party.spend_gold(FieldData.TRAIN_PRICE):
		_dialog_trainer(npc)
		return
	var member: FieldUnit = members[member_index]
	member.atk += 3
	hud.log_line("%s 공격 훈련 완료! (atk %d)" % [member.unit_name, member.atk], "시스템")
	hud.refresh()
	_dialog_trainer(npc)


# --- 용병길드: 영입 ---
func _dialog_guild(npc: FieldNPC) -> void:
	var members := party.members()
	var lines: PackedStringArray = PackedStringArray()
	for member in members:
		lines.append(
			"· %s Lv.%d (%s)" % [member.unit_name, member.level, FieldRules.weapon_label(member.weapon)]
		)
	var full := members.size() >= FieldData.MAX_PARTY
	var options: Array = [
		{
			"label": "새 용병 영입 (무작위 직업)",
			"price": FieldData.RECRUIT_PRICE,
			"disabled": full or party.gold < FieldData.RECRUIT_PRICE,
			"detail": (
				"용병단이 가득 찼습니다 (최대 %d명)" % FieldData.MAX_PARTY
				if full
				else "검사 · 창병 · 궁수 중 하나가 합류합니다"
			),
			"action": _recruit.bind(npc),
		},
		{"label": "닫기", "action": dialog.close},
	]
	dialog.open_menu(
		_title_of(npc),
		"용병단 (%d / %d)\n%s" % [members.size(), FieldData.MAX_PARTY, "\n".join(lines)],
		options
	)


func _recruit(npc: FieldNPC) -> void:
	if party.members().size() >= FieldData.MAX_PARTY:
		hud.log_line("용병단이 가득 찼습니다.", "시스템")
		_dialog_guild(npc)
		return
	if not party.spend_gold(FieldData.RECRUIT_PRICE):
		_dialog_guild(npc)
		return
	var job: String = ["검사", "창병", "궁수"].pick_random()
	var cfg := {
		"name": NameGenerator.create_random_name(),
		"job": job,
		"tex_key": {"검사": "hero", "창병": "lancer", "궁수": "archer"}[job],
		"level": 1,
		"exp": 0,
		"hp": 90,
		"max_hp": 90,
		"atk": 15,
		"weapon": _starter_weapon(job),
		"skills": [],
	}
	var member := party.recruit_member(cfg)
	hud.log_line(
		"%s (Lv.1 %s) 영입! 무기: %s" % [member.unit_name, job, member.weapon.get("name", "무기")],
		"시스템"
	)
	hud.toast("새 용병 영입: %s" % member.unit_name)
	hud.refresh()
	if control != null:
		control.select_all()
	if hud != null:
		hud.refresh()
	_dialog_guild(npc)


func _starter_weapon(job: String) -> Dictionary:
	match job:
		"검사":
			return (OneHandedSwordData.ITEMS[0] as Dictionary).duplicate(true)
		"창병":
			return (SpearData.ITEMS[0] as Dictionary).duplicate(true)
		"궁수":
			return (BowData.ITEMS[0] as Dictionary).duplicate(true)
	return {"name": "맨손", "category": "fist", "atk": 5, "range": 1}


# --- 장비 보관: 이전 무기 되찾기 ---
func _dialog_storage(npc: FieldNPC) -> void:
	var options: Array = []
	for i in range(party.stored_weapons.size()):
		var entry: Dictionary = party.stored_weapons[i]
		var weapon: Dictionary = entry.get("weapon", {})
		options.append(
			{
				"label": "장착 — %s (%s)" % [weapon.get("name", "무기"), FieldRules.weapon_label(weapon)],
				"action": _equip_stored.bind(npc, i),
			}
		)
	if options.is_empty():
		options.append({"label": "보관된 무기가 없습니다", "disabled": true})
	options.append({"label": "닫기", "action": dialog.close})
	dialog.open_menu(
		_title_of(npc),
		"맡겨 둔 장비 %d점.\n무기를 바꾸면 이전 무기가 여기에 보관된다네." % party.stored_weapons.size(),
		options
	)


func _equip_stored(npc: FieldNPC, index: int) -> void:
	if index < 0 or index >= party.stored_weapons.size():
		_dialog_storage(npc)
		return
	var entry: Dictionary = party.stored_weapons[index]
	var weapon: Dictionary = entry.get("weapon", {})
	var members := party.members()
	if members.is_empty():
		return
	var member_index := clampi(int(entry.get("member_index", 0)), 0, members.size() - 1)
	var member: FieldUnit = members[member_index]
	party.stored_weapons.append(
		{"weapon": member.weapon.duplicate(true), "member_index": member_index}
	)
	party.stored_weapons.remove_at(index)
	member.set_weapon(weapon)
	hud.log_line("%s: %s 로 교체했습니다." % [member.unit_name, weapon.get("name", "무기")], "아이템")
	hud.refresh()
	_dialog_storage(npc)


# --- 무기 데이터 조회 ---
func _weapon_stock(category: String) -> Array:
	match category:
		"one-handed sword":
			return OneHandedSwordData.ITEMS
		"two-handed sword":
			return TwoHandedSwordData.ITEMS
		"spear":
			return SpearData.ITEMS
		"bow":
			return BowData.ITEMS
		"crossbow":
			return CrossbowData.ITEMS
		"axe":
			return AxeData.ITEMS
		"mace":
			return MaceData.ITEMS
		"dagger":
			return DaggerData.ITEMS
		"sickle":
			return SickleData.ITEMS
		"claw":
			return ClawData.ITEMS
		"gauntlet":
			return GauntletData.ITEMS
		"staff":
			return StaffData.ITEMS
	return []
