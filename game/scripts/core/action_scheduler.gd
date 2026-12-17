extends RefCounted
class_name LAGActionScheduler

const ACTION_ENERGY := 100.0

var logical_time := 0.0
var player_energy := 100.0
var player_speed := 100.0
var actor_energy: Dictionary = {}
var actor_speeds: Dictionary = {}

func register_actor(actor_id: String, speed: float = 100.0, energy: float = 0.0) -> void:
	actor_speeds[actor_id] = maxf(1.0, speed)
	actor_energy[actor_id] = maxf(0.0, energy)

func unregister_all() -> void:
	actor_energy.clear()
	actor_speeds.clear()
	logical_time = 0
	player_energy = ACTION_ENERGY

func consume_player_action(cost: float = ACTION_ENERGY) -> Array[String]:
	player_energy -= maxf(1.0, cost)
	var ready: Array[String] = []
	var guard := 0
	while guard < 10000:
		guard += 1
		var ready_ids: Array[String] = []
		for actor_id: String in actor_energy.keys():
			if float(actor_energy[actor_id]) >= ACTION_ENERGY - 0.000001: ready_ids.append(actor_id)
		ready_ids.sort()
		if not ready_ids.is_empty():
			var actor_id := ready_ids[0]
			actor_energy[actor_id] = maxf(0.0, float(actor_energy[actor_id]) - ACTION_ENERGY)
			ready.append(actor_id)
			continue
		if player_energy >= ACTION_ENERGY: break
		var until_player := (ACTION_ENERGY - player_energy) / player_speed
		var until_actor := INF
		for actor_id: String in actor_energy.keys():
			var actor_speed := float(actor_speeds.get(actor_id, ACTION_ENERGY))
			until_actor = minf(until_actor, (ACTION_ENERGY - float(actor_energy[actor_id])) / actor_speed)
		var elapsed := minf(until_player, until_actor)
		if not is_finite(elapsed): elapsed = until_player
		logical_time += elapsed
		player_energy += player_speed * elapsed
		for actor_id: String in actor_energy.keys(): actor_energy[actor_id] = float(actor_energy[actor_id]) + float(actor_speeds.get(actor_id, ACTION_ENERGY)) * elapsed
	return ready

func snapshot() -> Dictionary:
	return {"logical_time":logical_time,"player_energy":player_energy,"player_speed":player_speed,"actor_energy":actor_energy.duplicate(true),"actor_speeds":actor_speeds.duplicate(true)}

func restore(data: Dictionary) -> void:
	logical_time = maxf(0.0, float(data.get("logical_time", 0.0)))
	player_energy = maxf(0.0, float(data.get("player_energy", ACTION_ENERGY)))
	player_speed = maxf(1.0, float(data.get("player_speed", ACTION_ENERGY)))
	actor_energy = data.get("actor_energy", {}).duplicate(true)
	actor_speeds = data.get("actor_speeds", {}).duplicate(true)
