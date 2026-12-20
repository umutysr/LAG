extends SceneTree

const FLOOR := preload("res://scripts/dungeon_floor.gd")
const MANAGER := preload("res://scripts/core/floor_manager.gd")
const GAME_STATE := preload("res://scripts/core/game_state.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var state := root.get_node("GameState")
	assert(not state._active_catalog.is_empty() and state._active_catalog.size() >= 2)
	for seed in range(200):
		for floor_number in range(1,6):
			var floor := FLOOR.new() as LAGDungeonFloor
			var floor_seed := seed * 37 + floor_number * 100003
			floor.generate(floor_seed,false,false,floor_number)
			assert(floor.floor_number == floor_number)
			assert(floor.rooms.size() == 14)
			assert(floor.floors.has(floor.world_to_cell(floor.nearest_room_center(0))))
			assert(not floor.get_world_path(floor.nearest_room_center(0),floor.stairs_position).is_empty(),"unreachable exit seed=%d floor=%d" % [seed,floor_number])
			var data := MANAGER.create_floor_state(floor_number,floor_seed,floor)
			assert(data.floor_number == floor_number)
			assert(data.rooms.size() == 14 and data.corridors.size() >= 13)
			assert(not data.uncollected_loot.is_empty(),"missing stage05 consumable seed=%d floor=%d" % [seed,floor_number])
			if floor_number == 5:
				assert(data.boss.enemy_type == "bell_warden" and data.boss.is_alive)
				assert(data.boss.maximum_health >= 500.0)
				assert(data.stairs_unlocked == false)
			else:
				assert(data.boss.is_empty())
			floor.free()
	for seed in range(200):
		var pair := GAME_STATE.starting_pair_for_seed(seed,state._active_catalog,state._passive_catalog)
		assert(pair.size() == 3 and pair[0] != pair[1])
	print("STAGE05_CONTENT_CONTRACT_PASS: 1000 generated floors (200 seeds × 5 themes), reachable exits, loot, Floor 05 boss lock and distinct active loadouts")
	quit(0)
