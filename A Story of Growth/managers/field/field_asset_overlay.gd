class_name FieldAssetOverlay
extends Node2D

func setup() -> void:
	var paths: Array[String] = ["res://Ai tile set/2.png", "res://Ai tile set/1_10.png", "res://Ai deco/aideco.png", "res://Ai deco/aideco2.png"]
	for index in range(paths.size()):
		var asset_path: String = paths[index]
		if not ResourceLoader.exists(asset_path):
			continue
		var texture: Texture2D = load(asset_path) as Texture2D
		if texture == null:
			continue
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.position = Vector2(1800.0 + float(index) * 250.0, 400.0 + float(index % 2) * 500.0)
		sprite.z_index = 3
		add_child(sprite)
