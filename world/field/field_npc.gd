class_name FieldNPC
extends Node2D

# ============================================================
#  마을 · 야영지 NPC
#  - 마을 광장과 사냥터 곳곳에 밀집해 분포한다
#  - 가까이 가면 [E] 표시가 뜨고, E 또는 클릭으로 대화/상점이 열린다
#  - 기능 NPC(상점·대장장이 등)는 금색, 주민은 연두색으로 표시된다
# ============================================================

const INTERACT_RANGE := 100.0
const LABEL_RANGE := 320.0 # 카메라가 이 거리 안에 있을 때만 이름표를 보여준다

const FUNCTIONAL_TYPES := [
	"elder",
	"blacksmith",
	"shop",
	"inn",
	"trainer",
	"guild",
	"storage",
	"supply",
	"hunter",
]

var npc_type := "resident"
var npc_name := ""
var role := ""
var lines: Array = []
var cell := Vector2i.ZERO

var _sprite: Sprite2D
var _label: Label
var _mark: Label
var _prompt: Label


func is_functional() -> bool:
	return FUNCTIONAL_TYPES.has(npc_type)


# 넓은 대륙에서는 주민이 백여 명이므로 카메라 근처의 이름표만 켠다
func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null or _label == null:
		return
	var near := camera.global_position.distance_to(position) < LABEL_RANGE
	_label.visible = near
	if _mark != null:
		_mark.visible = near


func setup(cfg: Dictionary, p_cell: Vector2i, texture: Texture2D) -> void:
	npc_type = str(cfg.get("type", "resident"))
	npc_name = str(cfg.get("name", "주민"))
	role = str(cfg.get("role", "주민"))
	lines = cfg.get("lines", [])
	cell = p_cell
	position = FieldData.cell_to_world(p_cell)

	var shadow := Polygon2D.new()
	var shadow_points := PackedVector2Array()
	for point_index in range(18):
		var angle := TAU * float(point_index) / 18.0
		shadow_points.append(Vector2(cos(angle) * 14.0, sin(angle) * 5.0) + Vector2(0.0, -2.0))
	shadow.polygon = shadow_points
	shadow.color = Color(0.035, 0.045, 0.03, 0.32)
	shadow.z_index = -1
	add_child(shadow)

	_sprite = Sprite2D.new()
	_sprite.texture = texture
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = Vector2(0.0, -28.0)
	add_child(_sprite)

	_label = Label.new()
	_label.text = "%s\n(%s)" % [npc_name, role]
	_label.position = Vector2(-64.0, -100.0)
	_label.size = Vector2(128.0, 32.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override(
		"font_color", Color("#ffdf8a") if is_functional() else Color("#c9f2b8")
	)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_label)

	# 기능 NPC 는 눈에 띄게 표식
	if is_functional():
		_mark = Label.new()
		_mark.text = "◆"
		_mark.position = Vector2(-8.0, -128.0)
		_mark.size = Vector2(16.0, 20.0)
		_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_mark.add_theme_font_size_override("font_size", 14)
		_mark.add_theme_color_override("font_color", Color("#ffd25e"))
		add_child(_mark)

	_prompt = Label.new()
	_prompt.text = "[E] 대화"
	_prompt.position = Vector2(-40.0, -82.0)
	_prompt.size = Vector2(80.0, 18.0)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 12)
	_prompt.add_theme_color_override("font_color", Color("#ffffff"))
	_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_prompt.add_theme_constant_override("shadow_offset_x", 1)
	_prompt.add_theme_constant_override("shadow_offset_y", 1)
	_prompt.visible = false
	add_child(_prompt)


func set_prompt_visible(value: bool) -> void:
	if _prompt != null:
		_prompt.visible = value


func is_near(point: Vector2) -> bool:
	return position.distance_to(point) <= INTERACT_RANGE


func random_line() -> String:
	if lines.is_empty():
		return "안녕하신가, 용병님."
	return str(lines[randi() % lines.size()])
