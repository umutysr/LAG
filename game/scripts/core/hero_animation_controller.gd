extends RefCounted
class_name LAGHeroAnimationController

const ASSET_ROOT := "res://assets/characters/player/hero_v3/"
const CLIP_METADATA := "res://assets/characters/player/hero_v3/metadata/turnbased_clips.json"
const DIRECTIONS: Array[String] = ["n", "ne", "e", "se", "s", "sw", "w", "nw"]
const WALK_WORLD_SPEED := 128.0
static var _shared_sprite_frames: SpriteFrames
static var _shared_clip_metadata: Dictionary = {}
static var _shared_clip_atlases: Dictionary = {}

var sprite: AnimatedSprite2D
var clip_metadata: Dictionary = {}
var active_clip := ""
var active_direction := "s"
var current_event_frame := -1
var action_locked := false

func configure(target_sprite: AnimatedSprite2D) -> void:
	sprite = target_sprite
	if _shared_clip_metadata.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CLIP_METADATA))
		if parsed is Dictionary: _shared_clip_metadata = parsed
	clip_metadata = _shared_clip_metadata
	if _shared_sprite_frames == null: _shared_sprite_frames = _build_sprite_frames()
	sprite.sprite_frames = _shared_sprite_frames

func _build_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for direction: String in DIRECTIONS:
		var idle_fps := float(clip_metadata.get("idle_*direction", {}).get("fps", 2.4))
		_add_clip(frames, "idle", direction, idle_fps, true)
		_add_clip(frames, "walk", direction, 24.0, true)
		_add_clip(frames, "run", direction, 18.0, true)
		for clip: String in ["unarmed_attack_1", "unarmed_attack_2", "unarmed_attack_3", "sword_attack_1", "heavy_attack_1", "dagger_attack_1", "bow_attack", "staff_attack", "spell_cast", "hit_reaction", "death"]:
			var fps := float(clip_metadata.get(clip + "_*direction", {}).get("fps", 15.0))
			_add_clip(frames, clip, direction, fps, false)
	# Innate casts use the hero's own hand and body poses. No hero_v2 body texture
	# is inserted into a hero_v3 animation; ability identifiers remain in saves.
	return frames

func _add_clip(frames: SpriteFrames, clip: String, direction: String, fps: float, loop: bool) -> void:
	var animation_name := clip + "_" + direction
	var asset_clip := "idle_calm" if clip == "idle" else clip
	var atlas_path := ASSET_ROOT + "atlases/" + asset_clip + ".png"
	var folder := ASSET_ROOT + asset_clip + "/" + direction
	if frames.has_animation(animation_name):
		return
	var use_atlas := ResourceLoader.exists(atlas_path)
	if not use_atlas and not ResourceLoader.exists(folder + "/frame_00.png"): return
	if use_atlas and not _shared_clip_atlases.has(clip):
		_shared_clip_atlases[clip] = ResourceLoader.load(atlas_path, "Texture2D", ResourceLoader.CACHE_MODE_REUSE)
	frames.add_animation(animation_name)
	frames.set_animation_loop(animation_name, loop)
	frames.set_animation_speed(animation_name, fps)
	var direction_index := DIRECTIONS.find(direction)
	for index: int in range(12):
		if use_atlas:
			var atlas_frame := AtlasTexture.new()
			atlas_frame.atlas = _shared_clip_atlases[clip] as Texture2D
			atlas_frame.region = Rect2(index * 96, direction_index * 96, 96, 96)
			frames.add_frame(animation_name, atlas_frame)
		else:
			var path := "%s/frame_%02d.png" % [folder, index]
			if not ResourceLoader.exists(path): break
			frames.add_frame(animation_name, load(path) as Texture2D)

func play_locomotion(direction: String, moving: bool, move_speed: float) -> void:
	if action_locked or not is_instance_valid(sprite): return
	active_direction = direction if direction in DIRECTIONS else "s"
	var animation := ("walk_" if moving else "idle_") + active_direction
	if not sprite.sprite_frames.has_animation(animation): animation = "idle_s"
	if sprite.animation != animation:
		sprite.play(animation)
	elif not sprite.is_playing():
		# Intermediate turn boundaries pause on a planted-foot pose. Resume that
		# same gait phase instead of restarting the walk clip for every tile.
		sprite.play()
	sprite.speed_scale = clampf(move_speed / WALK_WORLD_SPEED, 0.5, 1.5) if moving else 1.0
	active_clip = animation

