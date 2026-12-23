extends SceneTree

const EXPECTED := ["bell_warden","root_eater","last_preacher","grave_king","ash_merchant","first_watchman"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var state: Node = root.get_node("GameState")
	var saved_run: Dictionary = state.run_data.duplicate(true)
	var saved_permanent: Dictionary = state.permanent.duplicate(true)
	var save_path := "user://lag_run_save.json"
	var backup_path := "user://lag_run_save.bak"
	var save_text := FileAccess.get_file_as_string(save_path) if FileAccess.file_exists(save_path) else ""
	var backup_text := FileAccess.get_file_as_string(backup_path) if FileAccess.file_exists(backup_path) else ""
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_run(90210)
	game.paused=true
	game.game_over=false
	for index in EXPECTED.size():
		var depth := (index+1)*5
		game._create_or_load_floor(depth,false)
		var boss: DungeonEnemy = null
		for enemy: DungeonEnemy in game.enemy_nodes:
			if bool(enemy.record.get("is_boss",false)): boss=enemy; break
		assert(is_instance_valid(boss),"Boss did not spawn on floor %d" % depth)
		assert(boss.archetype == EXPECTED[index],"Incorrect unique boss identity at floor %d" % depth)
		assert(boss.art.texture is AtlasTexture,"Boss sprite sheet region missing")
		boss._begin_boss_telegraph()
		assert(not boss.boss_marked_cells.is_empty(),"Boss %d has no telegraphed attack" % depth)
		game.hp=100.0
		var hp_before: float = game.hp
		var marked_cell: Vector2i = boss.boss_marked_cells[0]
		game.player.global_position = game.dungeon.to_global(game.dungeon.cell_to_world_center(marked_cell))
		game.invulnerable=0.0
		assert(game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position)) == marked_cell,"Marked coordinate did not round-trip")
		boss._resolve_boss_attack()
		assert(game.hp < hp_before,"Boss attack did not contact its marked cell; marked=%s hp=%.1f->%.1f" % [str(marked_cell),hp_before,game.hp])
		boss.take_damage(boss.health+1.0)
		assert(bool(game.floor_state.get("boss_defeated",false)),"Boss seal did not unlock")
		assert(bool(game.floor_state.get("stairs_unlocked",false)),"Stairs stayed locked after boss defeat")
		assert(bool(game.floor_state.get("boss",{}).get("loot_generated",false)),"Boss reward was not generated")
		assert(game.floor_state.get("uncollected_loot",[]).size()>0,"Guaranteed boss gear drop missing")
	game.queue_free()
	await process_frame
	state.run_data=saved_run
	state.permanent=saved_permanent
	_restore(save_path,save_text)
	_restore(backup_path,backup_text)
	print("BOSS_ENCOUNTERS_PASS: six identities, marked attacks, contact damage, death, guaranteed rewards and unlocked exits")
	quit(0)

func _restore(path: String, content: String) -> void:
	if content.is_empty():
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	else:
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string(content)
		file.close()
