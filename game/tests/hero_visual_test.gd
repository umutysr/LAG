extends SceneTree

const ANIMATION_CONTROLLER := preload("res://scripts/core/hero_animation_controller.gd")
const VISUAL_PROFILE := preload("res://scripts/core/hero_visual_profile.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var sprite := AnimatedSprite2D.new()
	var controller := ANIMATION_CONTROLLER.new() as LAGHeroAnimationController
	controller.configure(sprite)
	var frames: SpriteFrames = sprite.sprite_frames
	for direction: String in ["n", "ne", "e", "se", "s", "sw", "w", "nw"]:
		_check_clip(frames, "walk_" + direction, 12)
		_check_clip(frames, "run_" + direction, 12)
		_check_clip(frames, "idle_" + direction, 12)
	for animation: String in ["unarmed_attack_1_e", "unarmed_attack_2_e", "unarmed_attack_3_e", "sword_attack_1_e", "heavy_attack_1_e", "dagger_attack_1_e", "bow_attack_e", "staff_attack_e", "hit_reaction_s", "death_s"]:
		_check_clip(frames, animation, 12)
		var fingerprints: Array[String] = []
		for index: int in range(12):
			fingerprints.append(_fingerprint(frames.get_frame_texture(animation, index)))
		if fingerprints.size() != _unique_count(fingerprints):
			_fail("Repeated authored frame in " + animation)
	var styles := ["unarmed_attack_1_e", "sword_attack_1_e", "heavy_attack_1_e", "dagger_attack_1_e", "bow_attack_e", "staff_attack_e"]
	var contact_fingerprints: Array[String] = []
	for style: String in styles:
		contact_fingerprints.append(_fingerprint(frames.get_frame_texture(style, 7)))
	if _unique_count(contact_fingerprints) != styles.size():
		_fail("Weapon combat styles do not have distinct authored body frames")
	var expected_contacts := {"unarmed_attack_1":7,"unarmed_attack_2":7,"unarmed_attack_3":6,"sword_attack_1":7,"heavy_attack_1":8,"dagger_attack_1":5,"bow_attack":7,"staff_attack":7}
	for clip: String in expected_contacts:
		var timing := controller._timing_for_clip(clip)
		var contact: int = int(timing.release_frame) if clip in ["bow_attack", "staff_attack"] else int(timing.contact_frame)
		if contact != int(expected_contacts[clip]):
			_fail("Animation event frame mismatch for " + clip)
	if VISUAL_PROFILE.ROOT_OFFSET != Vector2(-48,-92) or VISUAL_PROFILE.FEET_ANCHOR != Vector2(48,92):
		_fail("Feet anchor/root profile changed unexpectedly")
	print("HERO_VISUAL_PASS: 8 walk, 8 run, 8 idle directions; 10 authored reaction/weapon clips × 12 distinct frames; 6 weapon styles visually distinct; event frames and root/feet anchor verified")
	controller.sprite = null
	sprite.sprite_frames = null
	sprite.free()
	frames = null
	controller = null
	quit(0)

func _check_clip(frames: SpriteFrames, animation: String, count: int) -> void:
	if not frames.has_animation(animation):
		_fail("Missing runtime animation " + animation)
		return
	if frames.get_frame_count(animation) != count:
		_fail("Wrong runtime frame count in " + animation)

func _unique_count(values: Array[String]) -> int:
	var unique := {}
	for value: String in values:
		unique[value] = true
	return unique.size()

func _fingerprint(texture: Texture2D) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(texture.get_image().get_data())
	return context.finish().hex_encode()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
