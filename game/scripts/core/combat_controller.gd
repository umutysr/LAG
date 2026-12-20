extends RefCounted
class_name LAGCombatController

enum CombatState { IDLE, MOVE_TO_POSITION, APPROACH_TARGET, FACE_TARGET, ATTACK_PREPARATION, ATTACK_ACTIVE, ATTACK_RECOVERY, WAIT_FOR_COOLDOWN, DEAD }
var owner: Node
var target_selector := LAGTargetSelector.new()
var target: DungeonEnemy
var selected_enemy_id := ""
var state := CombatState.IDLE
var approach_destination := Vector2.ZERO

func configure(game: Node) -> void:
	owner = game

func select_target(enemy: DungeonEnemy) -> void:
	if not is_instance_valid(enemy) or enemy.dead: return
	if target != enemy:
		if is_instance_valid(target): target.set_targeted(false)
		target = enemy
		selected_enemy_id = str(enemy.record.get("enemy_id", ""))
		enemy.set_targeted(true)
	state = CombatState.FACE_TARGET

func clear_target() -> void:
	if is_instance_valid(target): target.set_targeted(false)
	target = null
	selected_enemy_id = ""
	state = CombatState.IDLE

func target_is_valid() -> bool:
	return is_instance_valid(target) and is_instance_valid(owner) and is_instance_valid(owner.player) and LAGTargetSelector.is_visible_target(target, owner.player, owner.dungeon)

func current_profile() -> Dictionary:
	var weapon: Dictionary = owner._equipped_weapon_definition()
	return LAGWeaponProfile.from_equipment(weapon, GameState.stat_totals())

func in_attack_range() -> bool:
	return target_is_valid() and LAGTargetSelector.can_attack(owner.player.global_position, target, current_profile(), owner.dungeon)

func best_approach_position() -> Vector2:
	if not target_is_valid(): return Vector2.ZERO
	var profile := current_profile()
	approach_destination = LAGTargetSelector.best_attack_position(owner.player.global_position, target, profile, owner.navigation, owner.dungeon)
	state = CombatState.APPROACH_TARGET if approach_destination != Vector2.ZERO else CombatState.IDLE
	return approach_destination

func attack_once() -> bool:
	if not target_is_valid() or not in_attack_range(): return false
	owner.facing = owner.player.global_position.direction_to(target.global_position)
	state = CombatState.ATTACK_PREPARATION
	return true
