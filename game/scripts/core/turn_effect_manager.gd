extends RefCounted
class_name LAGTurnEffectManager

var effects: Dictionary = {}

func apply(actor_id: String, effect_id: String, turns: int, magnitude: float, trigger: String = "turn") -> void:
	if turns <= 0: return
	var actor_effects: Dictionary = effects.get(actor_id, {})
	actor_effects[effect_id] = {"remaining_turns":turns,"magnitude":magnitude,"trigger":trigger}
	effects[actor_id] = actor_effects

func get_effect(actor_id: String, effect_id: String) -> Dictionary:
	return effects.get(actor_id, {}).get(effect_id, {})

func remove_actor(actor_id: String) -> void:
	effects.erase(actor_id)

func advance(actor_id: String, callback: Callable, trigger: String = "turn") -> void:
	if not effects.has(actor_id): return
	var actor_effects: Dictionary = effects[actor_id]
	for effect_id: String in actor_effects.keys():
		var effect: Dictionary = actor_effects[effect_id]
		if str(effect.get("trigger", "turn")) != trigger: continue
		callback.call(effect_id, float(effect.get("magnitude", 0.0)))
		effect["remaining_turns"] = int(effect.get("remaining_turns", 0)) - 1
		if int(effect["remaining_turns"]) <= 0: actor_effects.erase(effect_id)
	if actor_effects.is_empty(): effects.erase(actor_id)
	else: effects[actor_id] = actor_effects

func snapshot() -> Dictionary:
	return effects.duplicate(true)

func restore(data: Dictionary) -> void:
	effects = data.duplicate(true)
