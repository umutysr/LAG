extends RefCounted
class_name LAGHeroAnimationController

const ASSET_ROOT := "res://assets/characters/player/hero_v3/"
const PROFILE_PATH := "res://assets/characters/player/hero_v3/metadata/processed_clips.json"
const PROFILE_DATA_PATH := "res://resources/catalogs/hero_animation_profiles.json"

var sprite: AnimatedSprite2D
var clip_metadata: Dictionary = {}
var active_clip := ""
var active_direction := "s"

func configure(target_sprite: AnimatedSprite2D) -> void:
	sprite = target_sprite
	_build_sprite_frames()
	_load_metadata()

func _load_metadata() -> void:
	for path: String in [PROFILE_PATH, PROFILE_DATA_PATH]:
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			clip_metadata.merge(parsed, true)

func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for direction: String in ["n", "ne", "e", "se", "s", "sw", "w", "nw"]:
		var source_direction := direction
		if not _clip_exists("walk", source_direction):
			source_direction = _closest_locomotion_direction(direction)
		_add_clip(frames, "walk", source_direction, 24, true, direction)
		var run_direction := direction
		if not _clip_exists("run", run_direction):
			run_direction = _closest_locomotion_direction(direction)
		if _clip_exists("run", run_direction):
			_add_clip(frames, "run", run_direction, 18, true, direction)
		var idle_animation := "idle_" + direction
		frames.add_animation(idle_animation)
		frames.set_animation_loop(idle_animation, true)
		frames.set_animation_speed(idle_animation, 12.0)
		for frame_index: int in range(12):
			var has_directional_idle := _clip_exists("idle", source_direction)
			var texture := _load_frame("idle", source_direction if has_directional_idle else "s", frame_index if has_directional_idle else 0)
			if texture == null:
				texture = _load_frame("walk", source_direction, 0)
			if texture != null:
				frames.add_frame(idle_animation, texture)
	var attack_clips := [
		"unarmed_attack_1_e", "unarmed_attack_2_e", "unarmed_attack_3_e",
		"sword_attack_1_e", "heavy_attack_1_e", "dagger_attack_1_e",
		"bow_attack_e", "staff_attack_e",
		"hit_reaction_s", "death_s",
	]
	for clip_id: String in attack_clips:
		var parts := clip_id.split("_")
		var direction := parts[-1]
		var name := "_".join(parts.slice(0, parts.size() - 1))
		var attack_fps := 15.0 if name == "heavy_attack_1" else (12.0 if name == "death" else (21.0 if name == "dagger_attack_1" else 18.0))
		_add_clip(frames, name, direction, attack_fps, false)
	# Symmetric horizontal motion is appropriate for this equipment-free hero.
	for name: String in ["unarmed_attack_1", "unarmed_attack_2", "unarmed_attack_3", "sword_attack_1", "heavy_attack_1", "dagger_attack_1", "bow_attack", "staff_attack"]:
		_add_mirrored_clip(frames, name + "_e", name + "_w")
	# Ability identifiers and legacy ability-pose resources remain stable for saves.
	# They keep their existing authored skill pose while all base locomotion and
	# weapon attacks use the reconstructed hero_v3 body.
	var base_start := frames.get_frame_texture("unarmed_attack_1_e", 0)
	var base_windup := frames.get_frame_texture("unarmed_attack_1_e", 2)
	var base_follow := frames.get_frame_texture("unarmed_attack_2_e", 8)
	var base_recovery := frames.get_frame_texture("unarmed_attack_1_e", 11)
	for prefix: String in ["A", "W", "S", "M"]:
		for number: int in range(1, 11):
			var ability_id := "%s%02d" % [prefix, number]
			var pose_path := "res://assets/characters/player/hero_v2/ability_levels/%s_L1.png" % ability_id
			if not ResourceLoader.exists(pose_path):
				continue
			var animation := "ability_" + ability_id
			frames.add_animation(animation)
			frames.set_animation_speed(animation, 6.0)
			frames.set_animation_loop(animation, false)
			frames.add_frame(animation, base_start)
			frames.add_frame(animation, base_windup)
			frames.add_frame(animation, load(pose_path) as Texture2D)
			frames.add_frame(animation, base_follow)
			frames.add_frame(animation, base_recovery)
	sprite.sprite_frames = frames

func _clip_exists(name: String, direction: String) -> bool:
	return DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(ASSET_ROOT + name + "/" + direction))

func _closest_locomotion_direction(direction: String) -> String:
	if direction in ["w", "sw", "nw"]:
		return {"w": "e", "sw": "se", "nw": "ne"}.get(direction, "s")
	return direction