func play_run(direction: String) -> void:
	if action_locked or not is_instance_valid(sprite): return
	active_direction = direction if direction in DIRECTIONS else "s"
	var animation := "run_" + active_direction
	if not sprite.sprite_frames.has_animation(animation):
		play_locomotion(active_direction, true, WALK_WORLD_SPEED)
		return
	if sprite.animation != animation or not sprite.is_playing(): sprite.play(animation)
	sprite.speed_scale = 1.0
	active_clip = animation

func begin_attack(animation_type: String, combo_stage: int, direction: String) -> Dictionary:
	var clip := "unarmed_attack_%d" % clampi(combo_stage, 1, 3)
	match animation_type:
		"warrior": clip = "sword_attack_1"
		"heavy_melee": clip = "heavy_attack_1"
		"assassin": clip = "dagger_attack_1"
		"archer": clip = "bow_attack"
		"mage": clip = "staff_attack"
	return _play_action_clip(clip, direction)

func can_play_attack(animation_type: String, combo_stage: int, direction: String) -> bool:
	var clip := "unarmed_attack_%d" % clampi(combo_stage, 1, 3)
	match animation_type:
		"warrior": clip = "sword_attack_1"
		"heavy_melee": clip = "heavy_attack_1"
		"assassin": clip = "dagger_attack_1"
		"archer": clip = "bow_attack"
		"mage": clip = "staff_attack"
	var dir := direction if direction in DIRECTIONS else "s"
	var animation := clip + "_" + dir
	return is_instance_valid(sprite) and sprite.sprite_frames.has_animation(animation) and sprite.sprite_frames.get_frame_count(animation) > 0

func begin_ability(ability_id: String, direction: String, animation_type: String) -> Dictionary:
	var clip := "unarmed_attack_1"
	if ability_id.begins_with("M") and animation_type == "unarmed": clip = "spell_cast"
	match animation_type:
		"warrior": clip = "sword_attack_1"
		"heavy_melee": clip = "heavy_attack_1"
		"assassin": clip = "dagger_attack_1"
		"archer": clip = "bow_attack"
		"mage": clip = "staff_attack"
	# The level and ID affect mechanics/VFX; the hero body remains the same v3.
	return _play_action_clip(clip, direction)

func _play_action_clip(clip: String, direction: String) -> Dictionary:
	if not is_instance_valid(sprite): return {}
	active_direction = direction if direction in DIRECTIONS else "s"
	var animation := clip + "_" + active_direction
	if not sprite.sprite_frames.has_animation(animation):
		push_warning("Directional hero clip missing: " + animation)
		return {}
	if sprite.sprite_frames.get_frame_count(animation) <= 0:
		push_warning("Directional hero clip is empty: " + animation)
		return {}
	sprite.speed_scale = 1.0
	sprite.play(animation)
	active_clip = animation
	action_locked = true
	current_event_frame = int(clip_metadata.get(clip + "_*direction", {}).get("release_frame" if clip in ["bow_attack", "staff_attack", "spell_cast"] else "contact_frame", 6))
	return _timing_for_clip(clip)

func _timing_for_clip(clip: String) -> Dictionary:
	var data: Dictionary = clip_metadata.get(clip + "_*direction", {})
	var fps := float(data.get("fps", 15.0))
	var count := int(data.get("frame_count", 12))
	var event_frame := int(data.get("release_frame" if clip in ["bow_attack", "staff_attack", "spell_cast"] else "contact_frame", 6))
	return {"windup": float(event_frame) / fps, "recovery": float(maxi(0, count - event_frame - 1)) / fps,
		"event_time": float(event_frame) / fps, "event_frame": event_frame,
		"contact_frame": int(data.get("contact_frame", event_frame)), "release_frame": int(data.get("release_frame", event_frame)),
		"fps": fps, "frame_count": count, "duration": float(count) / fps, "animation": clip}

func set_hit(direction: String) -> void:
	_play_reaction("hit_reaction", direction, 15.0)

func set_death(direction: String) -> void:
	_play_reaction("death", direction, 12.0)

func _play_reaction(name: String, direction: String, fps: float) -> void:
	if not is_instance_valid(sprite): return
	active_direction = direction if direction in DIRECTIONS else active_direction
	var animation := name + "_" + active_direction
	if not sprite.sprite_frames.has_animation(animation):
		push_warning("Directional reaction clip missing: " + animation)
		return
	sprite.speed_scale = fps / sprite.sprite_frames.get_animation_speed(animation)
	sprite.play(animation)
	active_clip = animation
	action_locked = true

func finish_action() -> void:
	action_locked = false

func current_attachments() -> Dictionary:
	return LAGHeroVisualProfile.attachments_for(active_direction)
