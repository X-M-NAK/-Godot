extends Node2D

const FIELD_SCENE: PackedScene = preload("res://A Story of Growth/scenes/world/grassland_field.tscn")


func _ready() -> void:
	var field: Node2D = FIELD_SCENE.instantiate() as Node2D
	field.name = "GrasslandField"
	add_child(field)