func _load_frame(name: String, direction: String, frame_index: int) -> Texture2D:
	var path := "%s%s/%s/frame_%02d.png" % [ASSET_ROOT, name, direction, frame_index]
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

func _add_clip(frames: SpriteFrames, name: String, direction: String, fps: float, loop: bool, animation_direction := "") -> void:
	var animation_name := name + "_" + (animation_direction if not animation_direction.is_empty() else direction)
	if frames.has_animation(animation_name):
		return
	frames.add_animation(animation_name)
	frames.set_animation_loop(animation_name, loop)
	frames.set_animation_speed(animation_name, fps)
	var frame_count := 12
	for index: int in range(frame_count):
		var texture := _load_frame(name, direction, index)
		if texture == null:
			break
		frames.add_frame(animation_name, texture)

func _add_mirrored_clip(frames: SpriteFrames, source_animation: String, destination_animation: String) -> void:
	if frames.has_animation(destination_animation) or not frames.has_animation(source_animation):
		return
	frames.add_animation(destination_animation)
	frames.set_animation_loop(destination_animation, false)
	frames.set_animation_speed(destination_animation, frames.get_animation_speed(source_animation))
	for index: int in range(frames.get_frame_count(source_animation)):
		var source := frames.get_frame_texture(source_animation, index)
		var image := source.get_image()
		image.flip_x()
		frames.add_frame(destination_animation, ImageTexture.create_from_image(image))

func play_locomotion(direction: String, moving: bool, move_speed: float) -> void:
	if not is_instance_valid(sprite):
		return
	active_direction = direction
	var animation := ("walk_" if moving else "idle_") + direction
	if not sprite.sprite_frames.has_animation(animation):
		animation = "walk_" + _closest_locomotion_direction(direction)
	if sprite.animation != animation or not sprite.is_playing():
		sprite.play(animation)
	# The 12-frame cycle is timed against measured world velocity (165 px/s).
	sprite.speed_scale = clampf(move_speed / 165.0, 0.85, 1.25) if moving else 1.0
	active_clip = animation

func play_run(direction: String) -> void:
	if not is_instance_valid(sprite):
		return
	var animation := "run_" + direction
	if not sprite.sprite_frames.has_animation(animation):
		play_locomotion(direction, true, 165.0)
		return
	if sprite.animation != animation or not sprite.is_playing():
		sprite.play(animation)
	sprite.speed_scale = 1.0
	active_clip = animation
	active_direction = direction

func begin_attack(animation_type: String, combo_stage: int, direction: String) -> Dictionary:
	if not is_instance_valid(sprite):
		return {}
	var clip := "unarmed_attack_%d" % combo_stage
	match animation_type:
		"warrior": clip = "sword_attack_1"
		"heavy_melee": clip = "heavy_attack_1"
		"assassin": clip = "dagger_attack_1"
		"archer": clip = "bow_attack"
		"mage": clip = "staff_attack"
	var clip_direction := "w" if direction in ["w", "sw", "nw"] else "e"
	var animation := clip + "_" + clip_direction
	if not sprite.sprite_frames.has_animation(animation):
		animation = clip + "_e"
	sprite.play(animation)
	active_clip = animation
	active_direction = direction
	var timings := _timing_for_clip(clip)
	return timings

func _timing_for_clip(clip: String) -> Dictionary:
	var attack_data: Dictionary = clip_metadata.get("attacks", {}).get(clip, {})
	var fps := float(attack_data.get("fps", 18.0))
	var contact_frame := int(attack_data.get("contact_frame", 6))
	var release_frame := int(attack_data.get("release_frame", contact_frame))
	var count := int(attack_data.get("frame_count", 12))
	var event_frame := release_frame if clip in ["bow_attack", "staff_attack"] else contact_frame
	return {
		"windup": maxf(0.08, float(event_frame) / fps),
		"recovery": maxf(0.08, float(count - contact_frame - 1) / fps),
		"event_time": maxf(0.08, float(event_frame) / fps),
		"contact_frame": contact_frame,
		"release_frame": release_frame,
		"fps": fps,
		"animation": clip,
	}

func set_hit(direction: String) -> void:
	_play_one_shot("hit_reaction", "s", direction, 18.0)

func set_death(direction: String) -> void:
	_play_one_shot("death", "s", direction, 12.0)

func _play_one_shot(name: String, authored_direction: String, direction: String, fps: float) -> void:
	var animation := name + "_" + authored_direction
	if sprite.sprite_frames.has_animation(animation):
		sprite.play(animation)
		sprite.speed_scale = fps / sprite.sprite_frames.get_animation_speed(animation)
		active_clip = animation
		active_direction = direction

func current_attachments() -> Dictionary:
	return LAGHeroVisualProfile.attachments_for(active_direction)
