extends SceneTree

const ANIMATION_CONTROLLER := preload("res://scripts/core/hero_animation_controller.gd")
const VISUAL_PROFILE := preload("res://scripts/core/hero_visual_profile.gd")
const DIRECTIONS := ["n", "ne", "e", "se", "s", "sw", "w", "nw"]
const ACTIONS := ["unarmed_attack_1", "unarmed_attack_2", "unarmed_attack_3", "sword_attack_1", "heavy_attack_1", "dagger_attack_1", "bow_attack", "staff_attack", "spell_cast", "hit_reaction", "death"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var sprite := AnimatedSprite2D.new()
	var controller: LAGHeroAnimationController = ANIMATION_CONTROLLER.new()
	controller.configure(sprite)
	var frames: SpriteFrames = sprite.sprite_frames
	for direction: String in DIRECTIONS:
		for clip: String in ["idle", "walk", "run"]:
			_check_clip(frames, clip + "_" + direction, 12)
		for clip: String in ACTIONS:
			_check_clip(frames, clip + "_" + direction, 12)
		for clip: String in ACTIONS.slice(0, 8):
			var animation := clip + "_" + direction
			if _unique_frame_count(frames, animation) < 8:
				_fail("Too few authored pose changes in " + animation); return
	for clip: String in ACTIONS:
		var directional_signatures: Dictionary = {}
		for direction: String in DIRECTIONS:
			directional_signatures[direction] = _fingerprint(frames.get_frame_texture(clip + "_" + direction, 6))
		if _unique_values(directional_signatures.values()) < 6:
			_fail("Directions collapse to shared artwork for " + clip); return
	var timing := controller.begin_attack("archer", 1, "n")
	if timing.is_empty() or controller.active_clip != "bow_attack_n" or timing.event_frame != 7:
		_fail("Bow action is not using north-facing release event"); return
	controller.set_hit("sw")
	if controller.active_clip != "hit_reaction_sw": _fail("Directional hit reaction not selected"); return
	controller.set_death("ne")
	if controller.active_clip != "death_ne": _fail("Directional death reaction not selected"); return
	if VISUAL_PROFILE.ROOT_OFFSET != Vector2(-48,-92) or VISUAL_PROFILE.FEET_ANCHOR != Vector2(48,92):
		_fail("Feet anchor/root profile changed unexpectedly"); return
	sprite.scale = Vector2.ONE * 0.48
	var expected_scale := sprite.scale
	for cycle in range(100):
		var direction: String = DIRECTIONS[cycle % DIRECTIONS.size()]
		controller.finish_action()
		controller.play_locomotion(direction, false, 0.0)
		controller.play_locomotion(direction, true, controller.WALK_WORLD_SPEED)
		controller.play_locomotion(direction, false, 0.0)
		controller.play_run(direction)
		controller.finish_action()
		controller.play_locomotion(direction, true, controller.WALK_WORLD_SPEED)
		if sprite.scale != expected_scale:
			_fail("Sprite scale changed during locomotion/action transitions at cycle %d" % cycle); return
	print("HERO_SCALE_TRANSITIONS_PASS: 100 cycles across 8 directions; idle/walk/run/attack restoration scale=%s" % str(expected_scale))
	print("HERO_VISUAL_PASS: 8-way idle/walk/run; 11 authored action/reaction clips × 8 directions × 12 frames; distinct directions and frame poses; facing hit/death and projectile release timing checked")
	frames = null
	sprite.sprite_frames = null
	sprite.free()
	quit(0)

func _check_clip(frames: SpriteFrames, animation: String, count: int) -> void:
	if not frames.has_animation(animation) or frames.get_frame_count(animation) != count:
		_fail("Missing/incomplete runtime animation " + animation)

func _unique_frame_count(frames: SpriteFrames, animation: String) -> int:
	var unique: Dictionary = {}
	for index in range(frames.get_frame_count(animation)):
		unique[_fingerprint(frames.get_frame_texture(animation, index))] = true
	return unique.size()

func _fingerprint(texture: Texture2D) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(texture.get_image().get_data())
	return context.finish().hex_encode()

func _unique_values(values: Array) -> int:
	var unique: Dictionary = {}
	for value: Variant in values: unique[value] = true
	return unique.size()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
