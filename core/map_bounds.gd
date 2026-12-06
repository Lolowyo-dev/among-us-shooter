class_name MapBounds
extends  RefCounted

const DEFAULT_MARGIN: float = 32.0
const DEFAULT_SPAWN_ATTEMPTS: int = 10

var rect: Rect2 = Rect2()
var walls_layer: TileMapLayer = null

func has_area() -> bool:
	return rect.has_area()

func calculate(ground: TileMapLayer, walls: TileMapLayer = null) -> void:
	rect = Rect2()
	walls_layer = walls
	if ground == null or ground.tile_set == null:
		return
	var used_rect: Rect2i = ground.get_used_rect()
	var tile_size: Vector2i = ground.tile_set.tile_size
	rect.position = Vector2(used_rect.position * tile_size) * ground.scale + ground.global_position
	rect.size = Vector2(used_rect.size * tile_size) * ground.scale

func is_position_free_of_walls(pos: Vector2) -> bool:
	if walls_layer == null:
		return true
	var cell: Vector2i = walls_layer.local_to_map(walls_layer.to_local(pos))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var tile_data: TileData = walls_layer.get_cell_tile_data(cell + Vector2i(dx, dy))
			if tile_data != null and tile_data.get_collision_polygons_count(0) > 0:
				return false
	return true

func get_safe_random_position(
	margin: float = DEFAULT_MARGIN,
	avoid_target: Node2D = null,
	min_target_dist: float = 0.0,
	avoid_nodes: Array[Node] = [],
	min_node_spacing: float = 0.0,
	max_attempts: int = DEFAULT_SPAWN_ATTEMPTS
) -> Vector2:
	var best_pos: Vector2 = get_random_position(margin)
	var best_target_dist: float = -1.0

	for _attempt in max_attempts:
		var candidate: Vector2 = get_random_position(margin)
		if not is_position_free_of_walls(candidate):
			continue
		var target_dist: float = candidate.distance_to(avoid_target.global_position) if avoid_target != null else min_target_dist
		if target_dist > best_target_dist:
			best_target_dist = target_dist
			best_pos = candidate

		if target_dist >= min_target_dist and not _is_near_any_node(candidate, avoid_nodes, min_node_spacing):
			return candidate

	return best_pos

func _is_near_any_node(pos: Vector2, nodes: Array[Node], min_spacing: float) -> bool:
	if min_spacing <= 0.0:
		return false
	for node in nodes:
		if node is Node2D and pos.distance_to(node.global_position) < min_spacing:
			return true
	return false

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
