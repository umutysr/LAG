extends SceneTree

const PLAN := preload("res://scripts/vault/layout.gd")
const STATE_GUARD := preload("res://tests/state_guard.gd")

func _initialize() -> void:
	call_deferred("run")

func _marked_children(game: Node2D) -> Array[Node]:
	var result: Array[Node] = []
	for child: Node in game.dungeon.get_children():
		if child.has_meta("stage05_light_source") and child.visible:
			result.append(child)
	return result

func _braziers(game: Node2D) -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for child: Node in game.dungeon.get_children():
		if child is Sprite2D and child.visible and child.texture is AtlasTexture and child.texture.atlas == game.FLOOR_ATLAS:
			result.append(child)
	return result

func _check(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error("DUNGEON_LIGHTS_REGRESSION_FAIL: " + message)
	quit(1)
	return false

func run() -> void:
	var guard = STATE_GUARD.new()
	guard.capture(root.get_node("GameState"))
	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var game: Node2D = main_scene.instantiate()
	root.add_child(game)
	await process_frame
	game._start_run(903052)
	await process_frame
	if not _check(game.floor_number == 1 and _marked_children(game).size() == 3 and _braziers(game).is_empty(), "first-floor three glows were not preserved"):
		return

	# A new Vault floor must not retain a brazier made from the legacy modular atlas.
	game.floor_number = 2
	game.dungeon.vault_plan = PLAN.new().build(903054, 2)
	game._build_dungeon_lights()
	await process_frame
	if not _check(_marked_children(game).is_empty() and _braziers(game).is_empty(), "Vault floor 2 retained legacy lights or a brazier"):
		return

	# Legacy floors keep their braziers, but each is one tile wide and rebuilds cleanly.
	game.dungeon.vault_plan = null
	for floor_number in range(2, 36):
		game.floor_number = floor_number
		game._build_dungeon_lights()
		game._build_dungeon_lights()
		await process_frame
		var expected := int(ceil(float(game.dungeon.room_centers.size()) / 2.0))
		var braziers := _braziers(game)
		if not _check(braziers.size() == expected, "legacy brazier count accumulated at floor %d" % floor_number):
			return
		for brazier: Sprite2D in braziers:
			if not _check(absf(brazier.texture.get_width() * brazier.scale.x - LAGDungeonFloor.TILE) < 0.01, "legacy brazier exceeded one tile at floor %d" % floor_number):
				return
		var plan = PLAN.new().build(903054 + floor_number, floor_number)
		game.dungeon.vault_plan = plan
		game._build_dungeon_lights()
		await process_frame
		if not _check(_marked_children(game).is_empty() and _braziers(game).is_empty(), "Vault floor %d added a modular-atlas brazier" % floor_number):
			return
		game.dungeon.vault_plan = null
	print("DUNGEON_LIGHTS_REGRESSION_PASS: first-floor glows, Vault floors 2-35, one-tile legacy braziers and repeated rebuilds")
	game.queue_free()
	guard.restore()
	quit(0)
