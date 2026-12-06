class_name MapBounds
extends  RefCounted

const DEFAULT_MARGIN: float = 32.0

var rect: Rect2 = Rect2()

func has_area() -> bool:
	return rect.has_area()

func calculate(ground: TileMapLayer) -> void:
	rect = Rect2()
	if ground == null or ground.tile_set == null:
		return
	var used_rect: Rect2i = ground.get_used_rect()
	var tile_size: Vector2i = ground.tile_set.tile_size
	rect.position = Vector2(used_rect.position * tile_size) * ground.scale + ground.global_position
	rect.size = Vector2(used_rect.size * tile_size) * ground.scale

func get_random_position(margin: float = DEFAULT_MARGIN) -> Vector2:
	if not has_area():
		return Vector2.ZERO
	var center: Vector2 = rect.get_center()
	var min_x: float = minf(rect.position.x + margin, center.x)
	var max_x: float = maxf(rect.end.x - margin, center.x)
	var min_y: float = minf(rect.position.y + margin, center.y)
	var max_y: float = maxf(rect.end.y - margin, center.y)
	return Vector2(randf_range(min_x, max_x), randf_range(min_y, max_y))

func clamp_position(pos: Vector2, radius: float) -> Vector2:
	if not has_area():
		return pos
	var center: Vector2 = rect.get_center()
	var min_x: float = minf(rect.position.x + radius, center.x)
	var max_x: float = maxf(rect.end.x - radius, center.x)
	var min_y: float = minf(rect.position.y + radius, center.y)
	var max_y: float = maxf(rect.end.y - radius, center.y)
	return Vector2(clampf(pos.x, min_x, max_x), clampf(pos.y, min_y, max_y))
