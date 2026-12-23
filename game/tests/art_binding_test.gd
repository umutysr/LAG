extends SceneTree
func _initialize():
	call_deferred("check")
func check():
	var state=root.get_node("GameState")
	var guard=preload("res://tests/state_guard.gd").new()
	guard.capture(state)
	var scene=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene._start_run(12121)
	await process_frame
	for item in state._equipment_catalog:
		if item.category!="weapon":continue
		if state.run_data.inventory.size()>=10:state.run_data.inventory.pop_front()
		var id=state.add_item(item.id)
		assert(state.equip_item(id))
		scene._update_hero_animation()
		assert(scene.equipment_attachment.visual.visible)
		assert(scene.equipment_attachment.visual.texture.resource_path==item.world_sprite)
	assert(state.unequip_slot("weapon"))
	scene._update_hero_animation()
	assert(not scene.equipment_attachment.visual.visible)
	scene._show_skill_tree()
	await process_frame
	assert(scene.menu_layer!=null)
	print("ART_BINDING_PASS: 80 equipment swaps via GameState, unequip, skill view")
	for sound in [scene.ambient_player,scene.combat_sfx_player,scene.ability_sfx_player]:
		if is_instance_valid(sound):
			sound.stop()
			sound.stream=null
	await create_timer(.5).timeout
	scene.queue_free()
	await process_frame
	guard.restore()
	quit()
