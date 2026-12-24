extends SceneTree

const PLAN := preload("res://scripts/vault/layout.gd")
const FLOOR := preload("res://scripts/dungeon_floor.gd")

func _initialize() -> void:
	for depth in [1,6,11,16,21,26]:
		var biome_plan = PLAN.new().build(9876+depth,depth)
		assert(biome_plan.biome == floori((depth-1)/5.0), "each of six depth bands maps to its own biome")

	var plan = PLAN.new().build(44,1)
	var fog_floor := FLOOR.new() as LAGDungeonFloor
	fog_floor.vault_plan = plan
	plan.seen[Vector2i(1,1)] = true
	plan.visible[Vector2i(1,1)] = true
	plan.seen[Vector2i(2,1)] = true
	assert(is_equal_approx(fog_floor._vault_fog_value(Vector2i(1,1)),0.0), "active sight has no fog tint")
	assert(is_equal_approx(fog_floor._vault_fog_value(Vector2i(2,1)),0.65), "remembered cells carry 65 percent fog")
	assert(is_equal_approx(fog_floor._vault_fog_value(Vector2i(3,1)),1.0), "unexplored cells are fully dark")
	assert(is_equal_approx(fog_floor._vault_fog_saturation(Vector2i(2,1)),0.55), "remembered cells lose saturation")
	assert(is_equal_approx(fog_floor._vault_fog_saturation(Vector2i(1,1)),0.0), "active sight keeps natural color")
	var lock_cell := Vector2i(10,10)
	plan.doors[lock_cell] = "locked"
	plan.seen[lock_cell] = true
	fog_floor._refresh_vault_lock_icons()
	assert(fog_floor.vault_lock_icons.has(lock_cell), "discovered locked doors get a pixel padlock")
	assert((fog_floor.vault_lock_icons[lock_cell] as Sprite2D).texture.get_width() == 8, "padlock uses a small pixel texture")
	var normal_cell := Vector2i(10,11)
	plan.doors[normal_cell] = "closed"
	plan.seen[normal_cell] = true
	fog_floor._refresh_vault_lock_icons()
	assert(not fog_floor.vault_lock_icons.has(normal_cell), "normal door does not get a lock icon")
	fog_floor.free()
	plan.floors.clear()
	plan.doors.clear()
	plan.seen.clear()
	plan.visible.clear()
	for x in range(4,12): plan.floors[Vector2i(x,4)] = true
	var origin := Vector2i(4,4)
	plan.doors[Vector2i(5,4)] = "closed"
	plan.observe(origin,7)
	assert(plan.visible.has(Vector2i(5,4)), "closed door itself is visible")
	assert(not plan.visible.has(Vector2i(6,4)), "closed door blocks visibility behind it")
	assert(not plan.visible.has(Vector2i(11,4)), "default radius is seven tiles")
	assert(plan.interact(origin,Vector2i(5,4),false) == "open", "normal door opens")
	plan.observe(origin,7)
	assert(plan.visible.has(Vector2i(6,4)), "opening a door refreshes sight beyond it")
	assert(plan.visible.has(Vector2i(11,4)), "radius includes the seventh tile after door opens")

	plan.doors[Vector2i(5,4)] = "locked"
	plan.observe(origin,7)
	assert(plan.interact(origin,Vector2i(5,4),false) == "need_key", "locked door rejects missing key")
	assert(plan.interact(origin,Vector2i(5,4),true) == "open", "locked door opens with key")
	plan.observe(origin,7)
	var saved: Dictionary = plan.save_state()
	var restored = PLAN.new()
	assert(restored.restore(saved), "visibility save loads")
	assert(restored.seen.has(Vector2i(8,4)), "explored cells persist after load")
	assert(restored.doors[Vector2i(5,4)] == "open", "opened door remains open after load")

	plan.floors.clear()
	plan.doors.clear()
	plan.visible.clear()
	plan.floors[Vector2i(10,10)] = true
	plan.floors[Vector2i(10,11)] = true
	plan.floors[Vector2i(11,11)] = true
	plan.doors[Vector2i(11,10)] = "closed"
	assert(not plan.clear_ray(Vector2i(10,10),Vector2i(11,11)), "diagonal corner does not leak sight")

	plan.floors.clear()
	plan.doors.clear()
	plan.floors[Vector2i(10,10)] = true
	plan.floors[Vector2i(12,10)] = true
	assert(not plan.clear_ray(Vector2i(10,10),Vector2i(12,10)), "solid wall blocks sight")
	print("VAULT_VISIBILITY_PASS: six biomes, radius, closed/open doors, wall, corner, saved discovery")
	quit()
