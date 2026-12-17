extends RefCounted
class_name LAGWeaponProfile

const TILE_SIZE := 32.0

static func from_equipment(weapon: Dictionary, totals: Dictionary) -> Dictionary:
	var tags: Array = weapon.get("tags", [])
	var kind := "unarmed"
	var reach_tiles := 1.0
	var damage_scale := 1.0
	var projectile_type := ""
	var animation_type := "unarmed"
	if tags.has("bow"):
		kind = "bow"; reach_tiles = 10.0; projectile_type = "arrow"; animation_type = "archer"
	elif tags.has("staff") or tags.has("grimoire") or tags.has("magical_focus"):
		kind = "focus"; reach_tiles = 7.0; projectile_type = "arcane"; animation_type = "mage"
	elif tags.has("dagger") or tags.has("light_melee"):
		kind = "dagger"; reach_tiles = 1.3; animation_type = "assassin"
	elif tags.has("heavy_melee") or tags.has("sword"):
		kind = "great_sword" if tags.has("heavy_melee") else "sword"
		reach_tiles = 2.3 if tags.has("heavy_melee") else 1.8
		animation_type = "heavy_melee" if tags.has("heavy_melee") else "warrior"
	var custom_reach := float(weapon.get("attack_range_tiles", weapon.get("attack_range", 0.0)))
	if custom_reach > 0.0: reach_tiles = custom_reach
	if not weapon.is_empty(): damage_scale = float(weapon.get("damage_multiplier", 1.0))
	var speed_ratio := maxf(0.55, 1.0 + float(totals.get("attack_speed", 0.0)) / 100.0)
	return {
		"kind": kind,
		"range": reach_tiles * TILE_SIZE,
		"damage_scale": damage_scale,
		"projectile": projectile_type,
		"animation": animation_type,
		"interval": 0.72 / speed_ratio,
		"base_damage": (8.0 if kind == "unarmed" else (10.0 if kind == "bow" else 9.0)) + float(totals.get("attack", 0.0)) + (float(totals.get("magic_damage", 0.0)) if kind == "focus" else 0.0),
		"critical_chance": clampf(float(totals.get("critical_chance", 0.0)) / 100.0, 0.0, 0.75),
		"critical_multiplier": 1.75
	}
