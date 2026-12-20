extends RefCounted
class_name LAGTargetSelector

const TILE_SIZE := 32.0
const MAX_TARGET_DISTANCE := 18.0 * TILE_SIZE

static func select_at(point: Vector2, player: Node2D, enemies: Array, dungeon: LAGDungeonFloor) -> DungeonEnemy:
	var best: DungeonEnemy
	var best_distance := INF
	for value in enemies:
		if not value is DungeonEnemy: continue
		var enemy := value as DungeonEnemy
		if not is_visible_target(enemy, player, dungeon): continue
		if player.global_position.distance_to(enemy.global_position) > MAX_TARGET_DISTANCE: continue
		var tap_distance := point.distance_to(enemy.global_position)
		# Keep touch forgiving while staying within the rendered creature silhouette;
		# the old fixed 58 px radius made nearby empty floor taps select enemies.
		var tap_tolerance := maxf(18.0, enemy.target_radius + 8.0)
		if tap_distance > tap_tolerance: continue
		if tap_distance < best_distance:
			best = enemy
			best_distance = tap_distance
	return best

static func is_visible_target(enemy: DungeonEnemy, player: Node2D, dungeon: LAGDungeonFloor) -> bool:
	if not is_instance_valid(enemy) or enemy.dead or not enemy.visible: return false
	var viewport_point := enemy.get_viewport().get_canvas_transform() * enemy.global_position
	var transform := enemy.get_viewport().get_canvas_transform()
	var rendered_radius := maxf(12.0,transform.basis_xform(Vector2(enemy.target_radius,0.0)).length())
	if not enemy.get_viewport().get_visible_rect().grow(rendered_radius).has_point(viewport_point): return false
	return dungeon.has_line_of_sight(dungeon.to_local(player.global_position), dungeon.to_local(enemy.global_position))

static func select_best_attack_target(player: Node2D, enemies: Array, weapon_profile: Dictionary, navigation: LAGPlayerNavigation, dungeon: LAGDungeonFloor) -> DungeonEnemy:
	if not is_instance_valid(player) or not is_instance_valid(dungeon): return null
	var candidates: Array[Dictionary] = []
	for value in enemies:
		if not value is DungeonEnemy: continue
		var enemy := value as DungeonEnemy
		if not is_visible_target(enemy, player, dungeon): continue
		var delta := (enemy.global_position - player.global_position).abs()
		var chebyshev_tiles := maxf(delta.x, delta.y) / float(dungeon.TILE)
		if chebyshev_tiles > MAX_TARGET_DISTANCE / float(dungeon.TILE): continue
		var ranged := str(weapon_profile.get("kind", "")) in ["bow", "focus"]
		if ranged and not can_attack(player.global_position,enemy,weapon_profile,dungeon): continue
		var route_steps := 0
		if not can_attack(player.global_position, enemy, weapon_profile, dungeon):
			var approach := best_attack_position(player.global_position, enemy, weapon_profile, navigation, dungeon)
			if approach == Vector2.ZERO: continue
			var path := navigation.calculate_path(approach)
			if path.is_empty(): continue
			route_steps = path.size()
		candidates.append({"enemy": enemy, "distance": chebyshev_tiles, "route": route_steps, "id": str(enemy.record.get("enemy_id", ""))})
	if candidates.is_empty(): return null
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var distance_a := float(a["distance"])
		var distance_b := float(b["distance"])
		if not is_equal_approx(distance_a, distance_b): return distance_a < distance_b
		var route_a := int(a["route"])
		var route_b := int(b["route"])
		if route_a != route_b: return route_a < route_b
		return str(a["id"]) < str(b["id"])
	)
	return candidates[0]["enemy"] as DungeonEnemy

static func can_attack(player_position: Vector2, enemy: DungeonEnemy, weapon_profile: Dictionary, dungeon: LAGDungeonFloor) -> bool:
	if not is_instance_valid(enemy) or enemy.dead: return false
	var effective_range := float(weapon_profile.get("range", TILE_SIZE)) + enemy.target_radius
	var delta := (enemy.global_position - player_position).abs()
	var chebyshev_distance := maxf(delta.x, delta.y)
	return chebyshev_distance <= effective_range and dungeon.has_line_of_sight(dungeon.to_local(player_position), dungeon.to_local(enemy.global_position))

static func best_attack_position(player_position: Vector2, enemy: DungeonEnemy, weapon_profile: Dictionary, navigation: LAGPlayerNavigation, dungeon: LAGDungeonFloor) -> Vector2:
	var reach: float = float(weapon_profile.get("range", TILE_SIZE))
	var stand_distance := maxf(8.0, reach)
	var best := Vector2.ZERO
	var best_length := INF
	for ring_scale in [0.99, 0.91, 0.80]:
		var radius: float = stand_distance * float(ring_scale)
		for index in range(24):
			var angle := TAU * float(index) / 24.0
			var candidate: Vector2 = enemy.global_position + Vector2.RIGHT.rotated(angle) * radius
			if not dungeon.is_world_position_walkable(dungeon.to_local(candidate)): continue
			if not dungeon.has_line_of_sight(dungeon.to_local(candidate), dungeon.to_local(enemy.global_position)): continue
			var path := navigation.calculate_path(candidate)
			if path.is_empty(): continue
			var distance := player_position.distance_to(path[0])
			for i in range(1, path.size()): distance += path[i-1].distance_to(path[i])
			if distance < best_length:
				best = candidate
				best_length = distance
		if best != Vector2.ZERO: break
	return best
