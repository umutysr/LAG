extends Node
class_name LAGTurnManager

enum State { WAITING_FOR_PLAYER, VALIDATING_ACTION, RESOLVING_ACTION, PLAYING_ANIMATION, PROCESSING_ENEMIES, CHECKING_DEATH, FLOOR_TRANSITION, GAME_OVER }
signal turn_started(action_number: int, action_kind: String)
signal turn_finished(action_number: int)

const SCHEDULER_SCRIPT := preload("res://scripts/core/action_scheduler.gd")
var scheduler: LAGActionScheduler = SCHEDULER_SCRIPT.new()
var state := State.WAITING_FOR_PLAYER
var action_number := 0
var game: Node

func configure(game_node: Node, saved_state: Dictionary = {}) -> void:
	game = game_node
	if not saved_state.is_empty():
		scheduler.restore(saved_state)
	else:
		scheduler.unregister_all()
		action_number = 0
	state = State.WAITING_FOR_PLAYER

func reset_floor_queue() -> void:
	scheduler.actor_energy.clear()
	scheduler.actor_speeds.clear()
	scheduler.player_energy = LAGActionScheduler.ACTION_ENERGY
	state = State.WAITING_FOR_PLAYER

func register_enemies(enemies: Array) -> void:
	var living_ids: Dictionary = {}
	for enemy: Variant in enemies:
		if not is_instance_valid(enemy): continue
		var enemy_id := str(enemy.record.get("enemy_id", ""))
		if enemy_id.is_empty(): continue
		living_ids[enemy_id] = true
		if not scheduler.actor_energy.has(enemy_id): scheduler.register_actor(enemy_id, float(enemy.record.get("action_speed", 100.0)), float(enemy.record.get("action_energy", 0.0)))
	for existing_id: String in scheduler.actor_energy.keys():
		if not living_ids.has(existing_id):
			scheduler.actor_energy.erase(existing_id)
			scheduler.actor_speeds.erase(existing_id)

func is_waiting() -> bool:
	return state == State.WAITING_FOR_PLAYER

func submit(action_kind: String, action: Callable, cost: float = 100.0) -> bool:
	if not is_waiting() or not is_instance_valid(game) or not bool(game.get("running")) or bool(game.get("paused")) or bool(game.get("game_over")): return false
	state = State.VALIDATING_ACTION
	if GameState.has_active_run(): GameState.run_data["turn_in_progress"] = true
	var result: Variant = action.call()
	if result is bool and not result:
		if GameState.has_active_run(): GameState.run_data["turn_in_progress"] = false
		state = State.WAITING_FOR_PLAYER
		return false
	state = State.RESOLVING_ACTION
	action_number += 1
	turn_started.emit(action_number, action_kind)
	_finish_action.call_deferred(result if result is Signal else null, cost, action_kind)
	return true

func _finish_action(animation_signal: Variant, cost: float, action_kind: String) -> void:
	if animation_signal is Signal:
		state = State.PLAYING_ANIMATION
		await animation_signal
	state = State.PROCESSING_ENEMIES
	var ready := scheduler.consume_player_action(cost)
	var visible_moves_started := false
	for enemy_id: String in ready:
		if not bool(game.get("running")) or bool(game.get("game_over")): break
		var enemy: Node = game.call("get_enemy_by_id", enemy_id)
		if not is_instance_valid(enemy) or bool(enemy.get("dead")): continue
		var enemy_result: Variant = game.call("perform_enemy_turn", enemy)
		if enemy_result is Signal:
			# Movement is committed logically in scheduler order, while nearby
			# sprites can finish their short step together. Attacks still resolve
			# in strict order so their impact windows remain readable.
			if game.call("is_enemy_near_camera", enemy):
				if str(enemy.call("_state_name")) == "CHASE":
					visible_moves_started = true
				else:
					await enemy_result
		if float(game.get("hp")) <= 0.0:
			game.call("_end_run")
			break
	if visible_moves_started:
		await game.get_tree().create_timer(0.1).timeout
	state = State.CHECKING_DEATH
	if bool(game.get("running")) and not bool(game.get("game_over")): game.call("on_turn_effects_advanced", action_kind)
	if float(game.get("hp")) <= 0.0 and bool(game.get("running")): game.call("_end_run")
	if GameState.has_active_run(): GameState.run_data["turn_in_progress"] = false
	if GameState.has_active_run(): game.call("save_turn_state")
	state = State.WAITING_FOR_PLAYER if bool(game.get("running")) and not bool(game.get("game_over")) else State.GAME_OVER
	turn_finished.emit(action_number)

func save_state() -> Dictionary:
	var data := scheduler.snapshot()
	data["action_number"] = action_number
	data["state"] = State.WAITING_FOR_PLAYER
	return data

func restore_action_number(value: int) -> void:
	action_number = maxi(0, value)
