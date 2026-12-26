class_name FieldCombatEffects
extends RefCounted

var effect_layer: Node2D
var tween_owner: Node

func setup(p_effect_layer: Node2D, p_tween_owner: Node) -> void:
	effect_layer = p_effect_layer
	tween_owner = p_tween_owner

func show_attack(attacker: FieldUnit, defender: FieldUnit) -> void:
	if effect_layer == null:
		return
	var from: Vector2 = attacker.position + Vector2(0.0, -26.0)
	var to: Vector2 = defender.position + Vector2(0.0, -26.0)
	var effect: Line2D = Line2D.new()
	if attacker.is_ranged():
		effect.width = 3.0
		effect.default_color = Color("#f5e6ab")
		effect.points = PackedVector2Array([from, to])
		effect_layer.add_child(effect)
		var tween: Tween = tween_owner.create_tween()
		tween.tween_property(effect, "modulate:a", 0.0, 0.3)
		tween.tween_callback(effect.queue_free)
	else:
		var direction: Vector2 = (to - from).normalized()
		var side: Vector2 = Vector2(-direction.y, direction.x)
		effect.width = 4.0
		effect.default_color = Color("#ffeab4")
		effect.points = PackedVector2Array([to - side * 24.0, to, to + side * 24.0])
		effect_layer.add_child(effect)
		var tween: Tween = tween_owner.create_tween()
		tween.tween_property(effect, "modulate:a", 0.0, 0.22)
		tween.tween_callback(effect.queue_free)

func show_damage_number(unit: FieldUnit, damage: int) -> void:
	if effect_layer == null:
		return
	var label: Label = Label.new()
	label.text = "-%d" % damage
	label.position = unit.position + Vector2(-24.0, -78.0)
	label.size = Vector2(48.0, 20.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color("#ffd45e") if unit.side == "enemy" else Color("#ff8f7a"))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	effect_layer.add_child(label)
	var tween: Tween = tween_owner.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 28.0, 0.6)
	tween.tween_property(label, "modulate:a", 0.0, 0.6)
	tween.chain().tween_callback(label.queue_free)
