class_name UIManager
extends CanvasLayer

# 외부(node_2d.gd)에서 연결할 데이터 및 콜백
var party_list: Array = []
var shared_inventory: Array = []
var char_textures: Dictionary = { }
var selected_idx: int = 0
var active_tab: String = "STATUS"

# 주요 UI 노드 참조
var party_vbox: VBoxContainer
var char_window: Panel
var char_title_lbl: Label
var char_dot_rect: TextureRect
var tab_btns: Dictionary = { }
var tab_views: Dictionary = { }
var status_lbl: Label
var equip_lbl: Label
var skill_lbl: Label
var inv_window: Panel
var inv_list_lbl: Label


func _ready():
	_build_left_party_slots()
	_build_center_character_window()
	_build_right_inventory_window()


# 1. [좌측] 거상 스타일 세로 용병 초상화 슬롯 목록
func _build_left_party_slots():
	var panel = Panel.new()
	panel.position = Vector2(16, 60)
	panel.size = Vector2(96, 540)
	add_child(panel)

	var scroll = ScrollContainer.new()
	scroll.position = Vector2(4, 4)
	scroll.size = Vector2(88, 532)
	panel.add_child(scroll)

	party_vbox = VBoxContainer.new()
	party_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(party_vbox)


# 2. [중앙] Character OOO 통합 창 (상단 브라우저 탭 + 단축버튼 + 전신 도트 + 탭별 내용)
func _build_center_character_window():
	char_window = Panel.new()
	char_window.position = Vector2(124, 60)
	char_window.size = Vector2(460, 440)
	char_window.visible = false
	add_child(char_window)

	# 상단 헤더 영역 (좌측 상단: Character OOO / 우측: 닫기 버튼)
	char_title_lbl = Label.new()
	char_title_lbl.text = "Character OOO"
	char_title_lbl.position = Vector2(14, 10)
	char_title_lbl.add_theme_font_size_override("font_size", 17)
	char_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	char_window.add_child(char_title_lbl)

	var close_btn = Button.new()
	close_btn.text = "X"
	close_btn.position = Vector2(422, 8)
	close_btn.size = Vector2(28, 26)
	close_btn.pressed.connect(
		func():
			char_window.visible = false,
	)
	char_window.add_child(close_btn)

	# 인터넷 탭 줄 (STATUS / EQUIPMENT / SKILLS) + 단축 버튼 영역
	var tab_bar = HBoxContainer.new()
	tab_bar.position = Vector2(12, 42)
	tab_bar.size = Vector2(436, 32)
	tab_bar.add_theme_constant_override("separation", 4)
	char_window.add_child(tab_bar)

	for tab_name in ["STATUS", "EQUIPMENT", "SKILLS"]:
		var t_btn = Button.new()
		t_btn.text = tab_name
		t_btn.custom_minimum_size = Vector2(96, 30)
		t_btn.pressed.connect(
			func():
				switch_char_tab(tab_name),
		)
		tab_bar.add_child(t_btn)
		tab_btns[tab_name] = t_btn

	# 그림판 상단 빗금 칸: 우측 창(INVENTORY 등)을 여는 단축 버튼들
	var inv_shortcut_btn = Button.new()
	inv_shortcut_btn.text = "INV (I)"
	inv_shortcut_btn.custom_minimum_size = Vector2(68, 30)
	inv_shortcut_btn.pressed.connect(toggle_inventory)
	tab_bar.add_child(inv_shortcut_btn)

	# 구분선
	var line = ColorRect.new()
	line.position = Vector2(12, 76)
	line.size = Vector2(436, 2)
	line.color = Color(0.5, 0.55, 0.65, 0.6)
	char_window.add_child(line)

	# [본문 좌측] 캐릭터 기본 전신 도트 이미지 액자
	var portrait_frame = Panel.new()
	portrait_frame.position = Vector2(14, 88)
	portrait_frame.size = Vector2(160, 230)
	char_window.add_child(portrait_frame)

	char_dot_rect = TextureRect.new()
	char_dot_rect.position = Vector2(16, 20)
	char_dot_rect.size = Vector2(128, 180)
	char_dot_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	char_dot_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_frame.add_child(char_dot_rect)

	var dot_caption = Label.new()
	dot_caption.text = "[ 전신 도트 ]"
	dot_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dot_caption.position = Vector2(0, 204)
	dot_caption.size = Vector2(160, 20)
	dot_caption.add_theme_font_size_override("font_size", 11)
	portrait_frame.add_child(dot_caption)

	# [본문 우측] 탭별 전환 컨테이너 (그림판의 작은 네모 칸들 영역)
	var content_area = Panel.new()
	content_area.position = Vector2(184, 88)
	content_area.size = Vector2(262, 336)
	char_window.add_child(content_area)

	# 탭 1: STATUS 화면
	var v_status = VBoxContainer.new()
	v_status.position = Vector2(12, 12)
	v_status.size = Vector2(238, 312)
	content_area.add_child(v_status)
	status_lbl = Label.new()
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	v_status.add_child(status_lbl)
	tab_views["STATUS"] = v_status

	# 탭 2: EQUIPMENT 화면
	var v_equip = VBoxContainer.new()
	v_equip.position = Vector2(12, 12)
	v_equip.size = Vector2(238, 312)
	v_equip.visible = false
	content_area.add_child(v_equip)
	equip_lbl = Label.new()
	equip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	v_equip.add_child(equip_lbl)
	tab_views["EQUIPMENT"] = v_equip

	# 탭 3: SKILLS 화면
	var v_skill = VBoxContainer.new()
	v_skill.position = Vector2(12, 12)
	v_skill.size = Vector2(238, 312)
	v_skill.visible = false
	content_area.add_child(v_skill)
	skill_lbl = Label.new()
	skill_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	v_skill.add_child(skill_lbl)
	tab_views["SKILLS"] = v_skill


