extends SceneTree

const PLAN := preload("res://scripts/vault/layout.gd")
const BRIDGE := preload("res://scripts/vault/bridge.gd")
const FLOOR := preload("res://scripts/dungeon_floor.gd")

func _initialize() -> void:
	for run_index in range(50):
		for depth in range(1,36):
			var floor_seed := hash("VAULT_TEST:%d:%d" % [run_index, depth])
			var plan = PLAN.new().build(floor_seed, depth)
			assert(plan.rooms.size() >= 9, "minimum room count")
			assert(plan.start != plan.stairs, "start and exit must differ")
			assert(plan.rooms[0].has_point(plan.start), "start must be in room zero")
			assert(plan.rooms[plan.exit_index].has_point(plan.stairs), "exit must be in selected exit room")
			var blocked_route: Dictionary = {}
			for trap: Vector2i in plan.hazards: blocked_route[trap] = true
			for door: Vector2i in plan.doors:
				if plan.doors[door] == "hidden": blocked_route[door] = true
			var reachable: Dictionary = plan.distances(plan.start, blocked_route)
			assert(reachable.has(plan.stairs) and reachable.has(plan.key), "start route, key, and exit must remain reachable")
			if depth % 5 == 0:
				assert(plan.rooms[plan.exit_index].size.x >= 11 and plan.rooms[plan.exit_index].size.y >= 11, "boss arena minimum 11x11")
			var restored = PLAN.new()
			assert(restored.restore(plan.save_state()), "floor state restores")
			assert(restored.floors == plan.floors and restored.doors == plan.doors, "restore keeps the deterministic map and door state")
			var dungeon := FLOOR.new() as LAGDungeonFloor
			dungeon.vault_plan = plan
			BRIDGE.apply(dungeon, plan)
			assert(dungeon.rooms.size() == plan.rooms.size(), "bridge maps rooms")
			assert(dungeon.stairs_position == dungeon.cell_to_world_center(plan.stairs), "bridge maps stairs")
			assert(dungeon._is_open(plan.start), "start is walkable")
			for door: Vector2i in plan.doors:
				assert(dungeon._is_open(door) == (plan.doors[door] == "open"), "movement uses door blocking")
			dungeon.free()
	print("VAULT_GENERATION_PASS: 1750 deterministic floors; persistence, reachability, bridge, boss rooms")
	quit()
