extends RefCounted
class_name LAGCombatController

enum CombatState { IDLE, MOVE_TO_POSITION, APPROACH_TARGET, FACE_TARGET, ATTACK_PREPARATION, ATTACK_ACTIVE, ATTACK_RECOVERY, WAIT_FOR_COOLDOWN, DEAD }

var owner: Node
var target_selector := LAGTargetSelector.new()
var target: DungeonEnemy
var selected_enemy_id := ""
var state := CombatState.IDLE
var phase_time := 0.0
var cooldown := 0.0
var approach_destination := Vector2.ZERO
var last_target_position := Vector2.ZERO
var refresh_timer := 0.0
var pending_profile: Dictionary = {}
var manual_buffer := false

func configure(game: Node) -> void:
	owner = game

func select_target(enemy: DungeonEnemy) -> void:
	if not is_instance_valid(enemy) or enemy.dead: return
	if target != enemy: _set_target(enemy)
	refresh_timer = 0.0
	_update_approach(true)

func clear_target() -> void:
	if is_instance_valid(target): target.set_targeted(false)
	target = null
	selected_enemy_id = ""
	owner.navigation.cancel_movement()
	state = CombatState.IDLE
	phase_time = 0.0
	pending_profile.clear()

func request_manual_attack() -> void:
	if not _can_run(): return
	if not str(owner.ability_animation_id).is_empty():
		manual_buffer = true
		return
	if state == CombatState.ATTACK_PREPARATION or state == CombatState.ATTACK_RECOVERY:
		manual_buffer = true
		return
	if not _target_is_valid():
		var profile := _current_profile()
		var nearest: DungeonEnemy
		var nearest_distance := float(profile.range) + 24.0
		for value in owner.enemy_nodes:
			if not value is DungeonEnemy: continue
			var candidate := value as DungeonEnemy
			var distance: float = owner.player.global_position.distance_to(candidate.global_position)
			if distance < nearest_distance and LAGTargetSelector.is_visible_target(candidate, owner.player, owner.dungeon):
				nearest = candidate; nearest_distance = distance
		if is_instance_valid(nearest): select_target(nearest)
		else: return
	_start_attack_if_ready()

func tick(delta: float) -> void:
	if not _can_run(): return
	if not _target_is_valid():
		if target != null or state != CombatState.IDLE: clear_target()
		return
	cooldown = maxf(0.0, cooldown - delta)
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = 0.20
		if owner.player.global_position.distance_to(target.global_position) > LAGTargetSelector.MAX_TARGET_DISTANCE or not owner.dungeon.is_world_position_walkable(owner.dungeon.to_local(target.global_position)):
			clear_target(); return
		if not state in [CombatState.ATTACK_PREPARATION, CombatState.ATTACK_ACTIVE, CombatState.ATTACK_RECOVERY]:
			_update_approach(false)
	if state == CombatState.ATTACK_PREPARATION:
		phase_time -= delta
		if phase_time <= 0.0:
			state = CombatState.ATTACK_ACTIVE
			_resolve_contact()
			state = CombatState.ATTACK_RECOVERY
			phase_time = float(pending_profile.get("animation_recovery", 0.17))
	elif state == CombatState.ATTACK_RECOVERY:
		phase_time -= delta
		if phase_time <= 0.0:
			state = CombatState.WAIT_FOR_COOLDOWN
			if manual_buffer: cooldown = 0.0; manual_buffer = false
	if state == CombatState.WAIT_FOR_COOLDOWN or state == CombatState.FACE_TARGET:
		if _in_attack_range():
			owner.navigation.cancel_movement()
			owner.facing = owner.player.global_position.direction_to(target.global_position)
			state = CombatState.FACE_TARGET
			_start_attack_if_ready()
		else:
			state = CombatState.APPROACH_TARGET

func _start_attack_if_ready() -> void:
	if cooldown > 0.0 or state == CombatState.ATTACK_PREPARATION or state == CombatState.ATTACK_RECOVERY: return
	if not _target_is_valid() or not _in_attack_range(): return
	pending_profile = _current_profile()
	owner.facing = owner.player.global_position.direction_to(target.global_position)
	var animation_timing: Dictionary = owner._begin_combat_visual(str(pending_profile.get("animation", "unarmed")))
	pending_profile["animation_windup"] = float(animation_timing.get("event_time", 0.16))
	pending_profile["animation_recovery"] = float(animation_timing.get("recovery", 0.17))
	phase_time = float(pending_profile["animation_windup"])
	cooldown = float(pending_profile.get("interval", 0.72))
	state = CombatState.ATTACK_PREPARATION
	owner._emit_passive_event("charge_gained")
	owner._emit_passive_event("attack_prepared")

func _resolve_contact() -> void:
	if not _target_is_valid() or not _in_attack_range(): return
	if str(pending_profile.get("projectile", "")).is_empty():
		owner._apply_basic_damage(target, pending_profile)
	else:
		owner._spawn_combat_projectile(target, pending_profile)

func _update_approach(force: bool) -> void:
	if not _target_is_valid(): return
	var profile := _current_profile()
	if _in_attack_range():
		owner.navigation.cancel_movement()
		state = CombatState.FACE_TARGET
		owner.facing = owner.player.global_position.direction_to(target.global_position)
		return
	if not force and owner.navigation.active and owner.player.global_position.distance_to(last_target_position) < 24.0: return
	var position := LAGTargetSelector.best_attack_position(owner.player.global_position, target, profile, owner.navigation, owner.dungeon)
	if position == Vector2.ZERO:
		clear_target(); owner._show_status("HEDEF İÇİN GÖRÜŞ AÇISI YOK", Color(0.88,0.57,0.45)); return
	approach_destination = position
	last_target_position = target.global_position
	owner.navigation.request_move_to(position)
	state = CombatState.APPROACH_TARGET

func _in_attack_range() -> bool:
	return _target_is_valid() and LAGTargetSelector.can_attack(owner.player.global_position, target, _current_profile(), owner.dungeon)

func _current_profile() -> Dictionary:
	var weapon: Dictionary = owner._equipped_weapon_definition()
	return LAGWeaponProfile.from_equipment(weapon, GameState.stat_totals())

func _target_is_valid() -> bool:
	return is_instance_valid(target) and not target.dead and is_instance_valid(owner) and is_instance_valid(owner.player)

func _can_run() -> bool:
	return is_instance_valid(owner) and owner.running and not owner.paused and not owner.game_over and str(owner.ability_animation_id).is_empty()

func _set_target(enemy: DungeonEnemy) -> void:
	if is_instance_valid(target): target.set_targeted(false)
	target = enemy
	selected_enemy_id = str(enemy.record.get("enemy_id", ""))
	enemy.set_targeted(true)
