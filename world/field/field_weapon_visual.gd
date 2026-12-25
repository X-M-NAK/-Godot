class_name FieldWeaponVisual
extends Node2D

var category: String = "one-handed sword"
var weapon_name: String = ""
var idle_phase: float = 0.0


func setup(p_weapon: Dictionary) -> void:
	category = str(p_weapon.get("category", "one-handed sword"))
	weapon_name = str(p_weapon.get("name", "무기"))
	queue_redraw()


func _process(delta: float) -> void:
	idle_phase += delta
	var sway: float = 0.025 * sin(idle_phase * 1.8)
	if category == "bow":
		sway *= 1.8
	rotation = sway


func _draw() -> void:
	var steel: Color = Color("#d9e4e8")
	var edge: Color = Color("#596875")
	var wood: Color = Color("#805536")
	var gold: Color = Color("#e2bd62")
	var dark: Color = Color("#342b2b")
	match category:
		"one-handed sword", "two-handed sword", "sword":
			draw_line(Vector2(0, 2), Vector2(0, -27), edge, 5.0)
			draw_line(Vector2(0, 0), Vector2(0, -27), steel, 2.0)
			draw_line(Vector2(-7, 1), Vector2(7, 1), gold, 3.0)
			draw_line(Vector2(0, 1), Vector2(0, 7), wood, 3.0)
		"spear":
			draw_line(Vector2(0, 12), Vector2(0, -36), wood, 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -45), Vector2(-5, -33), Vector2(0, -35), Vector2(5, -33)]), steel)
			draw_line(Vector2(-3, -34), Vector2(0, -44), Color.WHITE, 1.0)
		"axe":
			draw_line(Vector2(0, 8), Vector2(0, -24), wood, 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-2, -23), Vector2(1, -30), Vector2(11, -28), Vector2(8, -18), Vector2(2, -17)]), steel)
			draw_line(Vector2(7, -27), Vector2(10, -27), Color.WHITE, 1.0)
		"bow":
			draw_line(Vector2(-7, -26), Vector2(-13, -16), wood, 3.0)
			draw_line(Vector2(-13, -16), Vector2(-10, -4), wood, 3.0)
			draw_line(Vector2(-10, -4), Vector2(-4, 4), wood, 3.0)
			draw_line(Vector2(-7, -26), Vector2(-4, 4), Color("#e8d7ae"), 1.0)
			draw_line(Vector2(1, -13), Vector2(1, -34), steel, 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(1, -39), Vector2(-2, -32), Vector2(4, -32)]), steel)
		"dagger":
			draw_line(Vector2(0, 5), Vector2(0, -17), wood, 4.0)
			draw_line(Vector2(-5, -12), Vector2(5, -12), gold, 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-2, -13), Vector2(0, -30), Vector2(3, -13)]), steel)
		"staff":
			draw_line(Vector2(0, 9), Vector2(0, -37), wood, 4.0)
			draw_line(Vector2(-4, -37), Vector2(4, -37), gold, 3.0)
			draw_circle(Vector2(0, -43), 5.0, Color("#74d8e8"))
			draw_circle(Vector2(0, -43), 2.0, Color("#e9ffff"))
		"sickle":
			draw_line(Vector2(0, 8), Vector2(0, -19), wood, 4.0)
			draw_line(Vector2(0, -18), Vector2(8, -29), steel, 3.0)
			draw_line(Vector2(8, -29), Vector2(17, -31), steel, 3.0)
			draw_line(Vector2(17, -31), Vector2(12, -22), steel, 3.0)
		"whip":
			draw_line(Vector2(0, 6), Vector2(0, -10), wood, 4.0)
			draw_line(Vector2(0, -10), Vector2(8, -18), dark, 2.5)
			draw_line(Vector2(8, -18), Vector2(18, -16), dark, 2.0)
			draw_line(Vector2(18, -16), Vector2(25, -28), dark, 1.5)
		_:
			draw_line(Vector2(0, 4), Vector2(0, -25), steel, 3.0)
			draw_line(Vector2(-5, 0), Vector2(5, 0), gold, 2.0)
