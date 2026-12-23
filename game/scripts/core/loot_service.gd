class_name LootService
extends RefCounted

const DROP_CHANCES := {"normal": 0.03, "strong": 0.05, "elite": 0.18, "mini_boss": 0.35, "chest": 0.30, "hidden_chest": 0.55, "major_boss": 1.0}
const RARITY_NAMES := ["common", "uncommon", "rare", "epic", "legendary", "mythic"]
const BASE_RARITY_WEIGHTS := [0.60, 0.25, 0.10, 0.04, 0.009, 0.001]

static func roll_equipment(rng: RandomNumberGenerator, source: String, definitions: Array, biome: String = "dungeon", late_game: bool = false, bonus_chance: float = 0.0) -> Dictionary:
    var chance := clampf(float(DROP_CHANCES.get(source, 0.0)) + bonus_chance,0.0,1.0)
    if rng.randf() >= chance: return {"dropped": false}
    var weights := BASE_RARITY_WEIGHTS.duplicate()
    if late_game:
        weights = [0.48, 0.29, 0.15, 0.065, 0.014, 0.001]
    var rarity_index := _weighted_index(rng, weights)
    var candidates: Array = []
    for definition: Variant in definitions:
        if str(definition.get("rarity", "common")) == RARITY_NAMES[rarity_index] and definition.get("drop_biomes", [biome]).has(biome):
            candidates.append(definition)
    if candidates.is_empty():
        for definition: Variant in definitions:
            if definition.get("drop_biomes", [biome]).has(biome): candidates.append(definition)
    if candidates.is_empty(): return {"dropped": false, "reason": "NO_ELIGIBLE_ITEM"}
    return {"dropped": true, "rarity": RARITY_NAMES[rarity_index], "definition": candidates[rng.randi_range(0,candidates.size()-1)]}

static func _weighted_index(rng: RandomNumberGenerator, weights: Array) -> int:
    var roll := rng.randf(); var cumulative := 0.0
    for i in range(weights.size()):
        cumulative += float(weights[i])
        if roll < cumulative: return i
    return weights.size()-1