# 3. [우측] 아이템 가방 창 (그림판의 원이 그려진 우측 네모 박스 위치)
func _build_right_inventory_window():
	inv_window = Panel.new()
	inv_window.position = Vector2(598, 60)
	inv_window.size = Vector2(320, 440)
	inv_window.visible = false
	add_child(inv_window)

	var title = Label.new()
	title.text = "INVENTORY"
	title.position = Vector2(14, 10)
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(0.65, 0.95, 1.0))
	inv_window.add_child(title)

	var close_btn = Button.new()
	close_btn.text = "X"
	close_btn.position = Vector2(282, 8)
	close_btn.size = Vector2(28, 26)
	close_btn.pressed.connect(
		func():
			inv_window.visible = false,
	)
	inv_window.add_child(close_btn)

	inv_list_lbl = Label.new()
	inv_list_lbl.position = Vector2(14, 48)
	inv_list_lbl.size = Vector2(292, 376)
	inv_list_lbl.text = "(보유 아이템 없음)"
	inv_list_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	inv_window.add_child(inv_list_lbl)

# --- 외부 호출 및 상태 갱신 함수들 ---


# 좌측 용병 초상화 슬롯 다시 그리기
func refresh_party_slots(party: Array, textures: Dictionary):
	party_list = party
	char_textures = textures
	for child in party_vbox.get_children():
		child.queue_free()

	for i in range(party_list.size()):
		var member = party_list[i]
		var slot_btn = Button.new()
		slot_btn.custom_minimum_size = Vector2(84, 72)

		var vbox = VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.position = Vector2(4, 4)
		vbox.size = Vector2(76, 64)
		slot_btn.add_child(vbox)

		var icon = TextureRect.new()
		icon.custom_minimum_size = Vector2(76, 40)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = char_textures.get(member.get("tex_key", "hero"))
		vbox.add_child(icon)

		var name_lbl = Label.new()
		name_lbl.text = member.get("name", "용병")
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 11)
		vbox.add_child(name_lbl)

		var idx = i
		slot_btn.pressed.connect(
			func():
				on_portrait_clicked(idx),
		)
		party_vbox.add_child(slot_btn)


# 좌측 초상화 클릭 시 -> 해당 캐릭터 창 열기 + 기본 STATUS 탭 활성화
func on_portrait_clicked(index: int):
	selected_idx = index
	char_window.visible = true
	switch_char_tab("STATUS")
	refresh_character_window()


# 탭 전환 (STATUS / EQUIPMENT / SKILLS)
func switch_char_tab(tab_name: String):
	active_tab = tab_name
	for key in tab_views.keys():
		tab_views[key].visible = (key == tab_name)
		tab_btns[key].modulate = Color(1.0, 0.9, 0.5) if key == tab_name else Color(0.8, 0.8, 0.8)


# 선택된 캐릭터 정보 및 도트 전신 이미지 갱신
func refresh_character_window():
	if selected_idx < 0 or selected_idx >= party_list.size():
		return
	var c = party_list[selected_idx]

	# 좌측 상단 타이틀: Character OOO
	char_title_lbl.text = "Character " + str(c.get("name", "OOO"))

	# 좌측 전신 도트 이미지
	char_dot_rect.texture = char_textures.get(c.get("tex_key", "hero"))

	# STATUS 내용
	status_lbl.text = (
		"직업: %s | Lv.%d\n" % [c.get("job", "용병"), c.get("level", 1)]
		+ "종족: %s (%s)\n" % [c.get("base_race", "인간"), c.get("element", "무")]
		+ "HP: %d / MP: %d\n\n" % [c.get("hp", 100), c.get("mp", 50)] + "[ 기본 능력치 ]\n"
		+ "힘(STR): %d\n민첩(AGI): %d\n체력(VIT): %d\n특수(SPEC): %d"
		% [c.get("str", 10), c.get("agi", 10), c.get("vit", 10), c.get("spec_stat", 10)]
	)

	# EQUIPMENT 내용
	var eq = c.get("equipped", { "무기": "맨손", "방어구": "없음", "장신구": "없음" })
	equip_lbl.text = (
		"[ 장착 중인 장비 ]\n\n" + "• 무기: %s\n" % eq.get("무기", "맨손")
		+ "• 방어구: %s\n" % eq.get("방어구", "없음") + "• 장신구: %s" % eq.get("장신구", "없음")
	)

	# SKILLS 내용
	skill_lbl.text = (
		"[ 보유 패시브 ]\n" + "• %s : %s\n\n" % [c.get("passive_name", "없음"), c.get("passive_desc", "-")]
		+ "[ 액티브 스킬 ]\n" + "• 전투 시 단축키(Q) 발동 가능"
	)


# 우측 INVENTORY 창 토글 (단축키 I 또는 상단 버튼 연결용)
func toggle_inventory():
	inv_window.visible = not inv_window.visible
