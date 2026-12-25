class_name FieldMapExpansion
extends RefCounted

# Reserved helper for consistent map scaling if layout expansion is enabled.
const SCALE: int = 2

func scale_region_rect(rect: Rect2i) -> Rect2i:
	return Rect2i(rect.position * SCALE, rect.size * SCALE)

func scale_natural_rect(operation: Dictionary) -> Rect2i:
	return Rect2i(Vector2i(int(operation["x"]), int(operation["y"])) * SCALE, Vector2i(int(operation["w"]), int(operation["h"])) * SCALE)
