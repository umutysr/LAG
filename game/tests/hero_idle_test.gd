extends SceneTree

const STATE_GUARD := preload("res://tests/state_guard.gd")
const DIRECTIONS := ["n", "ne", "e", "se", "s", "sw", "w", "nw"]
const VECTORS := {"n":Vector2.UP,"ne":Vector2(1,-1),"e":Vector2.RIGHT,"se":Vector2(1,1),"s":Vector2.DOWN,"sw":Vector2(-1,1),"w":Vector2.LEFT,"nw":Vector2(-1,-1)}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var state: Node = root.get_node("GameState")
	var guard: LAGTestStateGuard = STATE_GUARD.new()
	guard.capture(state)
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.call("_start_run", 460462)
	var root_position: Vector2 = game.player.global_position
	var sprite_position: Vector2 = game.hero_sprite.position
	var sprite_scale: Vector2 = game.hero_sprite.scale
	var action_count: int = game.turn_manager.action_number
	var clips: SpriteFrames = game.hero_sprite.sprite_frames
	var failures: Array[String] = []
	for equipment: String in ["unarmed", "sword"]:
		state.unequip_slot("weapon")
		if equipment == "sword":
			var id: String = state.add_item("moonlight_sword")
			if id.is_empty() or not state.equip_item(id): failures.append("sword fixture could not equip")
		for direction: String in DIRECTIONS:
			game.facing = VECTORS[direction]
			game.move_dir = Vector2.ZERO
			game.hero_visual_state = 0
			game._update_hero_animation()
			var expected := "idle_" + direction
			if game.hero_sprite.animation != expected: failures.append("%s/%s selected %s" % [equipment,direction,game.hero_sprite.animation])
			if clips.get_frame_count(expected) != 12: failures.append("%s/%s frame count is not 12" % [equipment,direction])
			if not is_equal_approx(clips.get_animation_speed(expected), 2.4): failures.append("%s/%s rate is not 2.4 fps" % [equipment,direction])
			if game.player.global_position != root_position or game.hero_sprite.position != sprite_position or game.hero_sprite.scale != sprite_scale: failures.append("%s/%s changed world/root transform" % [equipment,direction])
			if game.move_dir != Vector2.ZERO: failures.append("%s/%s left a movement vector active" % [equipment,direction])
	# Locomotion updates must not replace any locked action animation.
	var attack: Dictionary = game.hero_animation_controller.begin_attack("unarmed", 1, "n")
	if attack.is_empty(): failures.append("attack-lock fixture failed")
	var locked_clip: String = game.hero_sprite.animation
	game.hero_animation_controller.play_locomotion("s", false, 0.0)
	if game.hero_sprite.animation != locked_clip: failures.append("idle replaced attack while action-locked")
	game.hero_animation_controller.finish_action()
	game.hero_visual_state = 0
	game.move_dir = Vector2.ZERO
	game.facing = Vector2.LEFT
	game._update_hero_animation()
	var wait_start_action: int = game.turn_manager.action_number
	await create_timer(5.1).timeout
	if game.player.global_position != root_position: failures.append("player world coordinates changed during idle")
	if game.turn_manager.action_number != wait_start_action or wait_start_action != action_count: failures.append("idle consumed a logical turn")
	if game.hero_sprite.animation != "idle_w": failures.append("last facing direction was not retained")
	if not failures.is_empty():
		for failure in failures: push_error(failure)
		guard.restore()
		await _cleanup(game)
		quit(1)
		return
	print("HERO_IDLE_PASS: 8 directions × unarmed/sword; 12 frames at 2.4 fps (5s); fixed root/feet asset rows; locked attack preserved; no turn/time action")
	guard.restore()
	await _cleanup(game)
	quit(0)

func _cleanup(game: Node) -> void:
	for player_name in ["ambient_player", "ability_sfx_player", "combat_sfx_player"]:
		var audio: AudioStreamPlayer = game.get(player_name)
		if is_instance_valid(audio): audio.stop(); audio.stream = null
	game.queue_free()
	for _frame in range(4): await process_frame
