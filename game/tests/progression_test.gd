extends SceneTree

const Loot = preload("res://scripts/core/loot_service.gd")
const State = preload("res://scripts/core/game_state.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var active: Array = EquipmentRules.load_catalog("res://resources/catalogs/active_abilities.json")
    var passives: Array = EquipmentRules.load_catalog("res://resources/catalogs/passive_abilities.json")
    var items: Array = EquipmentRules.load_catalog("res://resources/catalogs/equipment_definitions.json")
    assert(active.size() == 40 and passives.size() == 80 and items.size() == 200)
    var ids := {}
    for a: Dictionary in active: ids[a.id]=true
    for p: Dictionary in passives: ids[p.id]=true
    assert(ids.size() == 120)
    var bow_ability: Dictionary = EquipmentRules.get_ability("A02")
    assert(not EquipmentRules.requirement_met(bow_ability,items,[]))
    assert(EquipmentRules.state(bow_ability,items,[]) == "OWNED_BUT_EQUIPMENT_LOCKED")
    var bow := {"id":"test_bow","slot":"weapon","tags":["bow"]}
    assert(EquipmentRules.requirement_met(bow_ability,[bow],["test_bow"]))
    var independent: Dictionary = EquipmentRules.get_ability("M02")
    assert(EquipmentRules.requirement_met(independent,items,[]))
    var all_pairs := {}
    for a: Dictionary in active:
        for p: Dictionary in passives: all_pairs[a.id+"/"+p.id]=true
    assert(all_pairs.size()==3200)
    var same_seed_a: Array[String] = State.starting_pair_for_seed(128, active, passives)
    var same_seed_b: Array[String] = State.starting_pair_for_seed(128, active, passives)
    assert(same_seed_a == same_seed_b)
    var seen_pairs := {}
    for seed in range(100000):
        var pair: Array[String] = State.starting_pair_for_seed(seed, active, passives)
        seen_pairs[pair[0]+"/"+pair[1]]=true
    print("START_PAIR_SEED_SWEEP_100K unique=",seen_pairs.size())
    var source_rng := RandomNumberGenerator.new(); source_rng.seed=122
    var drop_counts := {}
    for source: String in Loot.DROP_CHANCES.keys():
        var dropped := 0
        for _n in range(100000):
            if source_rng.randf() < float(Loot.DROP_CHANCES[source]): dropped += 1
        drop_counts[source]=dropped
    print("EQUIPMENT_DROP_RATES_100K ", drop_counts)
    var rng := RandomNumberGenerator.new(); rng.seed=912300
    var counts := {"common":0,"uncommon":0,"rare":0,"epic":0,"legendary":0,"mythic":0}
    for _i in range(100000):
        var result := Loot.roll_equipment(rng,"major_boss",items)
        counts[result.rarity]=int(counts[result.rarity])+1
    print("LOOT_RARITY_100K ", counts)
    print("PROGRESSION_TEST_PASS combinations=3200 catalogs=40/80/200")
    quit(0)
