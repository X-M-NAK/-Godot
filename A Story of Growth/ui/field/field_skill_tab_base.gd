class_name FieldSkillTabBase
extends VBoxContainer

const SKILL_CATALOG_SCRIPT = preload("res://A Story of Growth/ui/field/field_skill_catalog.gd")

var field: FieldWindows
var category_id: String = "all"
var sort_mode: String = "level"
var list_root: VBoxContainer
var catalog: FieldSkillCatalog
var sort_button: MenuButton

func setup(p_field: FieldWindows, p_category: String) -> void:
	field = p_field
	category_id = p_category

func _ready() -> void:
	var toolbar: HBoxContainer = HBoxContainer.new()
	var heading: Label = field._label(_tab_heading())
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(heading)
	sort_button = MenuButton.new()
	sort_button.text = "정렬"
	sort_button.tooltip_text = "스킬 정렬 기준"
	var popup: PopupMenu = sort_button.get_popup()
	popup.add_item("스킬 Lv순", 0)
	popup.add_item("습득순", 1)
	popup.add_item("가나다순", 2)
	popup.id_pressed.connect(_on_sort_selected)
	toolbar.add_child(sort_button)
	add_child(toolbar)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list_root = VBoxContainer.new()
	list_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list_root)
	catalog = SKILL_CATALOG_SCRIPT.new()
	catalog.setup(field, category_id)
	add_child(catalog)
	catalog.changed.connect(refresh)
	refresh()

func _tab_heading() -> String:
	match category_id:
		"all":
			return "습득 스킬 전체"
		"favorite":
			return "즐겨찾기 스킬"
		_:
			return "%s 스킬" % category_id

func _on_sort_selected(id: int) -> void:
	sort_mode = ["level", "learned", "name"][clampi(id, 0, 2)]
	refresh()

func _on_favorite_pressed(skill_id: String) -> void:
	catalog.toggle_favorite(skill_id)
	if category_id == "favorite":
		refresh()
	else:
		refresh()

func refresh() -> void:
	if list_root == null or catalog == null:
		return
	for child in list_root.get_children():
		child.queue_free()
	var skills: Array[Dictionary] = catalog.get_entries()
	skills.sort_custom(_sort_entries)
	if skills.is_empty():
		list_root.add_child(field._label("습득한 스킬이 없습니다."))
		return
	for skill in skills:
		list_root.add_child(_make_skill_row(skill))

func _sort_entries(a: Dictionary, b: Dictionary) -> bool:
	match sort_mode:
		"learned":
			return int(a.get("learn_order", 0)) < int(b.get("learn_order", 0))
		"name":
			return str(a.get("name", "")).naturalcasecmp_to(str(b.get("name", ""))) < 0
		_:
			var a_level: int = int(a.get("level", 1))
			var b_level: int = int(b.get("level", 1))
			return a_level > b_level if a_level != b_level else int(a.get("learn_order", 0)) < int(b.get("learn_order", 0))

func _make_skill_row(skill: Dictionary) -> Control:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 140)
	var body: VBoxContainer = VBoxContainer.new()
	card.add_child(body)
	var main_row: HBoxContainer = HBoxContainer.new()
	body.add_child(main_row)
	var image_slot: TextureRect = TextureRect.new()
	image_slot.custom_minimum_size = Vector2(64, 64)
	image_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var icon: Variant = skill.get("icon", null)
	if icon is Texture2D:
		image_slot.texture = icon as Texture2D
	else:
		image_slot.texture = _placeholder_texture()
	main_row.add_child(image_slot)
	var title_column: VBoxContainer = VBoxContainer.new()
	title_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(field._label(str(skill.get("name", "미등록 스킬"))))
	title_row.add_child(field._label("Lv.%d" % int(skill.get("level", 1))))
	var category_icon: Label = field._label(str(skill.get("small_icon", "✦")))
	category_icon.tooltip_text = str(skill.get("category", "스킬 종류"))
	title_row.add_child(category_icon)
	var favorite: Button = Button.new()
	favorite.text = "★" if bool(skill.get("favorite", false)) else "☆"
	favorite.tooltip_text = "즐겨찾기 등록/해제"
	favorite.pressed.connect(_on_favorite_pressed.bind(str(skill.get("id", ""))))
	title_row.add_child(favorite)
	var level_up: Button = Button.new()
	level_up.text = "Lv+"
	level_up.tooltip_text = "스킬 레벨 업"
	level_up.disabled = not bool(skill.get("can_level_up", false))
	level_up.pressed.connect(catalog.request_level_up.bind(str(skill.get("id", ""))))
	title_row.add_child(level_up)
	title_column.add_child(title_row)
	var effects: Label = field._label("효과: %s" % str(skill.get("effect", "효과 정보 없음")))
	title_column.add_child(effects)
	main_row.add_child(title_column)
	body.add_child(field._label("설명: %s" % str(skill.get("desc", "설명 미등록"))))
	return card

func _placeholder_texture() -> Texture2D:
	var image: Image = Image.create(48, 48, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.23, 0.35, 0.30, 1.0))
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	return texture
