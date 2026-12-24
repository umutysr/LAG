extends Node2D

@export var title_mode: bool = false

const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")
const NAVIGATION_SCRIPT := preload("res://scripts/core/player_navigation.gd")
const HERO_TEXTURE := preload("res://assets/characters/player/hero_v3/hero_portrait.png")
const MENU_TEXTURE := preload("res://assets/menu/dungeon_menu.png")
const MENU_HERO_TEXTURE := preload("res://assets/menu/menu_hero.png")
const FALLEN_CLOAK_TEXTURE := preload("res://assets/menu/fallen_cloak.png")
const MENU_CHAIN_LEFT := preload("res://assets/menu/menu_chains_left.png")
const MENU_CHAIN_RIGHT := preload("res://assets/menu/menu_chains_right.png")
const MENU_FONT := preload("res://assets/fonts/NotoSerif.ttf")
const CINZEL_FONT := preload("res://assets/fonts/Cinzel.ttf")
const MENU_THEME := preload("res://assets/audio/menu/main_theme.ogg")
const DEATH_THEME := preload("res://assets/audio/menu/death_theme.ogg")
const MENU_AMBIENCE := preload("res://assets/audio/menu/menu_ambience.ogg")
const AWAKENING_BREATH := preload("res://assets/audio/menu/awakening_breath.wav")
const HERO_ANIMATION_CONTROLLER := preload("res://scripts/core/hero_animation_controller.gd")
const HERO_VISUAL_PROFILE := preload("res://scripts/core/hero_visual_profile.gd")
const EQUIPMENT_ATTACHMENT := preload("res://scripts/core/equipment_attachment.gd")
const ABILITY_PROFILES_PATH := "res://resources/catalogs/ability_animation_profiles.json"
const FLOOR_SCRIPT := preload("res://scripts/dungeon_floor.gd")
const FLOOR_MANAGER := preload("res://scripts/core/floor_manager.gd")
const Plan := preload("res://scripts/vault/layout.gd")
const Bridge := preload("res://scripts/vault/bridge.gd")
const DESCENT_STORIES_PATH := "res://resources/story/descent_stories.json"
const SUPPORT_ABILITY_EFFECTS := {"A06":"veil","A08":"focus","A10":"storm","W03":"rage","W05":"guard","W07":"roar","W09":"wall","S03":"veil","S05":"clone","S06":"smoke","M06":"shell","M10":"time"}
const COMBAT_SCRIPT := preload("res://scripts/core/combat_controller.gd")
const TARGET_SELECTOR := preload("res://scripts/core/target_selector.gd")
const WEAPON_PROFILE := preload("res://scripts/core/weapon_profile.gd")
const PROJECTILE_SCRIPT := preload("res://scripts/core/projectile.gd")
const TURN_MANAGER_SCRIPT := preload("res://scripts/core/turn_manager.gd")
const TURN_EFFECTS_SCRIPT := preload("res://scripts/core/turn_effect_manager.gd")
const BG_TEXTURE := preload("res://assets/environments/dungeon/forgotten_dungeon_bg.png")
const FLOOR_ATLAS := preload("res://assets/environments/dungeon/tiles/modular_atlas.png")
const WORLD_LIMIT := Vector2(3200.0, 3200.0)
const MIN_CAMERA_COLUMNS := 9.0
const MAX_CAMERA_COLUMNS := 11.0
const DEFAULT_CAMERA_COLUMNS := 10.0
const HERO_SPRITE_SCALE := 0.48
const WALK_WORLD_SPEED := 128.0
var room_size := Vector2(480.0, 854.0)
func _hero_home() -> Vector2:
    if is_instance_valid(dungeon) and not dungeon.room_centers.is_empty():
        if dungeon.floor_number == 1 and not dungeon.rooms.is_empty():
            var room: Rect2i = dungeon.rooms[0]
            return dungeon.cell_to_world_center(room.position + Vector2i(room.size.x / 2, room.size.y - 3))
        return dungeon.nearest_room_center(0)
    return Vector2(384.0,384.0)

var player: Node2D
var game_camera: Camera2D
var gameplay_initialized: bool = false
var new_character_name: String = "Gezgin"
var hero_sprite: AnimatedSprite2D
var hero_animation_controller: LAGHeroAnimationController
var equipment_attachment: LAGEquipmentAttachment
var navigation: LAGPlayerNavigation
var combat_controller: LAGCombatController
var turn_manager: LAGTurnManager
var turn_effects: LAGTurnEffectManager = TURN_EFFECTS_SCRIPT.new()
var dungeon: LAGDungeonFloor
var game_backdrop_layer: CanvasLayer
var game_atmosphere_layer: CanvasLayer
var fog_overlay: ColorRect
var menu_backdrop: TextureRect
var torch_lights: Array[PointLight2D] = []
var ambient_player: AudioStreamPlayer
var menu_music_player: AudioStreamPlayer
var menu_ambience_player: AudioStreamPlayer
var menu_music_solo_mode: bool = false
var menu_ambience_layers: Array[AudioStreamPlayer] = []
var menu_ambience_delays: Array[float] = []
var ability_sfx_player: AudioStreamPlayer
var combat_sfx_player: AudioStreamPlayer
var enemy_nodes: Array[DungeonEnemy] = []
var projectile_nodes: Array[LAGCombatProjectile] = []
var loot_nodes: Array[Node2D] = []
var floor_number := 1
var floor_state: Dictionary = {}
var stairs_requested := false
var stairs_prompt_open := false
var pending_door_interaction := Vector2i(-1, -1)
var save_timer := 0.0
var spatial_timer := 0.0
var enemy_spatial_buckets: Dictionary = {}
var hud: Control
var menu_layer: Control
var _menu_motion_tweens: Array[Tween] = []
var _menu_transition_locked := false
var _transition_canvas: CanvasLayer
var health_bar: ProgressBar
var mana_bar: ProgressBar
var experience_bar: ProgressBar
var floor_label: Label
var vault_key_indicator: TextureRect
var status_label: Label
var hero_name_label: Label
var ability_buttons: Array[Button] = []
var action_icon_nodes: Dictionary = {}
var action_label_nodes: Dictionary = {}
var action_hold_timers: Dictionary = {}
var quick_potion_button: Button
var attack_button: Button
var inventory_button: Button
var move_dir := Vector2.ZERO
var facing := Vector2.UP
var hp := 100.0
var mana := 100.0
var kills := 0
var combo_stage := 0
var combo_window := 0.0
var attack_duration := 0.0
var dash_time := 0.0
var dash_cooldown := 0.0
var invulnerable := 0.0
var ability_cooldowns: Dictionary = {}
var running := false
var paused := false
var game_over := false
var completed_story_archive: Array = []
var old_y := 0.0
var ability_animation_profiles: Dictionary = {}
var ability_animation_id := ""
var ability_animation_level := 1
var ability_animation_elapsed := 0.0
var ability_animation_event_time := 0.0
var ability_animation_end_time := 0.0
var ability_animation_event_fired := false
var ability_animation_event_frame := 6
var passive_fx: Sprite2D
var passive_animation_id := ""
var passive_animation_elapsed := 0.0
var passive_animation_duration := 0.0
var passive_event_last_time: Dictionary = {}
var passive_move_event_time := 0
var damage_number_counter := 0
var hit_reaction_time := 0.0
signal player_action_animation_finished
var pending_attack_enemy: DungeonEnemy
var pending_attack_profile: Dictionary = {}
var attack_contact_time := 0.0
var attack_animation_time := 0.0
var attack_contact_done := false
var attack_contact_frame := 6
var attack_expected_animation := ""
var attack_waiting_projectile := false
var attack_action_active := false
var auto_walk := false
var attack_after_approach := false
var pending_player_command: Dictionary = {}
var manual_escape_step := false
enum HeroVisualState { IDLE, MOVING, ATTACKING, CASTING, HIT_REACTION, DYING, DEAD }
var hero_visual_state := HeroVisualState.IDLE
var hero_step_paused := false
var player_step_tween_active := false
var ability_cooldown_started_id := ""
var dash_used_this_action := false
var _light_update_elapsed := 0.0
var _last_shadow_position := Vector2(INF, INF)
var _last_shadow_state := ""
var _last_debug_state := false
var _last_hud_hp := -INF
var _last_hud_mana := -INF
var _last_discovery_cell := Vector2i(-1, -1)
var _touch_points: Dictionary = {}
var _pinch_active := false
var _pinch_start_distance := 0.0
var _pinch_start_columns := DEFAULT_CAMERA_COLUMNS

func _ready() -> void:
    y_sort_enabled = true
    get_viewport().transparent_bg = false
    RenderingServer.set_default_clear_color(Color("#071019"))
    room_size = get_viewport_rect().size
    _apply_frame_limit()
    get_viewport().size_changed.connect(_on_viewport_resized)
    if title_mode:
        _show_main_menu()
    else:
        _initialize_gameplay()

func _initialize_gameplay() -> void:
    if gameplay_initialized: return
    gameplay_initialized = true
    _load_ability_animation_profiles()
    _build_world()
    _build_player()
    _build_hud()
    _layout_for_viewport()

func _exit_tree() -> void:
    # Stop stream playback before the scene releases its audio players. This
    # keeps WAV playback references from surviving test and scene teardown.
    for audio_player: AudioStreamPlayer in [ambient_player, ability_sfx_player, combat_sfx_player, menu_music_player, menu_ambience_player]:
        if is_instance_valid(audio_player):
            audio_player.stop()
            audio_player.stream = null
            audio_player.queue_free()
    for ambience_layer: AudioStreamPlayer in menu_ambience_layers:
        if is_instance_valid(ambience_layer):
            ambience_layer.stop()
            ambience_layer.stream = null
            ambience_layer.queue_free()

func _build_world() -> void:
    # Android's native surface can expose its light window background in
    # uncovered parts of the procedural map. Keep dungeon voids consistently
    # dark across host and device renderers.
    RenderingServer.set_default_clear_color(Color("#020305"))
    var void_layer := CanvasLayer.new()
    void_layer.name = "DungeonVoid"
    void_layer.layer = -2
    add_child(void_layer)
    var void_fill := ColorRect.new()
    void_fill.color = Color("#020305")
    void_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    void_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    void_layer.add_child(void_fill)
    game_backdrop_layer = CanvasLayer.new()
    game_backdrop_layer.layer = -1
    add_child(game_backdrop_layer)
    menu_backdrop = TextureRect.new()
    menu_backdrop.texture = BG_TEXTURE
    menu_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    menu_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
    menu_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    menu_backdrop.modulate = Color(0.65,0.7,0.75,1)
    game_backdrop_layer.add_child(menu_backdrop)
    dungeon = FLOOR_SCRIPT.new() as LAGDungeonFloor
    dungeon.generate(1,false)
    dungeon.z_index = -10
    add_child(dungeon)
    var world_tint := CanvasModulate.new()
    world_tint.name = "DungeonAmbientTint"
    world_tint.color = Color(0.82,0.86,0.89,1.0)
    add_child(world_tint)
    game_atmosphere_layer = CanvasLayer.new()
    game_atmosphere_layer.layer = 1
    add_child(game_atmosphere_layer)
    fog_overlay = ColorRect.new()
    fog_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fog_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fog_overlay.color = Color.WHITE
    var fog_shader := Shader.new()
    fog_shader.code = "shader_type canvas_item; uniform vec4 fog_tint : source_color = vec4(0.42,0.44,0.46,1.0); void fragment(){ vec2 p=UV*vec2(3.2,5.4); float n=sin(p.x*2.1+TIME*0.18)*sin(p.y*1.7-TIME*0.12)+sin(p.x*0.8-TIME*0.08)*0.3; float bands=smoothstep(-0.6,0.65,n); float a=(0.035+bands*0.025); COLOR=vec4(fog_tint.rgb,a); }"
    var fog_material := ShaderMaterial.new()
    fog_material.shader = fog_shader
    fog_overlay.material = fog_material
    game_atmosphere_layer.add_child(fog_overlay)
    ambient_player = AudioStreamPlayer.new()
    ambient_player.bus = "Ambience"
    var ambience := load("res://assets/audio/ambience/forgotten_dungeon_loop.wav") as AudioStreamWAV
    ambience.loop_mode = AudioStreamWAV.LOOP_FORWARD
    ambience.loop_begin = 0
    ambience.loop_end = ambience.data.size() / 2
    ambient_player.stream = ambience
    ambient_player.volume_db = -20.0
    add_child(ambient_player)
    ambient_player.play()
    ability_sfx_player = AudioStreamPlayer.new()
    ability_sfx_player.bus = "SFX"
    ability_sfx_player.volume_db = -7.0
    add_child(ability_sfx_player)
    combat_sfx_player = AudioStreamPlayer.new()
    combat_sfx_player.bus = "SFX"
    combat_sfx_player.volume_db = -8.0
    add_child(combat_sfx_player)

func _build_player() -> void:
    player = Node2D.new()
    player.position = _hero_home()
    player.z_index = 0
    add_child(player)
    hero_sprite = AnimatedSprite2D.new()
    hero_animation_controller = HERO_ANIMATION_CONTROLLER.new() as LAGHeroAnimationController
    hero_animation_controller.configure(hero_sprite)
    # The source silhouette is about 74 px tall in its 96 px canvas. At 0.48x
    # it stays close to one tile high while the authored foot anchor remains
    # aligned with the navigation root in every animation.
    hero_sprite.scale = Vector2.ONE * HERO_SPRITE_SCALE
    hero_sprite.centered = false
    hero_sprite.position = HERO_VISUAL_PROFILE.ROOT_OFFSET * hero_sprite.scale
    hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    player.add_child(hero_sprite)
    var feet_anchor := Marker2D.new()
    feet_anchor.name = "FeetAnchor"
    feet_anchor.position = Vector2.ZERO
    player.add_child(feet_anchor)
    var collision_origin := Marker2D.new()
    collision_origin.name = "CollisionOrigin"
    collision_origin.position = Vector2.ZERO
    player.add_child(collision_origin)
    equipment_attachment = EQUIPMENT_ATTACHMENT.new() as LAGEquipmentAttachment
    equipment_attachment.name = "EquipmentAttachment"
    equipment_attachment.scale = hero_sprite.scale
    equipment_attachment.position = HERO_VISUAL_PROFILE.ROOT_OFFSET * hero_sprite.scale
    player.add_child(equipment_attachment)
    passive_fx = Sprite2D.new()
    passive_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    passive_fx.position = Vector2(0, -58) * HERO_SPRITE_SCALE
    passive_fx.scale = Vector2.ONE * 0.92 * HERO_SPRITE_SCALE
    passive_fx.z_index = 2
    passive_fx.hide()
    player.add_child(passive_fx)
    var camera := Camera2D.new()
    game_camera = camera
    camera.position = Vector2.ZERO
    camera.position_smoothing_enabled = false
    camera.ignore_rotation = true
    camera.limit_left = 0
    camera.limit_top = 0
    camera.limit_right = int(WORLD_LIMIT.x)
    camera.limit_bottom = int(WORLD_LIMIT.y)
    player.add_child(camera)
    camera.enabled = true
    camera.make_current()
    camera.call_deferred("make_current")
    _apply_camera_columns(float(GameState.settings.get("camera_columns", DEFAULT_CAMERA_COLUMNS)), false)
    player.set_script(preload("res://scripts/player_runtime.gd"))
    player.health_changed.connect(_on_health_changed)
    navigation = NAVIGATION_SCRIPT.new() as LAGPlayerNavigation
    add_child(navigation)
    navigation.configure(player, dungeon)
    combat_controller = COMBAT_SCRIPT.new() as LAGCombatController
    combat_controller.configure(self)
    turn_manager = TURN_MANAGER_SCRIPT.new() as LAGTurnManager
    turn_manager.name = "TurnManager"
    add_child(turn_manager)
    turn_manager.turn_finished.connect(_on_turn_finished)
    navigation.destination_rejected.connect(func(_position: Vector2):
        if is_instance_valid(status_label): _show_status("BU NOKTAYA YÜRÜNEMİYOR", Color(0.91,0.55,0.43))
    )

func _build_dungeon_lights() -> void:
    for child in dungeon.get_children():
        if child.has_meta("stage05_light_source"):
            child.hide()
            child.queue_free()
    torch_lights.clear()
    # VaultSkin already paints its own wall torches and illumination.
    if dungeon.vault_plan != null and floor_number != 1:
        return
    var gradient := Image.create(128,128,false,Image.FORMAT_RGBA8)
    for y in range(128):
        for x in range(128):
            var distance := Vector2(x-63.5,y-63.5).length()/63.5
            var alpha := pow(maxf(0.0,1.0-distance),2.2)
            gradient.set_pixel(x,y,Color(1,1,1,alpha))
    var light_texture := ImageTexture.create_from_image(gradient)
    if floor_number == 1 and not dungeon.rooms.is_empty():
        var room: Rect2i = dungeon.rooms[0]
        var origin := Vector2(room.position * LAGDungeonFloor.TILE)
        var light_specs: Array[Dictionary] = [
            {"offset":Vector2(2.5,2.5)*LAGDungeonFloor.TILE,"color":Color(1.0,0.48,0.18,0.32),"scale":1.4},
            {"offset":Vector2(room.size.x-2.5,2.5)*LAGDungeonFloor.TILE,"color":Color(1.0,0.55,0.22,0.32),"scale":1.4},
            {"offset":Vector2(2.4,room.size.y-3.0)*LAGDungeonFloor.TILE,"color":Color(0.26,0.72,0.79,0.18),"scale":1.3},
        ]
        for spec: Dictionary in light_specs:
            var glow := Sprite2D.new()
            glow.name = "BakedStyleGlow"
            glow.texture = light_texture
            glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
            glow.scale = Vector2.ONE * float(spec.scale)
            glow.modulate = spec.color
            glow.position = origin + spec.offset
            glow.z_index = -1
            glow.set_meta("stage05_light_source",true)
            dungeon.add_child(glow)
        return
    for room_index in range(0, dungeon.room_centers.size(), 2):
        var torch := Sprite2D.new()
        var atlas := AtlasTexture.new()
        atlas.atlas = FLOOR_ATLAS
        var cell := 1254.0 / 8.0
        atlas.region = Rect2(5,6*cell+5,cell-10,cell-10)
        torch.texture = atlas
        torch.position = dungeon.room_centers[room_index] + Vector2(62,-62)
        torch.scale = Vector2.ONE * (float(LAGDungeonFloor.TILE) / float(atlas.get_width()))
        torch.set_meta("stage05_light_source", true)
        torch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        torch.z_index = -1
        dungeon.add_child(torch)
        var light := PointLight2D.new()
        light.texture = light_texture
        light.texture_scale = 2.5
        light.color = Color(1.0,0.61,0.31,1.0)
        light.energy = 0.42
        light.position = torch.position + Vector2(0,-0.28 * LAGDungeonFloor.TILE)
        light.shadow_enabled = room_index == 0
        light.set_meta("flicker_phase", float(room_index)*1.17)
        light.set_meta("base_energy",0.42)
        light.set_meta("flicker_amount",0.08)
        light.set_meta("stage05_light_source",true)
        dungeon.add_child(light)
        torch_lights.append(light)

func _load_ability_animation_profiles() -> void:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ABILITY_PROFILES_PATH))
    if parsed is Dictionary and parsed.get("profiles", {}) is Dictionary:
        ability_animation_profiles = parsed.profiles

func _profile_for_ability(ability_id: String) -> Dictionary:
    return ability_animation_profiles.get(ability_id, {})

func _make_action_button(key: String, caption: String, dimensions: Vector2, emphasized: bool) -> Button:
    var button := Button.new()
    button.name = "Action_" + key
    button.custom_minimum_size = dimensions
    button.size = dimensions
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_STOP
    button.text = ""
    var border := Color(0.92,0.65,0.28,0.98) if emphasized else Color(0.67,0.47,0.24,0.96)
    var fill := Color(0.075,0.046,0.025,0.97) if emphasized else Color(0.022,0.020,0.017,0.97)
    button.add_theme_stylebox_override("normal", _panel_style(fill,border,2))
    button.add_theme_stylebox_override("hover", _panel_style(fill.lightened(0.13),border.lightened(0.2),2 if emphasized else 1))
    button.add_theme_stylebox_override("pressed", _panel_style(Color(0.28,0.16,0.055,0.98),Color(1.0,0.73,0.34,1.0),2))
    var icon := TextureRect.new()
    icon.name = "Icon"
    icon.position = Vector2(5,4)
    icon.size = dimensions - Vector2(10,10)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(icon)
    action_icon_nodes[key] = icon
    var label := Label.new()
    label.name = "CountOrState"
    label.position = Vector2(1,dimensions.y-19)
    label.size = Vector2(dimensions.x-2,17)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_override("font",MENU_FONT)
    label.add_theme_font_size_override("font_size",8)
    label.add_theme_color_override("font_color",Color(0.95,0.87,0.69))
    label.add_theme_color_override("font_shadow_color",Color(0.02,0.02,0.02,0.95))
    label.add_theme_constant_override("shadow_offset_x",1)
    label.add_theme_constant_override("shadow_offset_y",1)
    label.text = ""
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(label)
    action_label_nodes[key] = label
    var timer := Timer.new()
    timer.one_shot = true
    timer.wait_time = 0.58
    button.add_child(timer)
    action_hold_timers[key] = timer
    button.set_meta("action_key",key)
    button.set_meta("long_press_consumed",false)
    timer.timeout.connect(func():
        button.set_meta("long_press_consumed",true)
        _show_status(button.tooltip_text,Color(0.88,0.79,0.57))
    )
    button.button_down.connect(func(): button.set_meta("long_press_consumed",false); timer.start())
    button.button_up.connect(func(): timer.stop())
    return button

func _wire_action_button(button: Button, action: Callable) -> void:
    button.pressed.connect(func():
        if bool(button.get_meta("long_press_consumed",false)):
            button.set_meta("long_press_consumed",false)
            return
        if action.is_valid(): action.call()
    )

func _build_hud() -> void:
    hud = Control.new()
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var layer := CanvasLayer.new()
    layer.layer = 2
    add_child(layer)
    layer.add_child(hud)
    var top := PanelContainer.new()
    top.position = Vector2(14,18)
    top.size = Vector2(room_size.x - 28,76)
    top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top.add_theme_stylebox_override("panel", _panel_style(Color(0.025,0.021,0.017,0.96), Color(0.67,0.46,0.22,0.92)))
    hud.add_child(top)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top.add_child(row)
    var portrait := TextureRect.new()
    portrait.texture = HERO_TEXTURE
    portrait.custom_minimum_size = Vector2(50,62)
    portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(portrait)
    var bars := VBoxContainer.new()
    bars.custom_minimum_size.x = 164.0
    bars.size_flags_horizontal = Control.SIZE_FILL
    bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hero_name_label = _small_label("%s  ·  SEV. %d" % [str(GameState.run_data.get("character_name","YOLCU")).to_upper(),int(GameState.run_data.get("level",1))],12,Color(0.81,0.86,0.85))
    bars.add_child(hero_name_label)
    health_bar = _make_bar(Color(0.76,0.23,0.27))
    mana_bar = _make_bar(Color(0.22,0.72,0.81))
    bars.add_child(health_bar)
    bars.add_child(mana_bar)
    experience_bar = _make_bar(Color(0.75,0.59,0.29))
    experience_bar.custom_minimum_size.y = 6.0
    experience_bar.max_value = 100.0
    bars.add_child(experience_bar)
    row.add_child(bars)
    var top_spacer := Control.new()
    top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(top_spacer)
    floor_label = _small_label("KAT 01", 14, Color(0.91,0.78,0.54))
    floor_label.position = Vector2((room_size.x-100.0)*0.5,22.0)
    floor_label.size = Vector2(100.0,22.0)
    floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud.add_child(floor_label)
    vault_key_indicator = TextureRect.new()
    var vault_atlas := load("res://assets/environments/dungeon/vault/theme0.png") as Texture2D
    if vault_atlas != null:
        var key_atlas := AtlasTexture.new()
        key_atlas.atlas = vault_atlas
        key_atlas.region = Rect2(Vector2(12,0)*32.0,Vector2.ONE*32.0)
        vault_key_indicator.texture = key_atlas
    vault_key_indicator.position = Vector2((room_size.x+61.0)*0.5,16.0)
    vault_key_indicator.size = Vector2(29.0,29.0)
    vault_key_indicator.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    vault_key_indicator.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    vault_key_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
    vault_key_indicator.visible = false
    hud.add_child(vault_key_indicator)
    var pause := _make_button("Ⅱ", Vector2(38,44), 19)
    pause.pressed.connect(_toggle_pause)
    row.add_child(pause)
    var lower := HBoxContainer.new()
    var slot_size := 56.0
    var attack_size := 64.0
    var gap := 6.0
    var strip_width := slot_size * 4.0 + attack_size + gap * 4.0
    var safe_bottom := 18.0
    lower.position = Vector2((room_size.x - strip_width) * 0.5, room_size.y - safe_bottom - attack_size)
    lower.size = Vector2(strip_width, attack_size)
    lower.add_theme_constant_override("separation", int(gap))
    lower.mouse_filter = Control.MOUSE_FILTER_PASS
    hud.add_child(lower)
    quick_potion_button = _make_action_button("quick_potion", "İKSİR", Vector2(slot_size,slot_size), false)
    _wire_action_button(quick_potion_button, Callable(self, "_use_quick_potion"))
    lower.add_child(quick_potion_button)
    var skill1 := _make_action_button("ability_0", "", Vector2(slot_size,slot_size), false)
    _wire_action_button(skill1, func(): _activate_assigned_slot(0))
    lower.add_child(skill1)
    ability_buttons.append(skill1)
    var skill2 := _make_action_button("ability_1", "", Vector2(slot_size,slot_size), false)
    _wire_action_button(skill2, func(): _activate_assigned_slot(1))
    lower.add_child(skill2)
    ability_buttons.append(skill2)
    attack_button = _make_action_button("weapon_attack", "", Vector2(attack_size,attack_size), true)
    _wire_action_button(attack_button, Callable(self, "_attack"))
    lower.add_child(attack_button)
    inventory_button = _make_action_button("inventory", "ÇANTA", Vector2(slot_size,slot_size), false)
    _wire_action_button(inventory_button, Callable(self, "_open_inventory"))
    lower.add_child(inventory_button)
    _refresh_combat_controls()
    status_label = _small_label("", 16, Color(0.86,0.92,0.88))
    status_label.position = Vector2(30,112)
    status_label.size = Vector2(420,32)
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud.add_child(status_label)
    hud.hide()

func _show_main_menu() -> void:
    _clear_modal()
    menu_music_solo_mode = true
    menu_layer = _modal_base()
    var bg := TextureRect.new()
    bg.name = "MenuBackground"
    var in_memorial_state: bool = not GameState.has_living_run() and not (GameState.permanent.get("history", []) as Array).is_empty()
    bg.texture = MENU_TEXTURE
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu_layer.add_child(bg)
    menu_layer.move_child(bg, 0)
    var veil: ColorRect = menu_layer.get_child(1) as ColorRect
    veil.color = Color(0.008,0.015,0.023,0.30 if in_memorial_state else 0.10)
    veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var reduced_motion := bool(GameState.settings.get("reduced_motion",false))
    _add_menu_chains(reduced_motion)
    var fog_texture := load("res://assets/menu/menu_fog.png") as Texture2D
    for index in 2:
        var fog := TextureRect.new()
        fog.name = "AnimatedMist%d" % index
        fog.texture = fog_texture
        fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        fog.stretch_mode = TextureRect.STRETCH_SCALE
        fog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
        fog.size = Vector2(room_size.x * 1.45, room_size.y * (0.18 if index == 0 else 0.12))
        fog.position = Vector2(-room_size.x * 0.18, room_size.y * (0.62 if index == 0 else 0.74))
        fog.modulate = Color(0.12,0.66,0.69,0.38 if index == 0 else 0.24)
        fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
        menu_layer.add_child(fog)
        if not reduced_motion:
            var drift := create_tween().set_loops()
            _menu_motion_tweens.append(drift)
            var start_x := fog.position.x
            var drift_x := 24.0 if index == 0 else -19.0
            var duration := 17.0 + index * 6.0
            drift.tween_property(fog,"position:x",start_x + drift_x,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
            drift.tween_property(fog,"position:x",start_x,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    if not in_memorial_state:
        _add_menu_hero(reduced_motion)
        _add_torch_fx(reduced_motion)
        _add_cell_glimmers(reduced_motion)
    else:
        _add_memorial_cloak(reduced_motion)
    var dust := CPUParticles2D.new()
    dust.name="DustMotes"; dust.position=Vector2(room_size.x*.5,room_size.y*.76); dust.emitting=not bool(GameState.settings.get("reduced_motion",false))
    dust.amount=6 if int(GameState.settings.get("quality",1))==0 else 12
    dust.lifetime=7.2; dust.preprocess=1.2; dust.direction=Vector2(-.18,-1); dust.spread=22
    dust.initial_velocity_min=2.0; dust.initial_velocity_max=8.0; dust.gravity=Vector2(-1,-1.5)
    dust.scale_amount_min=.35; dust.scale_amount_max=1.1; dust.color=Color(.72,.83,.76,.42)
    dust.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE; dust.emission_rect_extents=Vector2(room_size.x*.48,room_size.y*.12)
    dust.texture=ImageTexture.create_from_image(_soft_particle_image())
    menu_layer.add_child(dust)
    _add_water_ripples(reduced_motion)
    _add_reference_menu_ui(in_memorial_state)
    if not is_instance_valid(menu_music_player):
        menu_music_player = AudioStreamPlayer.new()
        menu_music_player.name = "MenuMusic"
        menu_music_player.bus = "Music"
        add_child(menu_music_player)
    var score := MENU_THEME as AudioStreamOggVorbis
    score.loop=true; score.loop_offset=0.0
    var score_changed := not is_instance_valid(menu_music_player.stream) or menu_music_player.stream.resource_path != score.resource_path
    if score_changed:
        menu_music_player.stop()
        menu_music_player.stream = score
    if not menu_music_player.playing and float(GameState.settings.get("music", 0.7)) > 0.001:
        menu_music_player.volume_db = -38.0
        menu_music_player.play()
        var score_fade_in := create_tween()
        score_fade_in.tween_property(menu_music_player, "volume_db", -8.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    elif menu_music_player.playing and score_changed:
        menu_music_player.volume_db = -38.0
        var score_fade_change := create_tween()
        score_fade_change.tween_property(menu_music_player, "volume_db", -8.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    if is_instance_valid(ambient_player): ambient_player.stop()
    if is_instance_valid(menu_ambience_player): menu_ambience_player.stop()
    for ambience_layer: AudioStreamPlayer in menu_ambience_layers:
        if is_instance_valid(ambience_layer): ambience_layer.stop()
    _play_intro_if_needed()

func _add_reference_menu_ui(in_memorial_state: bool) -> void:
    var has_continue := GameState.has_living_run() and not in_memorial_state
    var primary_text := "DEVAM ET" if has_continue else "YENİ OYUN"
    var primary := _make_reference_button(primary_text, true)
    primary.position = Vector2((room_size.x - minf(room_size.x - 48.0, 370.0)) * 0.5, room_size.y * 0.683)
    primary.size = Vector2(minf(room_size.x - 48.0, 370.0), room_size.y * 0.067)
    primary.add_theme_font_size_override("font_size", 27 if room_size.x >= 440 else 24)
    primary.pressed.connect(_continue_run if has_continue else _request_new_run)
    _add_primary_frame(primary.position,primary.size)
    menu_layer.add_child(primary)
    _add_menu_diamond(primary.position.x - 11.0, primary.position.y + primary.size.y * 0.5)
    _add_menu_diamond(primary.position.x + primary.size.x + 11.0, primary.position.y + primary.size.y * 0.5)
    var secondary_y := room_size.y * (0.772 if has_continue else 0.825)
    var secondary: Array[Button] = []
    if has_continue:
        var new_game := _make_reference_button("YENİ OYUN", false)
        new_game.pressed.connect(_request_new_run)
        secondary.append(new_game)
    var archive := _make_reference_button("YASAK ARŞİV", false)
    archive.pressed.connect(_show_archive)
    secondary.append(archive)
    var settings := _make_reference_button("AYARLAR", false)
    settings.pressed.connect(_show_settings)
    secondary.append(settings)
    var spacing := room_size.y * (0.071 if has_continue else 0.079)
    for index in secondary.size():
        var button := secondary[index]
        button.position = Vector2(28.0, secondary_y + spacing * index)
        button.size = Vector2(room_size.x - 56.0, room_size.y * 0.055)
        button.add_theme_font_size_override("font_size", 25 if room_size.x >= 440 else 22)
        menu_layer.add_child(button)
        if index == 0 and not has_continue:
            _add_menu_divider(room_size.y * 0.796)
        elif index > 0:
            _add_menu_divider(secondary_y + spacing * index - room_size.y * 0.009)

func _make_reference_button(text: String, framed: bool) -> Button:
    var button := Button.new()
    button.text = text
    button.focus_mode = Control.FOCUS_ALL
    button.add_theme_font_override("font", MENU_FONT)
    button.add_theme_color_override("font_color", Color(0.96,0.89,0.76))
    button.add_theme_color_override("font_hover_color", Color(1.0,0.96,0.82))
    button.add_theme_color_override("font_pressed_color", Color(1.0,0.78,0.38))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.012,0.018,0.019,0.0) if framed else Color(0,0,0,0)
    normal.border_color = Color(0.72,0.47,0.20,0.96)
    normal.set_border_width_all(0)
    normal.set_corner_radius_all(0)
    normal.content_margin_left = 12
    normal.content_margin_right = 12
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color(0.11,0.075,0.031,0.17) if framed else Color(0.70,0.44,0.16,0.08)
    hover.border_color = Color(1.0,0.74,0.31,1.0)
    button.add_theme_stylebox_override("hover", hover)
    var pressed := hover.duplicate() as StyleBoxFlat
    pressed.bg_color = Color(0.20,0.12,0.04,0.9) if framed else Color(0.70,0.44,0.16,0.14)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("focus", hover)
    button.pressed.connect(_haptic_feedback)
    return button

func _add_primary_frame(position: Vector2, dimensions: Vector2) -> void:
    var width := dimensions.x
    var height := dimensions.y
    var points := PackedVector2Array([
        Vector2(14,0),Vector2(width-14,0),Vector2(width-4,4),Vector2(width,14),
        Vector2(width,height-14),Vector2(width-4,height-4),Vector2(width-14,height),
        Vector2(14,height),Vector2(4,height-4),Vector2(0,height-14),Vector2(0,14),Vector2(4,4)
    ])
    var face := Polygon2D.new()
    face.name = "PrimaryMenuButtonFrame"
    face.polygon = points
    face.position = position
    face.color = Color(0.012,0.018,0.019,0.70)
    menu_layer.add_child(face)
    var rim := Line2D.new()
    rim.points = points
    rim.closed = true
    rim.width = 1.7
    rim.default_color = Color(0.83,0.56,0.24,0.97)
    rim.position = position
    menu_layer.add_child(rim)
    var inset := Line2D.new()
    inset.points = PackedVector2Array([
        Vector2(17,5),Vector2(width-17,5),Vector2(width-7,15),Vector2(width-7,height-15),
        Vector2(width-17,height-5),Vector2(17,height-5),Vector2(7,height-15),Vector2(7,15)
    ])
    inset.closed = true
    inset.width = 0.8
    inset.default_color = Color(0.85,0.59,0.28,0.46)
    inset.position = position
    menu_layer.add_child(inset)
    var highlight := Line2D.new()
    highlight.points = PackedVector2Array([Vector2(18,1.5),Vector2(width-18,1.5)])
    highlight.width = 0.8
    highlight.default_color = Color(1.0,0.83,0.53,0.62)
    highlight.position = position
    menu_layer.add_child(highlight)
    for side in 2:
        var engraving := Line2D.new()
        var engraving_points := PackedVector2Array()
        var x_sign := 1.0 if side == 0 else -1.0
        var anchor_x := 25.0 if side == 0 else width-25.0
        for point_index in 13:
            var angle := TAU * float(point_index) / 12.0
            var p := Vector2(cos(angle) * 7.0 * x_sign, sin(angle) * 3.0)
            engraving_points.append(Vector2(anchor_x + p.x, height * 0.5 + p.y))
        engraving.points = engraving_points
        engraving.width = 0.75
        engraving.default_color = Color(0.92,0.65,0.31,0.72)
        engraving.position = position
        menu_layer.add_child(engraving)
    var metal_grain := Line2D.new()
    metal_grain.position = position + Vector2(40, height * 0.73)
    metal_grain.width = 0.45
    metal_grain.default_color = Color(0.85,0.62,0.34,0.22)
    var grain_points := PackedVector2Array()
    var random := RandomNumberGenerator.new()
    random.seed = 4701
    for index in 22:
        var gx := 8.0 + float(index) * (width - 96.0) / 21.0
        var gy := random.randf_range(-3.5,3.5)
        grain_points.append(Vector2(gx,gy))
    metal_grain.points = grain_points
    menu_layer.add_child(metal_grain)

func _add_menu_diamond(x: float, y: float) -> void:
    var ornament := Polygon2D.new()
    ornament.polygon = PackedVector2Array([Vector2(0,-11),Vector2(11,0),Vector2(0,11),Vector2(-11,0)])
    ornament.position = Vector2(x,y)
    ornament.color = Color(0.88,0.61,0.25,1)
    menu_layer.add_child(ornament)
    var inset := Polygon2D.new()
    inset.polygon = PackedVector2Array([Vector2(0,-6.5),Vector2(6.5,0),Vector2(0,6.5),Vector2(-6.5,0)])
    inset.position = Vector2(x,y)
    inset.color = Color(0.015,0.022,0.022,1.0)
    menu_layer.add_child(inset)

func _add_menu_divider(y: float) -> void:
    var line := ColorRect.new()
    line.position = Vector2(room_size.x * 0.31,y)
    line.size = Vector2(room_size.x * 0.34,0.8)
    line.position.x = room_size.x * 0.33
    line.color = Color(0.76,0.49,0.21,0.78)
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu_layer.add_child(line)
    _add_menu_diamond(room_size.x * 0.5,y + 0.6)

func _add_menu_chains(reduced_motion: bool) -> void:
    var source_size := Vector2(992.0,1586.0)
    var factor := maxf(room_size.x / source_size.x, room_size.y / source_size.y)
    var crop_offset := (room_size - source_size * factor) * 0.5
    var left := _make_hanging_chain("ForegroundChainLeft",MENU_CHAIN_LEFT,Vector2(crop_offset.x,crop_offset.y),Vector2(factor,factor))
    menu_layer.add_child(left)
    var right_x := 880.0
    var right := _make_hanging_chain("ForegroundChainRight",MENU_CHAIN_RIGHT,Vector2(crop_offset.x + right_x * factor,crop_offset.y),Vector2(factor,factor))
    menu_layer.add_child(right)
    if reduced_motion: return
    _animate_chain_sway(left,-0.018,0.014,0.7,6.3)
    _animate_chain_sway(right,0.014,-0.017,3.1,7.8)

func _make_hanging_chain(node_name: String, texture: Texture2D, anchor: Vector2, stretch: Vector2) -> Sprite2D:
    var chain := Sprite2D.new()
    chain.name = node_name
    chain.texture = texture
    chain.centered = false
    chain.position = anchor
    chain.scale = stretch
    chain.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    return chain

func _animate_chain_sway(chain: Sprite2D, first_angle: float, second_angle: float, delay: float, duration: float) -> void:
    var sway := create_tween().set_loops()
    _menu_motion_tweens.append(sway)
    sway.tween_interval(delay)
    sway.tween_property(chain,"rotation",first_angle,duration * 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    sway.tween_property(chain,"rotation",second_angle,duration * 0.52).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _add_water_ripples(reduced_motion: bool) -> void:
    if reduced_motion: return
    for index in 2:
        var ripple := Line2D.new()
        ripple.name = "WaterRipple%d" % index
        ripple.width = 1.1
        ripple.default_color = Color(0.24,0.82,0.81,0.23)
        ripple.closed = true
        for point in 20:
            var angle := TAU * float(point) / 20.0
            ripple.add_point(Vector2(cos(angle) * 6.0,sin(angle) * 3.0))
        ripple.position = Vector2(room_size.x * (0.18 if index == 0 else 0.79),room_size.y * (0.86 if index == 0 else 0.76))
        ripple.scale = Vector2(0.55,0.55)
        ripple.modulate.a = 0.25
        menu_layer.add_child(ripple)
        var drift := create_tween().set_loops()
        _menu_motion_tweens.append(drift)
        drift.tween_interval(float(index) * 1.4)
        drift.tween_property(ripple,"scale",Vector2(2.5,2.5),3.5).set_trans(Tween.TRANS_SINE)
        drift.parallel().tween_property(ripple,"modulate:a",0.0,3.5)
        drift.tween_property(ripple,"scale",Vector2(0.55,0.55),0.0)
        drift.parallel().tween_property(ripple,"modulate:a",0.25,0.0)

func _add_menu_hero(reduced_motion: bool) -> void:
    var mesh_instance := _make_cloth_mesh(Vector2(room_size.x * 0.375,room_size.y * 0.237))
    mesh_instance.name = "CloakedHero"
    mesh_instance.position = Vector2(room_size.x * 0.024,room_size.y * 0.302)
    var material := ShaderMaterial.new()
    material.shader = Shader.new()
    material.shader.code = """
shader_type canvas_item;
uniform float motion_strength = 1.0;
void vertex() {
    float cape = (1.0 - smoothstep(0.45, 0.78, UV.x)) * smoothstep(0.16, 0.43, UV.y);
    float wave = sin(TIME * 2.15 + UV.y * 10.0) * cape * motion_strength;
    VERTEX.x += wave * 3.4;
    VERTEX.y += cos(TIME * 1.65 + UV.y * 8.0) * cape * motion_strength * 1.2;
}
"""
    material.set_shader_parameter("motion_strength", 0.0 if reduced_motion else 1.0)
    mesh_instance.material = material
    menu_layer.add_child(mesh_instance)

func _make_cloth_mesh(target_size: Vector2) -> MeshInstance2D:
    const GRID_X := 28
    const GRID_Y := 34
    var vertices := PackedVector2Array()
    var uvs := PackedVector2Array()
    var indices := PackedInt32Array()
    for y in range(GRID_Y + 1):
        for x in range(GRID_X + 1):
            var uv := Vector2(float(x) / GRID_X,float(y) / GRID_Y)
            uvs.append(uv)
            vertices.append(uv * target_size)
    for y in GRID_Y:
        for x in GRID_X:
            var a := y * (GRID_X + 1) + x
            var b := a + 1
            var c := a + GRID_X + 1
            var d := c + 1
            indices.append_array(PackedInt32Array([a,c,b,b,c,d]))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var sprite := MeshInstance2D.new()
    sprite.mesh = mesh
    sprite.texture = MENU_HERO_TEXTURE
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    return sprite

func _add_torch_fx(reduced_motion: bool) -> void:
    var glow := Sprite2D.new()
    glow.name = "TorchFlickerGlow"
    glow.texture = ImageTexture.create_from_image(_soft_particle_image())
    glow.position = Vector2(room_size.x * 0.892,room_size.y * 0.244)
    glow.scale = Vector2(3.5,5.5)
    glow.modulate = Color(1.0,0.43,0.11,0.26)
    glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    menu_layer.add_child(glow)
    if not reduced_motion:
        var flicker := create_tween().set_loops()
        _menu_motion_tweens.append(flicker)
        flicker.tween_property(glow,"modulate:a",0.13,0.23).set_trans(Tween.TRANS_SINE)
        flicker.tween_property(glow,"modulate:a",0.31,0.31).set_trans(Tween.TRANS_SINE)
    var sparks := CPUParticles2D.new()
    sparks.name = "TorchSparks"
    sparks.position = glow.position + Vector2(0,-14)
    sparks.amount = 3 if int(GameState.settings.get("quality",1)) == 0 else 7
    sparks.lifetime = 1.5
    sparks.direction = Vector2(0,-1)
    sparks.spread = 26
    sparks.initial_velocity_min = 7.0
    sparks.initial_velocity_max = 18.0
    sparks.gravity = Vector2(0,-4)
    sparks.scale_amount_min = 0.45
    sparks.scale_amount_max = 0.9
    sparks.color = Color(1.0,0.57,0.18,0.85)
    sparks.texture = ImageTexture.create_from_image(_soft_particle_image())
    sparks.emitting = not reduced_motion
    menu_layer.add_child(sparks)

func _add_cell_glimmers(reduced_motion: bool) -> void:
    var texture := ImageTexture.create_from_image(_soft_particle_image())
    for index in 3:
        var glow := Sprite2D.new()
        glow.name = "CellLight%d" % index
        glow.texture = texture
        glow.position = Vector2(room_size.x * [0.77,0.84,0.73][index],room_size.y * [0.48,0.60,0.68][index])
        glow.scale = Vector2(0.28,0.34)
        glow.modulate = Color(1.0,0.49,0.17,0.24)
        glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
        menu_layer.add_child(glow)
        if not reduced_motion:
            var shimmer := create_tween().set_loops()
            _menu_motion_tweens.append(shimmer)
            shimmer.tween_interval(0.5 + index * 0.83)
            shimmer.tween_property(glow,"modulate:a",0.08,0.24 + index * 0.1)
            shimmer.tween_property(glow,"modulate:a",0.24,0.35 + index * 0.08)

func _add_memorial_cloak(reduced_motion: bool) -> void:
    var cloak := Sprite2D.new()
    cloak.name = "FallenCloak"
    cloak.texture = FALLEN_CLOAK_TEXTURE
    cloak.position = Vector2(room_size.x * 0.24,room_size.y * 0.84)
    cloak.scale = Vector2(0.16,0.08)
    cloak.rotation = -0.025
    cloak.modulate = Color(0.78,0.48,0.39,0.88)
    cloak.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    menu_layer.add_child(cloak)
    if not reduced_motion:
        var sway := create_tween().set_loops()
        _menu_motion_tweens.append(sway)
        sway.tween_property(cloak,"rotation",0.012,4.0).set_trans(Tween.TRANS_SINE)
        sway.tween_property(cloak,"rotation",-0.025,4.0).set_trans(Tween.TRANS_SINE)

func _ensure_menu_ambience_layers() -> void:
    if not menu_ambience_layers.is_empty(): return
    var paths: Array[String] = ["torch_crackle","chain_sway","water_drip","wind","far_cry"]
    for index in paths.size():
        var player_audio := AudioStreamPlayer.new()
        player_audio.name = "MenuAmbience_%s" % paths[index]
        player_audio.bus = "Ambience"
        player_audio.stream = load("res://assets/audio/menu/%s.ogg" % paths[index]) as AudioStream
        player_audio.volume_db = [-15.0,-19.0,-18.0,-22.0,-28.0][index]
        add_child(player_audio)
        menu_ambience_layers.append(player_audio)
        menu_ambience_delays.append(randf_range(1.0,8.0) if index < 4 else randf_range(28.0,55.0))

func _tick_menu_ambience(delta: float) -> void:
    if menu_music_solo_mode or menu_ambience_layers.is_empty() or float(GameState.settings.get("ambience",0.65)) <= 0.001: return
    for index in menu_ambience_layers.size():
        var audio_layer := menu_ambience_layers[index]
        menu_ambience_delays[index] -= delta
        if menu_ambience_delays[index] <= 0.0:
            if not audio_layer.playing: audio_layer.play()
            menu_ambience_delays[index] = randf_range(11.0,24.0) if index < 4 else randf_range(45.0,80.0)

func _request_new_run() -> void:
    if GameState.has_living_run():
        _show_confirm_new_run()
    else:
        _start_run()

func _show_confirm_new_run() -> void:
    _clear_modal()
    menu_layer = _modal_base()
    var box := _modal_box(Vector2(350,260), Vector2((room_size.x-350)*0.5,(room_size.y-260)*0.5))
    menu_layer.add_child(box)
    var col := VBoxContainer.new(); col.alignment=BoxContainer.ALIGNMENT_CENTER; col.add_theme_constant_override("separation",16); box.add_child(col)
    col.add_child(_small_label("YENİ BİR YOL",22,Color(0.89,0.75,0.52)))
    var warning := _small_label("Yaşayan karakterin kaydı silinecek.\nBu karar geri alınamaz.",14,Color(0.84,0.81,0.74)); warning.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; col.add_child(warning)
    var confirm := _make_button("KAYDI SİL VE DEVAM ET",Vector2(285,48),14); confirm.pressed.connect(func(): GameState.run_data.clear(); GameState.save_run(); _start_run()); col.add_child(confirm)
    var cancel := _make_button("VAZGEÇ",Vector2(285,44),14); cancel.pressed.connect(_show_main_menu); col.add_child(cancel)

func _show_archive() -> void:
    _clear_modal(); menu_layer = _modal_base()
    _add_modal_backdrop()
    var box := _modal_box(Vector2(minf(390,room_size.x-28),minf(620,room_size.y-80)),Vector2((room_size.x-minf(390,room_size.x-28))*0.5,40)); menu_layer.add_child(box)
    box.add_theme_stylebox_override("panel",_panel_style(Color(0.025,0.022,0.019,0.96),Color(0.53,0.40,0.24,0.95)))
    var col := VBoxContainer.new(); col.add_theme_constant_override("separation",10); box.add_child(col)
    col.add_child(_small_label("YASAK ARŞİV",24,Color(0.87,0.73,0.48)))
    col.add_child(_small_label("GEÇMİŞ YOLCULUKLAR",13,Color(0.67,0.77,0.75)))
    var permanent: Dictionary = GameState.permanent
    col.add_child(_small_label("En derin kat   %02d" % int(permanent.get("best_floor",1)),15,Color(0.81,0.83,0.78)))
    col.add_child(_small_label("Düşmanlar      %d" % int(permanent.get("total_kills",0)),15,Color(0.81,0.83,0.78)))
    col.add_child(_small_label("Yolculuklar     %d" % int(permanent.get("runs",0)),15,Color(0.81,0.83,0.78)))
    var history: Array = permanent.get("history", [])
    if history.is_empty(): col.add_child(_small_label("Henüz arşive düşen bir yolculuk yok.",13,Color(0.56,0.64,0.62)))
    for index in range(history.size()-1,maxi(-1,history.size()-7),-1):
        var record: Dictionary = history[index]
        col.add_child(_small_label("%s  ·  %s  ·  Kat %02d  ·  %d düşman" % [str(record.get("name","Gezgin")),str(record.get("outcome","Yolculuk")),int(record.get("floor",1)),int(record.get("kills",0))],12,Color(0.73,0.75,0.69)))
    col.add_child(_small_label("Kayıp kayıtlar kilitli kalır.",12,Color(0.48,0.54,0.53)))
    var back := _make_button("GERİ",Vector2(300,44),14); back.pressed.connect(_show_main_menu); col.add_child(back)

func _show_settings() -> void:
    _clear_modal(); menu_layer = _modal_base()
    _add_modal_backdrop()
    var box := _modal_box(Vector2(minf(400,room_size.x-24),minf(710,room_size.y-48)),Vector2((room_size.x-minf(400,room_size.x-24))*0.5,24)); menu_layer.add_child(box)
    var scroll := ScrollContainer.new(); scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL; box.add_child(scroll)
    var col := VBoxContainer.new(); col.add_theme_constant_override("separation",8); col.custom_minimum_size.x=box.size.x-32; scroll.add_child(col)
    col.add_child(_small_label("AYARLAR",24,Color(0.87,0.73,0.48)))
    for setting: Array in [["Ana ses","master"],["Müzik","music"],["Ses efektleri","sfx"],["Ortam sesleri","ambience"]]:
        var row := VBoxContainer.new(); row.add_child(_small_label(str(setting[0]),13,Color(0.78,0.80,0.75))); var slider := HSlider.new(); slider.min_value=0; slider.max_value=1; slider.step=0.01; slider.value=float(GameState.settings.get(str(setting[1]),1.0)); slider.value_changed.connect(func(value: float): GameState.set_setting(str(setting[1]),value)); row.add_child(slider); col.add_child(row)
    _add_toggle_setting(col,"Titreşim","vibration")
    _add_toggle_setting(col,"Kamera sarsıntısı","camera_shake")
    _add_toggle_setting(col,"Açılışı geç","skip_intro")
    _add_toggle_setting(col,"Hareket azaltma","reduced_motion")
    var quality := _make_button(_quality_setting_label(),Vector2(300,42),13)
    quality.pressed.connect(func():
        var next_quality := 0 if int(GameState.settings.get("quality",1)) == 1 else 1
        GameState.set_setting("quality",next_quality)
        _apply_graphics_quality()
        quality.text = _quality_setting_label()
    )
    col.add_child(quality)
    var fps := _make_button(_fps_setting_label(),Vector2(300,42),13)
    fps.pressed.connect(func():
        var next_limit := 30 if int(GameState.settings.get("fps_limit",60)) >= 60 else 60
        GameState.set_setting("fps_limit",next_limit)
        _apply_frame_limit()
        fps.text = _fps_setting_label()
    )
    col.add_child(fps)
    var back := _make_button("GERİ",Vector2(300,42),14); back.pressed.connect(_show_main_menu); col.add_child(back)

func _quality_setting_label() -> String:
    return "Grafik: %s" % ("Yüksek" if int(GameState.settings.get("quality",1)) == 1 else "Düşük")

func _fps_setting_label() -> String:
    return "Kare sınırı: %d FPS" % int(GameState.settings.get("fps_limit",60))

func _add_modal_backdrop() -> void:
    var bg := TextureRect.new()
    bg.texture=MENU_TEXTURE; bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; bg.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST; bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
    menu_layer.add_child(bg); menu_layer.move_child(bg,0)

func _add_toggle_setting(parent: VBoxContainer, title: String, key: String) -> void:
    var toggle := _make_button("",Vector2(300,42),13)
    toggle.toggle_mode=true
    toggle.button_pressed=bool(GameState.settings.get(key,false))
    toggle.text="%s   %s" % [title,"AÇIK" if toggle.button_pressed else "KAPALI"]
    toggle.toggled.connect(func(value: bool): GameState.set_setting(key,value); toggle.text="%s   %s" % [title,"AÇIK" if value else "KAPALI"]; if key=="reduced_motion": _apply_motion_settings())
    parent.add_child(toggle)

func _apply_graphics_quality() -> void:
    if not is_instance_valid(menu_layer): return
    var dust := menu_layer.find_child("DustMotes",true,false) as CPUParticles2D
    if is_instance_valid(dust): dust.amount=6 if int(GameState.settings.get("quality",1))==0 else 12
    var sparks := menu_layer.find_child("TorchSparks",true,false) as CPUParticles2D
    if is_instance_valid(sparks): sparks.amount=3 if int(GameState.settings.get("quality",1))==0 else 7

func _apply_motion_settings() -> void:
    if not is_instance_valid(menu_layer): return
    var motion_enabled := not bool(GameState.settings.get("reduced_motion",false))
    var dust := menu_layer.find_child("DustMotes",true,false) as CPUParticles2D
    if is_instance_valid(dust): dust.emitting=motion_enabled
    var sparks := menu_layer.find_child("TorchSparks",true,false) as CPUParticles2D
    if is_instance_valid(sparks): sparks.emitting=motion_enabled
    var cloth := menu_layer.find_child("CloakedHero",true,false) as MeshInstance2D
    if is_instance_valid(cloth) and cloth.material is ShaderMaterial:
        (cloth.material as ShaderMaterial).set_shader_parameter("motion_strength",1.0 if motion_enabled else 0.0)
    for node_name in ["AnimatedMist0","AnimatedMist1","TorchFlickerGlow"]:
        var visual := menu_layer.find_child(node_name,true,false) as CanvasItem
        if is_instance_valid(visual): visual.visible=motion_enabled

func _apply_frame_limit() -> void:
    Engine.max_fps = int(GameState.settings.get("fps_limit",60))

func _soft_particle_image() -> Image:
    var image := Image.create(16,16,false,Image.FORMAT_RGBA8)
    for y in range(16):
        for x in range(16):
            var alpha := pow(maxf(0.0,1.0-Vector2(x-7.5,y-7.5).length()/8.0),2.0)
            image.set_pixel(x,y,Color(1.0,0.92,0.68,alpha))
    return image

func _play_intro_if_needed() -> void:
    if bool(GameState.settings.get("skip_intro",false)):
        GameState.set_setting("intro_seen",true); return
    var was_seen := bool(GameState.settings.get("intro_seen",false))
    if was_seen: return
    var intro := ColorRect.new(); intro.color=Color.BLACK; intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); intro.z_index=20; intro.mouse_filter=Control.MOUSE_FILTER_STOP; menu_layer.add_child(intro)
    var tap := _small_label("DOKUNARAK GEÇ",12,Color(0.75,0.68,0.52)); tap.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; tap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); tap.position.y=-58; intro.add_child(tap)
    var eyes := TextureRect.new(); eyes.texture=load("res://assets/menu/intro_eyes.png"); eyes.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; eyes.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; eyes.size=Vector2(170,48); eyes.position=Vector2((room_size.x-170)*0.5,room_size.y*0.48); eyes.modulate=Color(0.42,1.0,0.96,0.0); eyes.mouse_filter=Control.MOUSE_FILTER_IGNORE; intro.add_child(eyes)
    intro.gui_input.connect(_on_intro_input.bind(intro))
    var duration := 2.3 if bool(GameState.settings.get("reduced_motion",false)) else 3.9
    var reveal := create_tween()
    intro.set_meta("reveal_tween", reveal)
    reveal.tween_interval(0.6)
    reveal.tween_property(eyes,"modulate:a",1.0,0.55)
    reveal.tween_interval(0.25)
    reveal.tween_property(intro,"color:a",0.0,duration-1.4)
    reveal.tween_callback(_finish_intro_reveal.bind(intro))

func _on_intro_input(event: InputEvent, intro: ColorRect) -> void:
    if event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.pressed:
        _dismiss_intro(intro)

func _dismiss_intro(intro: ColorRect) -> void:
    if not is_instance_valid(intro) or bool(intro.get_meta("dismissed",false)): return
    intro.set_meta("dismissed",true)
    var reveal := intro.get_meta("reveal_tween") as Tween
    if is_instance_valid(reveal) and reveal.is_running(): reveal.kill()
    GameState.set_setting("intro_seen",true)
    var tw := create_tween(); tw.tween_property(intro,"modulate:a",0.0,0.65); tw.tween_callback(intro.queue_free)

func _finish_intro_reveal(intro: ColorRect) -> void:
    if not is_instance_valid(intro) or bool(intro.get_meta("dismissed",false)): return
    intro.set_meta("dismissed",true)
    intro.queue_free()
    GameState.set_setting("intro_seen",true)

func _show_pause() -> void:
    _clear_modal()
    menu_layer = _modal_base()
    var box := _modal_box(Vector2(340,290), Vector2((room_size.x-340)*0.5, (room_size.y-290)*0.5))
    menu_layer.add_child(box)
    var col := VBoxContainer.new()
    col.alignment = BoxContainer.ALIGNMENT_CENTER
    col.add_theme_constant_override("separation", 16)
    box.add_child(col)
    col.add_child(_small_label("DİNLEN", 26, Color(0.68,0.86,0.86)))
    var resume := _make_button("DEVAM ET", Vector2(260,52), 15)
    resume.pressed.connect(_toggle_pause)
    col.add_child(resume)
    var skills := _make_button("YETENEKLER  ·  PUAN %d" % int(GameState.run_data.get("skill_points",0)), Vector2(260,44), 13)
    skills.pressed.connect(_show_skill_tree)
    col.add_child(skills)
    var memories := _make_button("ANILAR", Vector2(260,46), 14)
    memories.pressed.connect(_show_story_archive)
    col.add_child(memories)
    var exit := _make_button("ANA MENÜ", Vector2(260,48), 14)
    exit.pressed.connect(_return_to_menu)
    col.add_child(exit)

func _show_skill_tree() -> void:
    _clear_modal()
    menu_layer = _modal_base()
    var box := _modal_box(Vector2(360,minf(room_size.y-40.0,560.0)),Vector2((room_size.x-360.0)*0.5,20.0))
    menu_layer.add_child(box)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation",8)
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col.size_flags_vertical = Control.SIZE_EXPAND_FILL
    box.add_child(col)
    col.add_child(_small_label("YETENEK AĞACI",22,Color(0.68,0.86,0.86)))
    col.add_child(_small_label("Kalan puan: %d" % int(GameState.run_data.get("skill_points",0)),13,Color(0.86,0.74,0.51)))
    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation",5)
    scroll.add_child(list)
    var levels: Dictionary = GameState.run_data.get("ability_levels",{})
    var ids: Array = levels.keys()
    ids.sort()
    for value: Variant in ids:
        var id := str(value)
        var passive := id.length()>3
        var definition := EquipmentRules.get_ability(id,"passive" if passive else "active")
        var row := HBoxContainer.new()
        row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_theme_constant_override("separation",6)
        list.add_child(row)
        var art := TextureRect.new()
        var art_path := "res://assets/abilities/icons/"+id+".svg"
        if passive:
            var family := str({"A":"archer","S":"assassin","M":"mage","W":"warrior"}.get(id.left(1),"warrior"))
            art_path = "res://assets/ui/icons/stage05/archetype_"+family+".png"
        if ResourceLoader.exists(art_path): art.texture = load(art_path)
        art.custom_minimum_size = Vector2(40,40)
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        row.add_child(art)
        var info := VBoxContainer.new()
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(info)
        var cap := 10 if floor_number>30 else 5
        var rank := int(levels.get(id,1))
        var tint := Color("cead76") if passive else Color("98d1c9")
        var label := _small_label("%s   %d/%d" % [str(definition.get("name",{}).get("tr",id)),rank,cap],14,tint)
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        info.add_child(label)
        var condition := GameState.ability_status(id,passive)
        var note := "Pasif  ·  "+str(definition.get("archetype","")) if passive else "Aktif  ·  %d mana  ·  %d tur" % [int(definition.get("resource_cost",0)),int(definition.get("cooldown",0))]
        if condition=="OWNED_BUT_EQUIPMENT_LOCKED": note+="  ·  Silah gerekli"
        var hint := _small_label(note,11,Color("c2b8a7"))
        hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        info.add_child(hint)
        var track := HBoxContainer.new()
        info.add_child(track)
        for step in cap:
            var mark := ColorRect.new()
            mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            mark.custom_minimum_size.y = 4
            mark.color = tint if step<rank else Color("34333a")
            track.add_child(mark)
        var upgrade := _make_button("+",Vector2(38,34),15)
        upgrade.disabled = int(GameState.run_data.get("skill_points",0))<=0 or int(levels.get(id,1)) >= (10 if floor_number>30 else 5)
        upgrade.pressed.connect(_upgrade_skill.bind(id))
        row.add_child(upgrade)
    var back := _make_button("GERİ",Vector2(260,42),13)
    back.pressed.connect(_show_pause)
    col.add_child(back)

func _upgrade_skill(id: String) -> void:
    var levels: Dictionary = GameState.run_data.get("ability_levels",{})
    var current := int(levels.get(id,0))
    var cap := 10 if floor_number>30 else 5
    if current<=0 or current>=cap or int(GameState.run_data.get("skill_points",0))<=0: return
    levels[id]=current+1
    GameState.run_data["ability_levels"]=levels
    GameState.run_data["skill_points"]=int(GameState.run_data.get("skill_points",0))-1
    GameState.save_run()
    _refresh_level_label()
    _show_skill_tree()

func _record_floor_story(depth: int) -> void:
    if not GameState.run_data.has("story_archive"): GameState.run_data["story_archive"] = []
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DESCENT_STORIES_PATH))
    if not (parsed is Dictionary): return
    var story: Dictionary = parsed.get(str(depth), {})
    if story.is_empty(): return
    var archive: Array = GameState.run_data.get("story_archive", [])
    for entry: Variant in archive:
        if entry is Dictionary and int(entry.get("floor", 0)) == depth: return
    archive.append({"floor":depth,"title":str(story.get("title", "")),"text":str(story.get("text", ""))})
    GameState.run_data["story_archive"] = archive

func _show_story_archive() -> void:
    _clear_modal()
    menu_layer = _modal_base()
    var box := _modal_box(Vector2(360, minf(room_size.y - 48.0, 560.0)), Vector2((room_size.x-360)*0.5, 24.0))
    menu_layer.add_child(box)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    box.add_child(col)
    col.add_child(_small_label("DERİNLİK KAYITLARI", 22, Color(0.68,0.86,0.86)))
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(scroll)
    var entries := VBoxContainer.new()
    entries.add_theme_constant_override("separation", 10)
    scroll.add_child(entries)
    var archive: Array = GameState.run_data.get("story_archive", completed_story_archive)
    if archive.is_empty(): entries.add_child(_small_label("Henüz bir kayıt bulunamadı.",14,Color(0.7,0.75,0.77)))
    for i in range(archive.size()-1, -1, -1):
        var entry: Dictionary = archive[i]
        entries.add_child(_small_label("KAT %02d  ·  %s" % [int(entry.get("floor", 0)),str(entry.get("title", ""))],15,Color(0.86,0.74,0.51)))
        var body := _small_label(str(entry.get("text", "")),13,Color(0.75,0.79,0.77))
        body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        entries.add_child(body)
    var back := _make_button("GERİ", Vector2(260,44), 13)
    back.pressed.connect(func(): _show_victory() if game_over else _show_pause())
    col.add_child(back)

func _show_victory() -> void:
    _clear_modal()
    menu_layer = _modal_base()
    var box := _modal_box(Vector2(350,320), Vector2((room_size.x-350)*0.5,(room_size.y-320)*0.5))
    menu_layer.add_child(box)
    var col := VBoxContainer.new()
    col.alignment = BoxContainer.ALIGNMENT_CENTER
    col.add_theme_constant_override("separation", 14)
    box.add_child(col)
    col.add_child(_small_label("DERİNLİK TAMAMLANDI",25,Color(0.82,0.75,0.52)))
    col.add_child(_small_label("Otuz beş katın mührü çözüldü.",14,Color(0.75,0.8,0.78)))
    var archive := _make_button("ANILAR",Vector2(260,48),14)
    archive.pressed.connect(_show_story_archive)
    col.add_child(archive)
    var back := _make_button("ANA MENÜ",Vector2(260,46),13)
    back.pressed.connect(_return_to_menu)
    col.add_child(back)

func _show_death() -> void:
    _clear_modal()
    menu_layer = _modal_base()
    var box := _modal_box(Vector2(350,320), Vector2((room_size.x-350)*0.5, (room_size.y-320)*0.5))
    menu_layer.add_child(box)
    var col := VBoxContainer.new()
    col.alignment = BoxContainer.ALIGNMENT_CENTER
    col.add_theme_constant_override("separation", 15)
    box.add_child(col)
    col.add_child(_small_label("IŞIK SÖNDÜ", 27, Color(0.79,0.43,0.4)))
    col.add_child(_small_label("Yok edilen düşman: %d" % kills, 14, Color(0.75,0.8,0.78)))
    var restart := _make_button("YENİDEN DENE", Vector2(260,52), 15)
    restart.pressed.connect(_start_run)
    col.add_child(restart)
    var back := _make_button("ANA MENÜ", Vector2(260,46), 13)
    back.pressed.connect(_return_to_menu)
    col.add_child(back)

func _process(delta: float) -> void:
    if is_instance_valid(menu_backdrop) and menu_backdrop.visible == running: menu_backdrop.visible = not running
    if is_instance_valid(dungeon) and dungeon.visible != (running or game_over): dungeon.visible = running or game_over
    if is_instance_valid(player) and player.visible != (running or game_over): player.visible = running or game_over
    if not running:
        _tick_menu_ambience(delta)
        return
    if paused or game_over: return
    _light_update_elapsed += delta
    if _light_update_elapsed >= 0.05:
        _light_update_elapsed = fmod(_light_update_elapsed, 0.05)
        var light_time := Time.get_ticks_msec() * 0.006
        for light in torch_lights:
            var phase := float(light.get_meta("flicker_phase"))
            var base_energy := float(light.get_meta("base_energy",0.38))
            var flicker_amount := float(light.get_meta("flicker_amount",0.08))
            light.energy = base_energy + flicker_amount * sin(light_time + phase)
    save_timer += delta
    spatial_timer -= delta
    if spatial_timer <= 0.0:
        spatial_timer = 0.35
        _rebuild_enemy_spatial_index()
        _record_discovered_area()
    _tick_active_ability_animation(delta)
    _tick_passive_animation(delta)
    _tick_basic_attack_visual(delta)
    hit_reaction_time = maxf(0.0, hit_reaction_time - delta)
    if hit_reaction_time <= 0.0 and hero_visual_state == HeroVisualState.HIT_REACTION:
        hero_visual_state = HeroVisualState.IDLE
        hero_animation_controller.finish_action()
    if attack_duration > 0.0:
        attack_duration = maxf(0.0, attack_duration - delta)
    dash_time = maxf(0.0, dash_time - delta)
    _update_hero_animation()
    if GameState.has_active_run() and save_timer >= 4.0:
        save_timer = 0.0
        GameState.run_data["player"] = {"health": hp, "mana": mana, "position": [player.global_position.x, player.global_position.y]}
        GameState.store_floor_state(floor_state)
        GameState.save_run()
    if hp <= 0.0: _end_run()
    _check_stairs_arrival()
    var shadow_state := "%s:%s:%s" % [running, paused, game_over]
    var shadow_position := player.position if is_instance_valid(player) else Vector2.ZERO
    var debug_now := OS.is_debug_build() and (Input.is_key_pressed(KEY_F3) or bool(get_meta("stage43_force_debug", false)))
    if shadow_position.distance_squared_to(_last_shadow_position) > 0.01 or shadow_state != _last_shadow_state or debug_now != _last_debug_state:
        _last_shadow_position = shadow_position
        _last_shadow_state = shadow_state
        _last_debug_state = debug_now
        queue_redraw()
    if hp != _last_hud_hp:
        health_bar.value = hp
        _last_hud_hp = hp
    if mana != _last_hud_mana:
        mana_bar.value = mana
        _last_hud_mana = mana

func _tick_basic_attack_visual(delta: float) -> void:
    if not attack_action_active: return
    attack_animation_time -= delta
    if not attack_contact_done and hero_sprite.animation == attack_expected_animation and hero_sprite.frame >= attack_contact_frame:
        _resolve_basic_attack_contact()
    var clip_finished := hero_sprite.animation == attack_expected_animation and not hero_sprite.is_playing()
    var watchdog_expired := attack_animation_time < -1.0
    if (clip_finished or watchdog_expired) and not attack_waiting_projectile:
        # A renderer hiccup or interrupted AnimatedSprite must not silently eat
        # an already accepted turn before its impact event has resolved.
        if not attack_contact_done:
            _resolve_basic_attack_contact()
            if attack_waiting_projectile: return
        _complete_basic_attack_action()

func _resolve_basic_attack_contact() -> void:
    if attack_contact_done: return
    attack_contact_done = true
    if bool(get_tree().root.get_meta("stage_46_qa", false)):
        print("QA_CONTACT target_valid=%s target=%s distance=%.2f range=%.2f los=%s" % [str(is_instance_valid(pending_attack_enemy)), str(pending_attack_enemy.record.get("enemy_id", "") if is_instance_valid(pending_attack_enemy) else ""), player.global_position.distance_to(pending_attack_enemy.global_position) if is_instance_valid(pending_attack_enemy) else -1.0, float(pending_attack_profile.get("range", 0.0)) + (pending_attack_enemy.target_radius if is_instance_valid(pending_attack_enemy) else 0.0), str(is_instance_valid(pending_attack_enemy) and dungeon.has_line_of_sight(dungeon.to_local(player.global_position), dungeon.to_local(pending_attack_enemy.global_position)))])
    if pending_attack_profile.get("projectile", "").is_empty():
        _apply_basic_damage(pending_attack_enemy, pending_attack_profile)
    else:
        attack_waiting_projectile = _spawn_combat_projectile(pending_attack_enemy, pending_attack_profile)

func _complete_basic_attack_action() -> void:
    if not attack_action_active: return
    attack_action_active = false
    attack_duration = 0.0
    hero_visual_state = HeroVisualState.IDLE
    hero_animation_controller.finish_action()
    if is_instance_valid(combat_controller):
        combat_controller.state = LAGCombatController.CombatState.FACE_TARGET if combat_controller.target_is_valid() else LAGCombatController.CombatState.IDLE
    pending_attack_enemy = null
    pending_attack_profile.clear()
    player_action_animation_finished.emit()

func _physics_process(delta: float) -> void:
    # All world movement is resolved as one grid step per player action.
    if not running or paused or game_over or not is_instance_valid(player): move_dir = Vector2.ZERO

func _move_player_safely(movement: Vector2) -> void:
    var next_x := player.global_position + Vector2(movement.x, 0.0)
    if _is_player_position_walkable(next_x): player.global_position.x = next_x.x
    var next_y := player.global_position + Vector2(0.0, movement.y)
    if _is_player_position_walkable(next_y): player.global_position.y = next_y.y

func _is_player_position_walkable(world_position: Vector2) -> bool:
    return dungeon.is_world_position_walkable(dungeon.to_local(world_position))

var bound_weapon_instance := "_"
func _update_hero_animation() -> void:
    var instance := str(GameState.run_data.get("equipment",{}).get("weapon",""))
    if instance != bound_weapon_instance or (not instance.is_empty() and equipment_attachment.current.is_empty()):
        equipment_attachment.apply_definition(_equipped_weapon_definition())
        bound_weapon_instance = instance
    if hero_visual_state in [HeroVisualState.ATTACKING, HeroVisualState.CASTING, HeroVisualState.HIT_REACTION, HeroVisualState.DYING, HeroVisualState.DEAD]:
        equipment_attachment.apply_pose(hero_animation_controller.active_clip, hero_animation_controller.active_direction, hero_sprite.frame)
        return
    if hero_step_paused and hero_visual_state == HeroVisualState.MOVING:
        equipment_attachment.apply_pose(hero_animation_controller.active_clip, hero_animation_controller.active_direction, hero_sprite.frame)
        return
    var direction := "s"
    var angle := wrapf(facing.angle(), -PI, PI)
    if angle >= -PI/8 and angle < PI/8: direction = "e"
    elif angle >= PI/8 and angle < 3*PI/8: direction = "se"
    elif angle >= 3*PI/8 and angle < 5*PI/8: direction = "s"
    elif angle >= 5*PI/8 and angle < 7*PI/8: direction = "sw"
    elif angle >= 7*PI/8 or angle < -7*PI/8: direction = "w"
    elif angle >= -7*PI/8 and angle < -5*PI/8: direction = "nw"
    elif angle >= -5*PI/8 and angle < -3*PI/8: direction = "n"
    else: direction = "ne"
    if dash_time > 0.0:
        hero_visual_state = HeroVisualState.MOVING
        hero_animation_controller.play_run(direction)
    else:
        var moving := move_dir.length() > 0.12
        hero_visual_state = HeroVisualState.MOVING if moving else HeroVisualState.IDLE
        hero_animation_controller.play_locomotion(direction, moving, WALK_WORLD_SPEED * move_dir.length())
    equipment_attachment.apply_pose(hero_animation_controller.active_clip, direction, hero_sprite.frame)

func _locomotion_animation(direction: String) -> String:
    return "walk_" + direction

func _draw() -> void:
    if running and not paused and not game_over:
        var p := player.position
        draw_set_transform(p + Vector2(0, 1), 0.0, Vector2(1.65 * hero_sprite.scale.x, 0.42 * hero_sprite.scale.y))
        draw_circle(Vector2.ZERO, 12.0, Color(0.012,0.02,0.036,0.42))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if OS.is_debug_build() and (Input.is_key_pressed(KEY_F3) or bool(get_meta("stage43_force_debug", false))) and is_instance_valid(player):
        var origin := player.position
        draw_circle(origin, 3.5, Color(0.25, 0.95, 0.93, 0.95))
        draw_rect(Rect2(origin + HERO_VISUAL_PROFILE.ROOT_OFFSET * hero_sprite.scale, Vector2(HERO_VISUAL_PROFILE.CANVAS_SIZE) * hero_sprite.scale), Color(0.2, 0.9, 0.8, 0.8), false, 1.0)
        draw_arc(origin + Vector2(0, 1), 12.0, 0.0, TAU, 24, Color(0.95,0.75,0.26,0.9), 1.0)
        draw_arc(origin, 10.0, 0.0, TAU, 24, Color(0.35,0.85,0.55,0.9), 1.0)
        draw_line(origin + Vector2(-4, 0), origin + Vector2(4, 0), Color(0.25,0.95,0.93,0.95), 1.0)
        draw_line(origin + Vector2(0, -4), origin + Vector2(0, 4), Color(0.25,0.95,0.93,0.95), 1.0)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("pause") and running and not game_over:
        _toggle_pause()
        return
    if not running or paused or game_over: return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_SPACE: _attack(); return
        if event.keycode == KEY_SHIFT: _dash(); return
        if event.keycode == KEY_Q: _activate_assigned_slot(0); return
        if event.keycode == KEY_E: _activate_assigned_slot(1); return
        var direction := Vector2(
            float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
            float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
        )
        if direction == Vector2.ZERO:
            if event.keycode in [KEY_W, KEY_UP]: direction = Vector2.UP
            elif event.keycode in [KEY_S, KEY_DOWN]: direction = Vector2.DOWN
            elif event.keycode in [KEY_A, KEY_LEFT]: direction = Vector2.LEFT
            elif event.keycode in [KEY_D, KEY_RIGHT]: direction = Vector2.RIGHT
        if direction != Vector2.ZERO:
            _request_manual_step(direction)
            return
    var viewport_position := Vector2.ZERO
    var move_tap := false
    if event is InputEventScreenTouch:
        if event.pressed: return
        viewport_position = event.position
        move_tap = true
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
        viewport_position = event.position
        move_tap = true
    if move_tap:
        _handle_world_tap(_viewport_to_world(viewport_position))

func _input(event: InputEvent) -> void:
    if not running or paused or game_over or not is_instance_valid(game_camera): return
    if event is InputEventScreenTouch:
        if event.pressed:
            _touch_points[event.index] = event.position
            if _touch_points.size() >= 2:
                _begin_camera_pinch()
                get_viewport().set_input_as_handled()
        else:
            var was_pinch := _pinch_active
            _touch_points.erase(event.index)
            if was_pinch:
                get_viewport().set_input_as_handled()
                if _touch_points.is_empty():
                    _pinch_active = false
                    GameState.set_setting("camera_columns", _current_camera_columns())
        return
    if event is InputEventScreenDrag and _touch_points.has(event.index):
        _touch_points[event.index] = event.position
        if _pinch_active:
            _update_camera_pinch()
            get_viewport().set_input_as_handled()

func _begin_camera_pinch() -> void:
    var ids: Array = _touch_points.keys()
    if ids.size() < 2: return
    var first: Vector2 = _touch_points[ids[0]]
    var second: Vector2 = _touch_points[ids[1]]
    _pinch_start_distance = first.distance_to(second)
    if _pinch_start_distance < 1.0: return
    _pinch_start_columns = _current_camera_columns()
    _pinch_active = true

func _update_camera_pinch() -> void:
    if not _pinch_active or _pinch_start_distance <= 0.0: return
    var ids: Array = _touch_points.keys()
    if ids.size() < 2: return
    var first: Vector2 = _touch_points[ids[0]]
    var second: Vector2 = _touch_points[ids[1]]
    var columns := _pinch_start_columns * (_pinch_start_distance / maxf(1.0, first.distance_to(second)))
    _apply_camera_columns(columns, false)

func _current_camera_columns() -> float:
    if not is_instance_valid(game_camera): return DEFAULT_CAMERA_COLUMNS
    var visible_world_width := room_size.x / maxf(0.001, game_camera.zoom.x)
    return clampf(visible_world_width / float(dungeon.TILE), MIN_CAMERA_COLUMNS, MAX_CAMERA_COLUMNS)

func _apply_camera_columns(columns: float, persist: bool) -> void:
    if not is_instance_valid(game_camera): return
    var selected_columns := clampf(columns, MIN_CAMERA_COLUMNS, MAX_CAMERA_COLUMNS)
    var zoom_value := room_size.x / (float(dungeon.TILE) * selected_columns)
    game_camera.zoom = Vector2.ONE * zoom_value
    if persist: GameState.set_setting("camera_columns", selected_columns)

func _handle_world_tap(world_position: Vector2) -> void:
    if not running or paused or game_over: return
    if get_tree().root.has_meta("stage_46_qa_node"):
        var qa_node: Variant = get_tree().root.get_meta("stage_46_qa_node")
        if qa_node is Node and is_instance_valid(qa_node): qa_node.call("_record_touch", world_position)
    if not turn_manager.is_waiting():
        _queue_player_command(world_position)
        return
    _resolve_world_tap(world_position)

func _queue_player_command(world_position: Vector2) -> void:
    pending_door_interaction = Vector2i(-1, -1)
    var selected := TARGET_SELECTOR.select_at(world_position, player, enemy_nodes, dungeon)
    if is_instance_valid(selected):
        pending_player_command = {"kind": "attack", "enemy_id": str(selected.record.get("enemy_id", ""))}
    else:
        # Preserve the original intent. A floor tap queued during an action is
        # never reinterpreted as an attack after enemies have moved.
        pending_player_command = {"kind": "move", "position": world_position}
    # Keep the executing attack's captured target/profile intact; only cancel its
    # follow-up intent and navigation. The last tap replaces this single slot.
    auto_walk = false
    attack_after_approach = false
    manual_escape_step = false
    stairs_requested = false
    navigation.cancel_movement()
    combat_controller.clear_target()
    if not attack_action_active and ability_animation_id.is_empty() and not player_step_tween_active:
        move_dir = Vector2.ZERO

func _resolve_world_tap(world_position: Vector2) -> void:
    var selected := TARGET_SELECTOR.select_at(world_position, player, enemy_nodes, dungeon)
    if is_instance_valid(selected):
        _command_attack_target(selected)
        return
    _resolve_world_interaction(world_position)

func _resolve_world_interaction(world_position: Vector2) -> void:
    pending_door_interaction = Vector2i(-1, -1)
    combat_controller.clear_target()
    hero_step_paused = false
    var tapped_pickup: Node2D
    var pickup_distance := 38.0
    for pickup in loot_nodes:
        if not is_instance_valid(pickup): continue
        var distance: float = pickup.global_position.distance_to(world_position)
        if distance <= pickup_distance:
            tapped_pickup = pickup; pickup_distance = distance
    if is_instance_valid(tapped_pickup):
        stairs_requested = false
        if tapped_pickup.global_position.distance_to(player.global_position) < 38.0:
            turn_manager.submit("pickup", func(): return bool(tapped_pickup.call("collect_now")))
        else:
            manual_escape_step = _visible_threat_nearby()
            auto_walk = navigation.request_move_to(tapped_pickup.global_position)
            _continue_auto_walk()
    elif world_position.distance_to(dungeon.to_global(dungeon.stairs_position)) <= 40.0:
        stairs_requested = true
        manual_escape_step = _visible_threat_nearby()
        auto_walk = navigation.request_move_to(dungeon.to_global(dungeon.stairs_position))
        _continue_auto_walk()
    else:
        stairs_requested = false
        attack_after_approach = false
        manual_escape_step = _visible_threat_nearby()
        var tapped_cell := dungeon.world_to_cell(dungeon.to_local(world_position))
        if dungeon.vault_plan != null and dungeon.vault_plan.doors.has(tapped_cell) and dungeon.vault_plan.blocked(tapped_cell):
            _request_tapped_door(tapped_cell)
            return
        auto_walk = navigation.request_move_to(world_position)
        _continue_auto_walk()

func _request_tapped_door(door_cell: Vector2i) -> void:
    var player_cell := dungeon.world_to_cell(dungeon.to_local(player.global_position))
    var approach_cell: Vector2i = dungeon._resolve_door_approach_cell(player_cell, door_cell)
    if approach_cell.x < 0:
        pending_door_interaction = Vector2i(-1, -1)
        navigation.cancel_movement()
        return
    var approach_position := dungeon.to_global(dungeon.cell_to_world_center(approach_cell))
    pending_door_interaction = door_cell
    auto_walk = navigation.request_move_to(approach_position)
    _continue_auto_walk()

func _resolve_move_command(world_position: Vector2) -> void:
    pending_door_interaction = Vector2i(-1, -1)
    combat_controller.clear_target()
    hero_step_paused = false
    stairs_requested = false
    attack_after_approach = false
    auto_walk = false
    manual_escape_step = false
    var destination := _resolve_unoccupied_move_destination(world_position)
    if destination == Vector2.ZERO:
        navigation.cancel_movement()
        move_dir = Vector2.ZERO
        _update_hero_animation()
        return
    manual_escape_step = _visible_threat_nearby()
    auto_walk = navigation.request_move_to(destination)
    _continue_auto_walk()

func _resolve_unoccupied_move_destination(world_position: Vector2) -> Vector2:
    var local_position := dungeon.to_local(world_position)
    var target_cell := dungeon.world_to_cell(local_position)
    if not dungeon.is_world_walkable(dungeon.cell_to_world_center(target_cell)): return Vector2.ZERO
    var candidate := dungeon.to_global(dungeon.cell_to_world_center(target_cell))
    if not _is_player_position_walkable(candidate) or _enemy_occupies_position(candidate): return Vector2.ZERO
    if player.global_position.distance_to(candidate) > float(dungeon.TILE) * 0.75:
        var candidate_path := navigation.calculate_path(candidate)
        if candidate_path.is_empty(): return Vector2.ZERO
        var first_step := 0
        while first_step < candidate_path.size() and player.global_position.distance_to(candidate_path[first_step]) <= 5.0: first_step += 1
        if first_step < candidate_path.size() and _enemy_occupies_position(candidate_path[first_step]): return Vector2.ZERO
    return candidate

func _enemy_occupies_position(world_position: Vector2, except_enemy: DungeonEnemy = null) -> bool:
    for enemy in enemy_nodes:
        if not is_instance_valid(enemy) or enemy.dead or enemy == except_enemy: continue
        if enemy.global_position.distance_to(world_position) <= maxf(14.0, enemy.target_radius * 0.72): return true
    return false

func _command_attack_target(selected: DungeonEnemy) -> void:
    if not is_instance_valid(selected) or selected.dead: return
    stairs_requested = false
    manual_escape_step = false
    auto_walk = false
    attack_after_approach = false
    navigation.cancel_movement()
    move_dir = Vector2.ZERO
    combat_controller.select_target(selected)
    var profile := WEAPON_PROFILE.from_equipment(_equipped_weapon_definition(), GameState.stat_totals())
    if combat_controller.in_attack_range():
        facing = player.global_position.direction_to(selected.global_position)
        _update_hero_animation()
        turn_manager.submit("attack", Callable(self, "_perform_target_attack"))
        return
    if str(profile.get("kind", "")) in ["bow", "focus"]:
        _show_status("HEDEF MENZİL DIŞINDA", Color(0.76,0.72,0.61))
        combat_controller.clear_target()
        return
    var attack_position := combat_controller.best_approach_position()
    if attack_position != Vector2.ZERO and navigation.request_move_to(attack_position):
        attack_after_approach = true
        auto_walk = true
        _continue_auto_walk()

func _viewport_to_world(viewport_position: Vector2) -> Vector2:
    return get_viewport().get_canvas_transform().affine_inverse() * viewport_position

func _attack() -> void:
    if not running or paused or game_over or not turn_manager.is_waiting(): return
    if not is_instance_valid(combat_controller): return
    var selected: DungeonEnemy
    if combat_controller.target_is_valid():
        selected = combat_controller.target
    else:
        var profile: Dictionary = WEAPON_PROFILE.from_equipment(_equipped_weapon_definition(), GameState.stat_totals())
        selected = TARGET_SELECTOR.select_best_attack_target(player, enemy_nodes, profile, navigation, dungeon)
    if not is_instance_valid(selected):
        combat_controller.clear_target()
        _show_status("GÖRÜNÜR MENZİLDE HEDEF YOK", Color(0.65,0.69,0.71))
        _refresh_combat_controls()
        return
    _command_attack_target(selected)

func _perform_target_attack() -> Variant:
    if not combat_controller.target_is_valid() or not combat_controller.in_attack_range(): return false
    pending_attack_enemy = combat_controller.target
    pending_attack_profile = combat_controller.current_profile()
    facing = player.global_position.direction_to(pending_attack_enemy.global_position)
    var direction := _hero_direction()
    var animation_type := str(pending_attack_profile.get("animation", "unarmed"))
    var next_combo := mini(3, combo_stage + 1) if combo_window > 0.0 else 1
    if not hero_animation_controller.can_play_attack(animation_type, next_combo, direction):
        pending_attack_enemy = null
        pending_attack_profile.clear()
        combat_controller.state = LAGCombatController.CombatState.FACE_TARGET
        return false
    if not combat_controller.attack_once(): return false
    navigation.cancel_movement()
    auto_walk = false
    attack_after_approach = false
    manual_escape_step = false
    move_dir = Vector2.ZERO
    var timing := _begin_combat_visual(animation_type)
    if timing.is_empty():
        pending_attack_enemy = null
        pending_attack_profile.clear()
        combat_controller.state = LAGCombatController.CombatState.FACE_TARGET
        return false
    attack_contact_frame = int(timing.get("event_frame", 6))
    attack_expected_animation = str(timing.get("animation", "")) + "_" + _hero_direction()
    attack_animation_time = float(timing.get("duration", 0.8))
    attack_contact_done = false
    attack_waiting_projectile = false
    attack_action_active = true
    return player_action_animation_finished

func _request_manual_step(direction: Vector2) -> void:
    auto_walk = false
    navigation.cancel_movement()
    combat_controller.clear_target()
    var cell := dungeon.world_to_cell(dungeon.to_local(player.global_position))
    var next_cell := cell + Vector2i(roundi(direction.x), roundi(direction.y))
    if dungeon.vault_plan != null and dungeon.vault_plan.doors.has(next_cell) and dungeon.vault_plan.blocked(next_cell):
        _submit_vault_door_interaction(next_cell)
        return
    var destination := dungeon.to_global(dungeon.cell_to_world_center(next_cell))
    if dungeon.can_step_between_cells(cell, next_cell) and not _enemy_occupies_position(destination):
        if not turn_manager.is_waiting():
            _queue_player_command(destination)
            return
        navigation.request_move_to(destination)
        turn_manager.submit("move", Callable(self, "_perform_navigation_step"))

func _submit_vault_door_interaction(door_cell: Vector2i) -> void:
    var plan = dungeon.vault_plan
    var player_cell := dungeon.world_to_cell(dungeon.to_local(player.global_position))
    var state: String = plan.doors.get(door_cell, "")
    if state == "locked" and not bool(floor_state.get("vault_key_taken", false)):
        _show_status("Bu kapı için anahtar gerekiyor", Color(0.9,0.57,0.4))
        return
    turn_manager.submit("interact", func():
        var result: String = plan.interact(player_cell, door_cell, bool(floor_state.get("vault_key_taken", false)))
        if result == "invalid" or result == "need_key": return false
        plan.observe(player_cell)
        _refresh_vault_enemy_visibility()
        Bridge.sync(dungeon, plan)
        dungeon.queue_redraw()
        dungeon.update_vault_view(player_cell,bool(floor_state.get("vault_key_taken",false)),true)
        floor_state["vault"] = plan.save_state()
        GameState.store_floor_state(floor_state)
        GameState.save_run()
        return true
    )

func _perform_navigation_step() -> Variant:
    if not is_instance_valid(navigation) or not navigation.active: return false
    navigation.advance_waypoint()
    while navigation.active and navigation.waypoint_index < navigation.route.size() and player.global_position.distance_to(navigation.route[navigation.waypoint_index]) <= 5.0:
        navigation.advance_waypoint()
    if not navigation.active or navigation.waypoint_index >= navigation.route.size(): return false
    var destination: Vector2 = navigation.route[navigation.waypoint_index]
    if player.global_position.distance_to(destination) > float(dungeon.TILE) * 1.5: return false
    if dungeon.vault_plan != null:
        var step_cell := dungeon.world_to_cell(dungeon.to_local(destination))
        if dungeon.vault_plan.doors.has(step_cell) and dungeon.vault_plan.blocked(step_cell):
            var from_cell := dungeon.world_to_cell(dungeon.to_local(player.global_position))
            var result: String = dungeon.vault_plan.interact(from_cell,step_cell,bool(floor_state.get("vault_key_taken",false)))
            if result == "need_key":
                _show_status("Bu kapı için anahtar gerekiyor", Color(0.9,0.57,0.4))
                return false
            if result == "invalid": return false
            dungeon.vault_plan.observe(from_cell)
            _refresh_vault_enemy_visibility()
            Bridge.sync(dungeon,dungeon.vault_plan)
            dungeon.queue_redraw()
            dungeon.update_vault_view(from_cell,bool(floor_state.get("vault_key_taken",false)),true)
            floor_state["vault"] = dungeon.vault_plan.save_state()
            GameState.store_floor_state(floor_state)
            GameState.save_run()
            return true
    if not _is_player_position_walkable(destination) or _enemy_occupies_position(destination):
        navigation.cancel_movement()
        hero_step_paused = false
        move_dir = Vector2.ZERO
        hero_visual_state = HeroVisualState.IDLE
        _update_hero_animation()
        return false
    move_dir = player.global_position.direction_to(destination)
    hero_step_paused = false
    hero_visual_state = HeroVisualState.MOVING
    facing = move_dir
    player_step_tween_active = true
    var tween := player.create_tween()
    # A 12-frame gait at 24 fps has foot contacts 6 frames apart. Matching a
    # 32 px tile to those 250 ms keeps the feet in phase at a constant speed.
    var step_duration := player.global_position.distance_to(destination) / WALK_WORLD_SPEED
    tween.tween_property(player, "global_position", destination, step_duration).set_trans(Tween.TRANS_LINEAR)
    tween.finished.connect(func():
        player_step_tween_active = false
        navigation.advance_waypoint()
        _emit_passive_event("moved")
        _check_vault_key()
        move_dir = Vector2.ZERO
        if navigation.active:
            # Enemy turns happen at tile boundaries. Hold the last planted-foot
            # pose through that turn, then resume the same animation phase.
            if hero_sprite.animation.begins_with("walk_"):
                var contact_frame := 0 if hero_sprite.frame < 3 or hero_sprite.frame > 8 else 6
                hero_sprite.frame = contact_frame
                hero_sprite.frame_progress = 0.0
                hero_sprite.pause()
            hero_step_paused = true
        else:
            hero_step_paused = false
            hero_visual_state = HeroVisualState.IDLE
        if not navigation.active:
            _update_hero_animation()
    )
    return tween.finished

func _continue_auto_walk() -> void:
    if not auto_walk or not turn_manager.is_waiting(): return
    if attack_after_approach and not combat_controller.target_is_valid():
        auto_walk = false
        attack_after_approach = false
        navigation.cancel_movement()
        move_dir = Vector2.ZERO
        hero_step_paused = false
        hero_visual_state = HeroVisualState.IDLE
        _update_hero_animation()
        return
    var threat_nearby := _visible_threat_nearby()
    var deliberate_attack_approach := attack_after_approach and combat_controller.target_is_valid()
    if threat_nearby and not manual_escape_step and not deliberate_attack_approach:
        auto_walk = false
        pending_door_interaction = Vector2i(-1, -1)
        navigation.cancel_movement()
        move_dir = Vector2.ZERO
        hero_step_paused = false
        hero_visual_state = HeroVisualState.IDLE
        _update_hero_animation()
        return
    if not threat_nearby: manual_escape_step = false
    if attack_after_approach and combat_controller.target_is_valid() and combat_controller.in_attack_range():
        auto_walk = false
        attack_after_approach = false
        navigation.cancel_movement()
        move_dir = Vector2.ZERO
        hero_step_paused = false
        hero_visual_state = HeroVisualState.IDLE
        facing = player.global_position.direction_to(combat_controller.target.global_position)
        _update_hero_animation()
        turn_manager.submit("attack", Callable(self, "_perform_target_attack"))
        return
    if not navigation.active:
        auto_walk = false
        move_dir = Vector2.ZERO
        hero_step_paused = false
        hero_visual_state = HeroVisualState.IDLE
        _update_hero_animation()
        if pending_door_interaction.x >= 0:
            var door_cell := pending_door_interaction
            pending_door_interaction = Vector2i(-1, -1)
            _submit_vault_door_interaction(door_cell)
            return
        if attack_after_approach and combat_controller.target_is_valid():
            var pos := combat_controller.best_approach_position()
            if pos != Vector2.ZERO and navigation.request_move_to(pos): auto_walk = true; _continue_auto_walk()
        return
    var escape_step := manual_escape_step and threat_nearby
    var accepted := turn_manager.submit("move", Callable(self, "_perform_navigation_step"))
    if accepted and escape_step: manual_escape_step = false
    elif not accepted:
        # An invalid/occupied next waypoint must not leave automatic walking
        # armed with an inactive route. Otherwise the hero can remain in a
        # locomotion clip and ignore later escape commands.
        if bool(get_tree().root.get_meta("stage_46_qa", false)):
            print("QA_MOVE_REJECTED position=%s destination=%s waypoint=%d route=%d turn=%s target=%s" % [str(player.global_position),str(navigation.destination),navigation.waypoint_index,navigation.route.size(),str(turn_manager.state),combat_controller.selected_enemy_id])
        auto_walk = false
        attack_after_approach = false
        manual_escape_step = false
        navigation.cancel_movement()
        combat_controller.clear_target()
        move_dir = Vector2.ZERO
        hero_step_paused = false
        hero_visual_state = HeroVisualState.IDLE
        _update_hero_animation()

func _on_turn_finished(_number: int) -> void:
    _refresh_combat_controls()
    if not pending_player_command.is_empty():
        var command := pending_player_command
        pending_player_command = {}
        if str(command.get("kind", "")) == "attack":
            var target := get_enemy_by_id(str(command.get("enemy_id", "")))
            if is_instance_valid(target) and TARGET_SELECTOR.is_visible_target(target, player, dungeon):
                _command_attack_target(target)
        elif str(command.get("kind", "")) == "move":
            _resolve_move_command(command.get("position", Vector2.ZERO))
        else:
            _resolve_world_interaction(command.get("position", Vector2.ZERO))
        return
    if _collect_adjacent_pickup(): return
    if auto_walk: _continue_auto_walk()
    _check_stairs_arrival()

func _collect_adjacent_pickup() -> bool:
    for pickup in loot_nodes:
        if is_instance_valid(pickup) and pickup.global_position.distance_to(player.global_position) < 36.0:
            turn_manager.submit("pickup", func(): return bool(pickup.call("collect_now")))
            return true
    return false

func _visible_threat_nearby() -> bool:
    for enemy in enemy_nodes:
        if not is_instance_valid(enemy) or enemy.dead: continue
        if attack_after_approach and enemy == combat_controller.target: continue
        if player.global_position.distance_to(enemy.global_position) <= enemy.detection_range and dungeon.has_line_of_sight(dungeon.to_local(player.global_position), dungeon.to_local(enemy.global_position)): return true
    return false

func _wait_turn() -> void:
    turn_manager.submit("wait", Callable(self, "_do_wait"))

func _do_wait() -> bool:
    auto_walk = false
    navigation.cancel_movement()
    combat_controller.clear_target()
    return true

func get_enemy_by_id(enemy_id: String) -> DungeonEnemy:
    for enemy in enemy_nodes:
        if is_instance_valid(enemy) and str(enemy.record.get("enemy_id", "")) == enemy_id: return enemy
    return null

func perform_enemy_turn(enemy: DungeonEnemy) -> Variant:
    if not is_instance_valid(enemy) or enemy.dead: return null
    _effect_actor_id = str(enemy.record.get("enemy_id", ""))
    turn_effects.advance(_effect_actor_id, Callable(self, "_apply_enemy_turn_effect"))
    return enemy.perform_turn_action()

var _effect_actor_id := ""

func _apply_enemy_turn_effect(effect_id: String, magnitude: float) -> void:
    if effect_id == "poison":
        var enemy := get_enemy_by_id(_effect_actor_id)
        if is_instance_valid(enemy): enemy.take_damage(magnitude)
    elif effect_id in ["freeze", "stun"]:
        var slowed := get_enemy_by_id(_effect_actor_id)
        if is_instance_valid(slowed): slowed.skip_next_action = true

func apply_turn_effect(actor_id: String, effect_id: String, turns: int, magnitude: float, trigger: String = "turn") -> void:
    turn_effects.apply(actor_id, effect_id, turns, magnitude, trigger)

func _sync_action_speed() -> void:
    if not is_instance_valid(turn_manager): return
    turn_manager.scheduler.player_speed = maxf(25.0, 100.0 + float(GameState.stat_totals().get("attack_speed", 0.0)))

func _apply_player_turn_effect(effect_id: String, magnitude: float) -> void:
    if effect_id == "poison": _on_health_changed(hp - magnitude)
    elif effect_id == "health_regen": _on_health_changed(hp + magnitude)
    elif effect_id == "mana_regen": mana = minf(100.0, mana + magnitude)

func is_enemy_near_camera(enemy: DungeonEnemy) -> bool:
    return is_instance_valid(enemy) and player.global_position.distance_to(enemy.global_position) < 540.0

func on_turn_effects_advanced(action_kind: String) -> void:
    for ability_id: String in ability_cooldowns.keys():
        if ability_id != ability_cooldown_started_id: ability_cooldowns[ability_id] = maxi(0, int(ability_cooldowns[ability_id]) - 1)
    if dash_cooldown > 0.0 and not dash_used_this_action: dash_cooldown = maxf(0.0, dash_cooldown - 1.0)
    if invulnerable > 0.0: invulnerable = maxf(0.0, invulnerable - 1.0)
    turn_effects.advance("player", Callable(self, "_apply_player_turn_effect"))
    ability_cooldown_started_id = ""
    dash_used_this_action = false
    combo_window = 0.0
    if action_kind == "move" and is_instance_valid(player): _record_discovered_area()

func save_turn_state() -> void:
    if not GameState.has_active_run(): return
    for enemy in enemy_nodes:
        if not is_instance_valid(enemy): continue
        var enemy_id := str(enemy.record.get("enemy_id", ""))
        enemy.record["action_energy"] = float(turn_manager.scheduler.actor_energy.get(enemy_id, 0.0))
        enemy.record["action_speed"] = float(turn_manager.scheduler.actor_speeds.get(enemy_id, 100.0))
        enemy._sync_record()
    GameState.run_data["turn_state"] = turn_manager.save_state()
    GameState.run_data["turn_effects"] = turn_effects.snapshot()
    GameState.run_data["ability_cooldowns_turns"] = ability_cooldowns.duplicate(true)
    GameState.run_data["dash_cooldown_turns"] = int(dash_cooldown)
    GameState.run_data["player"] = {"health":hp,"mana":mana,"position":[player.global_position.x,player.global_position.y]}
    GameState.store_floor_state(floor_state)
    GameState.save_run()

func _begin_combat_visual(animation_type: String) -> Dictionary:
    if not ability_animation_id.is_empty(): return {}
    if combo_window <= 0.0: combo_stage = 1
    else: combo_stage = mini(3, combo_stage + 1)
    var attack_timing := hero_animation_controller.begin_attack(animation_type, combo_stage, _hero_direction())
    if attack_timing.is_empty(): return {}
    hero_visual_state = HeroVisualState.ATTACKING
    attack_duration = float(attack_timing.get("duration", 0.8))
    equipment_attachment.apply_pose(hero_animation_controller.active_clip, _hero_direction(), hero_sprite.frame)
    combo_window = 0.85
    return attack_timing

func _hero_direction() -> String:
    var angle := wrapf(facing.angle(), -PI, PI)
    if angle >= -PI/8 and angle < PI/8: return "e"
    if angle < -3*PI/8 and angle >= -5*PI/8: return "n"
    if angle >= 3*PI/8 and angle < 5*PI/8: return "s"
    if angle >= PI/8 and angle < 3*PI/8: return "se"
    if angle >= 5*PI/8 and angle < 7*PI/8: return "sw"
    if angle >= 7*PI/8 or angle < -7*PI/8: return "w"
    if angle < -PI/8 and angle >= -3*PI/8: return "ne"
    return "nw"

func _resolve_attack() -> void:
    _attack()

func _equipped_weapon_definition() -> Dictionary:
    if not GameState.has_active_run(): return {}
    var instance_id := str(GameState.run_data.get("equipment", {}).get("weapon", ""))
    if instance_id.is_empty(): return {}
    for item: Dictionary in GameState.run_data.get("inventory", []):
        if str(item.get("instance_id", "")) == instance_id:
            return _item_definition(str(item.get("definition_id", "")))
    return {}

func _equipped_trait_power(trait_id: int) -> float:
    var total := 0.0
    for definition: Dictionary in GameState.equipped_definitions():
        if int(definition.get("trait",-1)) == trait_id: total += float(definition.get("power",0.0))
    return total

func _ability_resource_cost(ability: Dictionary) -> float:
    return maxf(1.0,float(ability.get("resource_cost",12.0))-_equipped_trait_power(2))

func _skill_rank(skill_id: String) -> int:
    return int(GameState.run_data.get("ability_levels",{}).get(skill_id,0)) if GameState.has_active_run() else 0

func _player_max_health() -> float:
    return float(GameState.stat_totals().get("max_health",100.0))+float(_skill_rank("WP05"))*10.0 if GameState.has_active_run() else 100.0

func _weapon_skill_bonus(profile: Dictionary, target: DungeonEnemy = null) -> float:
    var kind := str(profile.get("kind","unarmed"))
    var group := "A" if kind=="bow" else ("M" if kind=="focus" else ("S" if kind=="dagger" else "W"))
    var total := 0.0
    var levels: Dictionary = GameState.run_data.get("ability_levels",{})
    for skill_id: Variant in levels.keys():
        var id := str(skill_id)
        if id.length()<3: continue
        var suffix := int(id.right(2))
        if id.begins_with(group) or suffix in [3,5,8,12,14,19]:
            total += float(levels[id])*(0.25+0.12*float(suffix%5))
    if group=="A" and target!=null: total += float(_skill_rank("AP03"))*player.global_position.distance_to(target.global_position)/float(dungeon.TILE)
    if group=="W": total += float(_skill_rank("WP04"))*(1.0-hp/maxf(1.0,_player_max_health()))*4.0
    if group=="S" and target!=null and target.health>=float(target.record.get("maximum_health",target.health)): total += float(_skill_rank("SP13"))*3.0
    if group=="M": total += float(_skill_rank("MP08")+_skill_rank("MP11"))
    return total

func _roll_basic_damage(profile: Dictionary, target: DungeonEnemy = null) -> Array:
    var base := float(profile.get("base_damage", 8.0)) * float(profile.get("damage_scale", 1.0))
    base += _weapon_skill_bonus(profile,target)
    var buffs: Dictionary = turn_effects.effects.get("player",{})
    if buffs.has("rage") or buffs.has("roar") or buffs.has("clone") or buffs.has("storm"): base *= 1.6
    if buffs.has("focus") or buffs.has("veil"): base *= 1.75
    base += float(_skill_rank("MP14"))*0.75
    var critical := randf() < clampf(float(profile.get("critical_chance", 0.0)) + _equipped_trait_power(0)*0.01,0.0,0.85)
    critical = critical or randf() < minf(0.45,float(_skill_rank("SP03")+_skill_rank("AP15"))*0.03)
    return [base * (float(profile.get("critical_multiplier", 1.75)) if critical else 1.0), critical]

func _apply_basic_damage(enemy: DungeonEnemy, profile: Dictionary) -> void:
    if not is_instance_valid(enemy) or enemy.dead: return
    if not TARGET_SELECTOR.can_attack(player.global_position, enemy, profile, dungeon):
        if bool(get_tree().root.get_meta("stage_46_qa", false)):
            print("QA_DAMAGE_REJECT target=%s distance=%.2f range=%.2f los=%s" % [str(enemy.record.get("enemy_id", "")), player.global_position.distance_to(enemy.global_position), float(profile.get("range", 0.0)) + enemy.target_radius, str(dungeon.has_line_of_sight(dungeon.to_local(player.global_position), dungeon.to_local(enemy.global_position)))])
        return
    var rolled := _roll_basic_damage(profile,enemy)
    var amount := maxf(1.0, float(rolled[0]) - float(enemy.defense))
    var knockback := player.global_position.direction_to(enemy.global_position) * (9.0 if not bool(rolled[1]) else 15.0)
    enemy.take_damage(amount, knockback)
    var leech := _equipped_trait_power(3)*0.3
    if leech > 0.0: _on_health_changed(minf(_player_max_health(),hp+leech))
    if bool(get_tree().root.get_meta("stage_46_qa", false)):
        print("QA_DAMAGE enemy=%s amount=%.2f health=%.2f" % [str(enemy.record.get("enemy_id", "")), amount, enemy.health])
    _impact(enemy.global_position, str(profile.get("kind", "unarmed")) == "great_sword", bool(rolled[1]))
    _show_damage_number(enemy.global_position, amount, bool(rolled[1]))
    _emit_combat_hit_events(profile)

func _spawn_combat_projectile(enemy: DungeonEnemy, profile: Dictionary) -> bool:
    if not is_instance_valid(enemy) or enemy.dead: return false
    if not dungeon.has_line_of_sight(dungeon.to_local(player.global_position), dungeon.to_local(enemy.global_position)):
        _impact((player.global_position + enemy.global_position) * 0.5, false)
        return false
    var rolled := _roll_basic_damage(profile,enemy)
    var projectile := PROJECTILE_SCRIPT.new() as LAGCombatProjectile
    var anchors := HERO_VISUAL_PROFILE.attachments_for(hero_animation_controller.active_direction)
    var hand_name := "LeftHand" if facing.x < 0.0 else "RightHand"
    projectile.position = player.global_position + (HERO_VISUAL_PROFILE.ROOT_OFFSET + Vector2(anchors.get(hand_name, HERO_VISUAL_PROFILE.RIGHT_HAND_ANCHOR))) * hero_sprite.scale
    projectile.setup(self, enemy, profile, maxf(1.0,float(rolled[0])-float(enemy.defense)), bool(rolled[1]))
    projectile.finished.connect(_on_combat_projectile_finished)
    add_child(projectile)
    projectile_nodes.append(projectile)
    _play_combat_sfx("arrow_release" if str(profile.get("projectile", "")) == "arrow" else "arcane_release")
    return true

func _apply_projectile_damage(enemy: DungeonEnemy, damage: float, critical: bool, projectile_type: String) -> void:
    if not is_instance_valid(enemy) or enemy.dead: return
    enemy.take_damage(damage, player.global_position.direction_to(enemy.global_position) * 5.0)
    if bool(get_tree().root.get_meta("stage_46_qa", false)):
        print("QA_DAMAGE enemy=%s amount=%.2f health=%.2f projectile=%s" % [str(enemy.record.get("enemy_id", "")), damage, enemy.health, projectile_type])
    _impact(enemy.global_position, false, critical)
    _show_damage_number(enemy.global_position, damage, critical)
    var profile := _equipped_weapon_definition()
    _emit_combat_hit_events(WEAPON_PROFILE.from_equipment(profile, GameState.stat_totals()))

func _play_combat_sfx(cue: String) -> void:
    var path := "res://assets/audio/combat/%s.wav" % cue
    if not ResourceLoader.exists(path): return
    combat_sfx_player.stream = load(path) as AudioStream
    combat_sfx_player.play()

func _projectile_contact(enemy: DungeonEnemy, _point: Vector2, _type: String) -> void:
    if is_instance_valid(enemy): _impact(enemy.global_position, false)

func _on_combat_projectile_finished(projectile: LAGCombatProjectile) -> void:
    projectile_nodes.erase(projectile)
    if attack_waiting_projectile and projectile_nodes.is_empty():
        attack_waiting_projectile = false
        if attack_animation_time <= 0.0: _complete_basic_attack_action()

func _emit_combat_hit_events(_profile: Dictionary) -> void:
    _emit_passive_event("combat_bonus")
    if float(GameState.stat_totals().get("attack", 0.0)) > 0.0: _emit_passive_event("physical_bonus")
    if combo_stage >= 2: _emit_passive_event("second_hit")
    if combo_stage >= 3: _emit_passive_event("combo_threshold")
    _emit_passive_event("combo_hit")

func _show_damage_number(world_position: Vector2, amount: float, critical: bool) -> void:
    damage_number_counter += 1
    var label := Label.new()
    label.text = ("✦ " if critical else "") + str(roundi(amount))
    label.add_theme_font_size_override("font_size", 17 if critical else 13)
    label.add_theme_color_override("font_color", Color(1.0,0.76,0.36) if critical else Color(0.91,0.91,0.83))
    label.add_theme_color_override("font_shadow_color", Color(0.02,0.02,0.03,1))
    label.add_theme_constant_override("shadow_offset_x", 1)
    label.add_theme_constant_override("shadow_offset_y", 2)
    label.position = world_position + Vector2(-15 + float((damage_number_counter % 3) - 1) * 18.0,-56 - float(damage_number_counter % 2) * 7.0)
    label.z_index = 20
    add_child(label)
    _play_combat_sfx("impact_critical" if critical else "impact_soft")
    var tween := create_tween()
    tween.tween_property(label,"position:y",label.position.y-25.0,0.34)
    tween.parallel().tween_property(label,"modulate:a",0.0,0.34)
    tween.tween_callback(label.queue_free)

func _dash() -> void:
    if dash_cooldown > 0.0 or not running or paused: return
    turn_manager.submit("dash", Callable(self, "_perform_dash"))

func _perform_dash() -> Variant:
    var direction := facing.normalized()
    if direction == Vector2.ZERO: direction = Vector2.UP
    var current := player.global_position
    var destination := current
    var current_cell := dungeon.world_to_cell(dungeon.to_local(current))
    var step_cell := Vector2i(roundi(direction.x), roundi(direction.y))
    for step in range(2):
        var candidate_cell := current_cell + step_cell * (step + 1)
        var candidate := dungeon.to_global(dungeon.cell_to_world_center(candidate_cell))
        var previous_cell := current_cell + step_cell * step
        if not dungeon.can_step_between_cells(previous_cell, candidate_cell) or _enemy_occupies_position(candidate): break
        destination = candidate
    if destination == current: return false
    dash_cooldown = 2.0
    dash_used_this_action = true
    dash_time = 0.16
    invulnerable = 1.0
    _emit_passive_event("protection_started")
    _emit_passive_event("invulnerability_started")
    var tween := player.create_tween()
    tween.tween_property(player, "global_position", destination, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.finished.connect(func(): _spawn_afterimage())
    return tween.finished

func _open_inventory() -> void:
    if not running or paused or not turn_manager.is_waiting(): return
    var screen := Control.new()
    screen.set_script(preload("res://scripts/core/inventory_screen.gd"))
    screen.closed.connect(func(): screen.queue_free(); _refresh_ability_buttons())
    screen.equipment_action_requested.connect(func(action: String, value: String):
        if not turn_manager.is_waiting(): return
        var ok := turn_manager.submit("equipment", func():
            var success: bool = GameState.equip_item(value) if action == "equip" else GameState.unequip_slot(value)
            if not success: return false
            _emit_passive_event("equipment_changed")
            var totals: Dictionary = GameState.stat_totals()
            if float(totals.get("defense", 0.0)) > 0.0: _emit_passive_event("armor_bonus")
            if float(totals.get("max_health", 100.0)) > 100.0: _emit_passive_event("max_health_changed")
            _sync_action_speed()
            _refresh_ability_buttons()
            return true
        )
        if ok: screen.call_deferred("_refresh_grid")
    )
    screen.equipment_changed.connect(func():
        _emit_passive_event("equipment_changed")
        var totals: Dictionary = GameState.stat_totals()
        if float(totals.get("defense", 0.0)) > 0.0: _emit_passive_event("armor_bonus")
        if float(totals.get("max_health", 100.0)) > 100.0: _emit_passive_event("max_health_changed")
    )
    hud.add_child(screen)

func _refresh_ability_buttons() -> void:
    if not GameState.has_active_run(): return
    var slots: Array = GameState.run_data.get("active_slots", [])
    for i in range(ability_buttons.size()):
        var id := str(slots[i]) if i < slots.size() else ""
        var key := "ability_%d" % i
        if id.is_empty():
            _set_action_icon(key, "")
            action_label_nodes[key].text = ""
            ability_buttons[i].tooltip_text = "Bu kayıt için atanmış bir yetenek yok."
            ability_buttons[i].modulate = Color(0.58,0.58,0.58,0.86)
            continue
        var ability := EquipmentRules.get_ability(id)
        var name: String = ability.get("name", {}).get("tr", id)
        var locked := not EquipmentRules.requirement_met(ability, GameState._equipment_catalog, GameState.equipped_definition_ids())
        var remaining := int(ability_cooldowns.get(id, 0))
        var cost := _ability_resource_cost(ability)
        var insufficient := mana < cost
        _set_action_icon(key, str(ability.get("icon_path", "")))
        action_label_nodes[key].text = str(remaining) if remaining > 0 else ("!" if locked or insufficient else "")
        ability_buttons[i].modulate = Color(0.56,0.57,0.60,0.88) if locked or remaining > 0 or insufficient else Color.WHITE
        var requirements: Array = ability.get("required_equipment_tags", [])
        ability_buttons[i].tooltip_text = "%s\nMana: %.0f  ·  Bekleme: %.0f tur%s\n%s" % [name,cost,float(ability.get("cooldown",4.0)),("\nGerekli: " + ", ".join(PackedStringArray(requirements))) if not requirements.is_empty() else "",str(ability.get("description",{}).get("tr",""))]
    _refresh_quick_potion_button()

func _set_action_icon(key: String, resource_path: String) -> void:
    var icon := action_icon_nodes.get(key) as TextureRect
    if not is_instance_valid(icon): return
    icon.texture = load(resource_path) as Texture2D if not resource_path.is_empty() and ResourceLoader.exists(resource_path) else null

func _refresh_quick_potion_button() -> void:
    if not is_instance_valid(quick_potion_button): return
    var count := GameState.consumable_count("healing_potion") if GameState.has_active_run() else 0
    var definition := GameState.consumable_definition("healing_potion")
    _set_action_icon("quick_potion", "res://assets/ui/icons/stage05/ui_potion.png")
    action_label_nodes["quick_potion"].text = "×%d" % count if count > 0 else ""
    quick_potion_button.modulate = Color.WHITE if count > 0 else Color(0.55,0.55,0.58,0.78)
    quick_potion_button.tooltip_text = "%s · %s" % [str(definition.get("name",{}).get("tr","Can İksiri")),str(definition.get("description",{}).get("tr","Can yeniler."))]

func _refresh_combat_controls() -> void:
    if not GameState.has_active_run(): return
    _refresh_ability_buttons()
    if is_instance_valid(attack_button):
        var weapon := _equipped_weapon_definition()
        var icon := str(weapon.get("icon_path", ""))
        _set_action_icon("weapon_attack", icon if not icon.is_empty() else "res://assets/ui/icons/stage05/ui_unarmed.png")
        var profile := WEAPON_PROFILE.from_equipment(weapon, GameState.stat_totals())
        var label := "SALDIRI" if weapon.is_empty() else str(weapon.get("name",{}).get("tr","SİLAH")).to_upper().substr(0,8)
        action_label_nodes["weapon_attack"].text = ""
        attack_button.tooltip_text = "%s · Menzil %.0f karo" % [label,float(profile.get("range",32.0))/32.0]
    if is_instance_valid(inventory_button):
        _set_action_icon("inventory", "res://assets/ui/icons/stage05/ui_inventory.png")
        inventory_button.tooltip_text = "Envanteri aç · Zaman tüketmez"

func _use_quick_potion() -> void:
    if not running or paused or game_over or not turn_manager.is_waiting(): return
    var definition := GameState.consumable_definition("healing_potion")
    var count := GameState.consumable_count("healing_potion")
    if count <= 0:
        _show_status("İKSİR YOK", Color(0.7,0.72,0.72)); return
    var healing := float(definition.get("magnitude",definition.get("heal",45.0)))
    var maximum := _player_max_health()
    if hp >= maximum:
        _show_status("CAN ZATEN DOLU", Color(0.7,0.72,0.72)); return
    turn_manager.submit("consumable", func():
        if not GameState.consume_consumable("healing_potion"): return false
        hp = minf(maximum,hp+healing)
        GameState.run_data["player"]["health"] = hp
        _show_status("CAN İKSİRİ  ·  +%d" % roundi(healing), Color(0.62,0.91,0.72))
        _refresh_combat_controls()
        return true
    )

func _activate_assigned_slot(slot_index: int) -> void:
    if not running or paused or not GameState.has_active_run(): return
    var slots: Array = GameState.run_data.get("active_slots", [])
    if slot_index >= slots.size() or str(slots[slot_index]).is_empty():
        _show_status("BECERİ YUVASI BOŞ", Color(0.75,0.78,0.72)); return
    var ability_id := str(slots[slot_index])
    var check := EquipmentRules.can_activate(ability_id, GameState._equipment_catalog, GameState.equipped_definition_ids())
    if not check.get("ok", false):
        var req: Array = check.get("required", [])
        var reason := "Bu yeteneği kullanmak için bir yay kuşanmalısın." if req.has("bow") else "Bu yeteneği kullanmak için uygun ekipman kuşanmalısın."
        _show_status(reason, Color(0.94,0.66,0.42)); return
    var ability: Dictionary = check.get("ability", {})
    var cost := _ability_resource_cost(ability)
    if int(ability_cooldowns.get(ability_id, 0)) > 0 or mana < cost: return
    turn_manager.submit("ability", Callable(self, "_perform_ability").bind(ability_id, cost))

func _perform_ability(ability_id: String, cost: float) -> Variant:
    if not running or paused or game_over or mana < cost or int(ability_cooldowns.get(ability_id, 0)) > 0: return false
    var check := EquipmentRules.can_activate(ability_id, GameState._equipment_catalog, GameState.equipped_definition_ids())
    if not SUPPORT_ABILITY_EFFECTS.has(ability_id) and not _has_visible_ability_target(ability_id):
        _show_status("GÖRÜNÜR HEDEF YOK",Color(0.75,0.78,0.72))
        return false
    if not check.get("ok", false) or not _start_active_ability_animation(ability_id): return false
    mana -= cost
    var ability: Dictionary = check.get("ability", {})
    ability_cooldowns[ability_id] = int(ability.get("cooldown_turns", ceili(float(ability.get("cooldown", 4.0)))))
    ability_cooldown_started_id = ability_id
    var display_name: String = ability.get("name", {}).get("tr", ability_id)
    _show_status("%s  ·  %d TUR" % [display_name, int(ability_cooldowns[ability_id])], Color(0.56,0.85,0.88))
    return player_action_animation_finished

func _has_visible_ability_target(ability_id: String) -> bool:
    var weapon_profile: Dictionary = WEAPON_PROFILE.from_equipment(_equipped_weapon_definition(),GameState.stat_totals())
    var range_tiles := maxf(1.0,float(weapon_profile.get("range",32.0))/32.0)
    if ability_id in ["S01","W04","S08"]: range_tiles=maxf(range_tiles,5.0)
    elif ability_id in ["W01","W02","W08","S06"]: range_tiles=maxf(range_tiles,2.0)
    for enemy in enemy_nodes:
        if not is_instance_valid(enemy) or enemy.dead or not enemy.visible: continue
        if player.global_position.distance_to(enemy.global_position)<=range_tiles*float(dungeon.TILE) and dungeon.has_line_of_sight(dungeon.to_local(player.global_position),dungeon.to_local(enemy.global_position)): return true
    return false

func _start_active_ability_animation(ability_id: String) -> bool:
    var profile := _profile_for_ability(ability_id)
    var timing: Dictionary = profile.get("timing", {})
    if profile.is_empty():
        push_warning("Ability animation profile/clip missing: " + ability_id)
        return false
    var levels: Dictionary = GameState.run_data.get("ability_levels", {})
    ability_animation_level = clampi(int(levels.get(ability_id, 1)), 1, 5)
    var weapon_profile: Dictionary = WEAPON_PROFILE.from_equipment(_equipped_weapon_definition(), GameState.stat_totals())
    var hero_timing: Dictionary = hero_animation_controller.begin_ability(ability_id, _hero_direction(), str(weapon_profile.get("animation", "unarmed")))
    if hero_timing.is_empty(): return false
    ability_animation_id = ability_id
    hero_visual_state = HeroVisualState.CASTING
    ability_animation_elapsed = 0.0
    ability_animation_event_time = float(timing.get("event_ms", 220)) / 1000.0
    ability_animation_end_time = float(hero_timing.get("duration", 0.8))
    ability_animation_event_frame = clampi(roundi(float(timing.get("event_ms", 220)) / maxf(1.0, float(timing.get("total_ms", 600))) * float(hero_timing.get("frame_count", 12))), 1, int(hero_timing.get("frame_count", 12)) - 2)
    ability_animation_event_fired = false
    return true

func _tick_active_ability_animation(delta: float) -> void:
    if ability_animation_id.is_empty(): return
    ability_animation_elapsed += delta
    if not ability_animation_event_fired and hero_sprite.frame >= ability_animation_event_frame:
        ability_animation_event_fired = true
        _resolve_active_ability(ability_animation_id)
    if ability_animation_elapsed >= ability_animation_end_time + 0.25 or (hero_sprite.animation == hero_animation_controller.active_clip and not hero_sprite.is_playing()):
        ability_animation_id = ""
        ability_animation_elapsed = 0.0
        hero_visual_state = HeroVisualState.IDLE
        hero_animation_controller.finish_action()
        _update_hero_animation()
        player_action_animation_finished.emit()

func _resolve_active_ability(ability_id: String) -> void:
    if not running or paused or game_over: return
    var check := EquipmentRules.can_activate(ability_id, GameState._equipment_catalog, GameState.equipped_definition_ids())
    if not check.get("ok", false):
        _refresh_ability_buttons()
        return
    var cue := load("res://assets/audio/abilities/%s.wav" % ability_id) as AudioStream
    if cue != null:
        ability_sfx_player.stop()
        ability_sfx_player.stream = null
        ability_sfx_player.stream = cue
        ability_sfx_player.play()
    var affected := 0
    var ability_level := clampi(int(GameState.run_data.get("ability_levels", {}).get(ability_id, 1)),1,5)
    if SUPPORT_ABILITY_EFFECTS.has(ability_id):
        var effect_id: String = SUPPORT_ABILITY_EFFECTS[ability_id]
        apply_turn_effect("player",effect_id,2+ability_level,1.0,"turn")
        if ability_id in ["A08","A10","M10"]: apply_turn_effect("player","mana_regen",2+ability_level,2.0,"turn")
        if ability_id in ["S05","W07"]: apply_turn_effect("player","health_regen",2+ability_level,2.0,"turn")
        affected = 1
    else:
        var weapon_profile: Dictionary = WEAPON_PROFILE.from_equipment(_equipped_weapon_definition(),GameState.stat_totals())
        var range_tiles := maxf(1.0,float(weapon_profile.get("range",32.0))/32.0)
        if ability_id in ["S01","W04","S08"]: range_tiles = maxf(range_tiles,5.0)
        elif ability_id in ["W01","W02","W08","S06"]: range_tiles = maxf(range_tiles,2.0)
        var targets: Array[DungeonEnemy] = []
        for enemy in enemy_nodes:
            if not is_instance_valid(enemy) or enemy.dead or not enemy.visible: continue
            var distance_tiles := player.global_position.distance_to(enemy.global_position)/float(dungeon.TILE)
            if distance_tiles <= range_tiles and dungeon.has_line_of_sight(dungeon.to_local(player.global_position),dungeon.to_local(enemy.global_position)):
                targets.append(enemy)
        targets.sort_custom(func(a: DungeonEnemy,b: DungeonEnemy): return player.global_position.distance_squared_to(a.global_position)<player.global_position.distance_squared_to(b.global_position))
        if not targets.is_empty():
            var target: DungeonEnemy = targets[0]
            var area_ids := ["A01","A07","M04"]
            var close_sweep_ids := ["W01","W02","W06","W08","M02","M05","S02","S08"]
            var impact_ids := ["A02","A05","M01","M07","M08","M09","W04"]
            var selected: Array[DungeonEnemy] = [target]
            for enemy in targets:
                if enemy == target: continue
                var close_to_target := enemy.global_position.distance_to(target.global_position)/float(dungeon.TILE)
                var close_to_player := enemy.global_position.distance_to(player.global_position)/float(dungeon.TILE)
                var same_ray := absf(player.global_position.direction_to(target.global_position).cross(player.global_position.direction_to(enemy.global_position))) < 0.18
                var include := ability_id in area_ids and close_to_target <= 4.0 and selected.size()<4
                include = include or (ability_id in close_sweep_ids and close_to_player <= 2.0)
                include = include or (ability_id in impact_ids and close_to_target <= 2.0)
                include = include or (ability_id == "A03" and same_ray and close_to_player <= range_tiles)
                if include: selected.append(enemy)
            var damage_scale := 1.1 + float(ability_level)*0.28 + float(int(ability_id.right(2)))*0.04
            if ability_id in ["A09","S09","W08"]: damage_scale *= 1.45
            var base_damage := float(weapon_profile.get("base_damage",8.0))*damage_scale+_weapon_skill_bonus(weapon_profile,target)
            var active_buffs: Dictionary = turn_effects.effects.get("player",{})
            if active_buffs.has("rage") or active_buffs.has("roar") or active_buffs.has("clone") or active_buffs.has("storm"): base_damage *= 1.6
            if active_buffs.has("focus") or active_buffs.has("veil"): base_damage *= 1.75
            for enemy in selected:
                if not is_instance_valid(enemy) or enemy.dead: continue
                var damage := base_damage if enemy == target else base_damage*0.68
                if not turn_effects.get_effect(str(enemy.record.get("enemy_id","")),"mark").is_empty(): damage *= 1.5
                if ability_id in ["W10","S10"] and enemy.health/ maxf(1.0,float(enemy.record.get("maximum_health",1.0))) <= 0.45: damage *= 2.5
                enemy.take_damage(damage,(enemy.global_position-player.global_position).normalized()*22.0)
                if ability_id in ["A04","S04"]: apply_turn_effect(str(enemy.record.get("enemy_id","")),"mark",5,1.0,"turn")
                if ability_id in ["S07","M07","M01","M02","M08","A05"]: apply_turn_effect(str(enemy.record.get("enemy_id","")),"poison",4+ability_level,2.0+float(ability_level),"turn")
                if ability_id in ["M03","M09","W01","W04","A03"]: apply_turn_effect(str(enemy.record.get("enemy_id","")),"stun",2+ability_level,1.0,"turn")
                _impact_ability(enemy.global_position,ability_id)
                affected += 1
            if ability_id in ["W04","S01","S08"] and is_instance_valid(target):
                var approach := player.global_position.direction_to(target.global_position)*float(dungeon.TILE)
                var step := player.global_position+approach
                if dungeon.is_world_position_walkable(step) and not _enemy_occupies_position(step): player.global_position=step
            if ability_id in ["A09","S09"]: _on_health_changed(minf(100.0,hp+float(ability_level*3)))
    var ability: Dictionary = check.get("ability", {})
    var display_name: String = ability.get("name", {}).get("tr", ability_id)
    _show_status("%s  ·  %s" % [display_name, "ETKİLENDİ: %d" % affected], Color(0.56,0.85,0.88))

func _create_or_load_floor(target_floor: int, restore_player_position: bool) -> void:
    floor_number = clampi(target_floor, 1, FLOOR_MANAGER.TOTAL_FLOORS)
    if is_instance_valid(fog_overlay): fog_overlay.visible = floor_number > 1
    if is_instance_valid(fog_overlay) and fog_overlay.material is ShaderMaterial:
        var biome_fog: Array[Color] = [Color("55595b"),Color("78866c"),Color("4c2934"),Color("71808a"),Color("68615b"),Color("45364f")]
        (fog_overlay.material as ShaderMaterial).set_shader_parameter("fog_tint",biome_fog[mini(5,floori((floor_number-1)/5.0))])
    if is_instance_valid(vault_key_indicator): vault_key_indicator.visible = floor_number > 1 and bool(GameState.run_data.get("floor_states",{}).get(str(floor_number),{}).get("vault_key_taken",false))
    _last_discovery_cell = Vector2i(-1, -1)
    _last_shadow_position = Vector2(INF, INF)
    var floor_seed := FLOOR_MANAGER.floor_seed_for_run(int(GameState.run_data.get("seed", 1)), floor_number)
    var states: Dictionary = GameState.run_data.get("floor_states", {})
    floor_state = states.get(str(floor_number), {})
    if not floor_state.is_empty(): floor_seed = int(floor_state.get("floor_seed", floor_seed))
    var legacy_room_layout := false
    if not floor_state.is_empty():
        for saved_room: Dictionary in floor_state.get("rooms", []):
            var bounds: Array = saved_room.get("bounds", [])
            if bounds.size() >= 4 and (int(bounds[2]) > 16 or int(bounds[3]) > 16):
                legacy_room_layout = true
                break
    var use_vault := int(GameState.run_data.get("vault_version", 0)) == Plan.VERSION
    if is_instance_valid(fog_overlay): fog_overlay.visible = use_vault
    if use_vault:
        var plan = Plan.new().build(floor_seed, floor_number)
        var saved_vault: Dictionary = floor_state.get("vault", {})
        if not saved_vault.is_empty():
            if not plan.restore(saved_vault):
                # Keep unknown-version save data intact; never rewrite it with a newer layout.
                use_vault = false
        if use_vault:
            dungeon.vault_plan = plan
            Bridge.apply(dungeon, plan)
            dungeon.set_meta("vault_key_taken", bool(floor_state.get("vault_key_taken", false)))
            dungeon._build_floor_tile_layer()
            dungeon.queue_redraw()
        else:
            dungeon.generate(floor_seed, true, true, floor_number)
    else:
        dungeon.generate(floor_seed, true, legacy_room_layout, floor_number)
    _build_dungeon_lights()
    if floor_state.is_empty():
        floor_state = FLOOR_MANAGER.create_floor_state(floor_number, floor_seed, dungeon)
        if use_vault: floor_state["vault"] = dungeon.vault_plan.save_state()
        GameState.store_floor_state(floor_state)
    else:
        var saved_stairs: Array = floor_state.get("stairs_position", [dungeon.stairs_position.x,dungeon.stairs_position.y])
        dungeon.stairs_position = dungeon.world_to_cell_center(Vector2(float(saved_stairs[0]), float(saved_stairs[1])))
        floor_state["stairs_position"] = [dungeon.stairs_position.x, dungeon.stairs_position.y]
    GameState.run_data["floor"] = floor_number
    GameState.run_data["floor_seed"] = floor_seed
    _record_floor_story(floor_number)
    var player_data: Dictionary = GameState.run_data.get("player", {})
    var saved_position: Variant = player_data.get("position", null)
    var spawn_local := Vector2(float(floor_state.start_position[0]), float(floor_state.start_position[1]))
    if floor_number == 1 and not restore_player_position and not dungeon.rooms.is_empty():
        var start_room: Rect2i = dungeon.rooms[0]
        var room_start: Vector2i = start_room.position + Vector2i(start_room.size.x / 2,start_room.size.y - 3)
        spawn_local = dungeon.cell_to_world_center(room_start)
        floor_state["start_position"] = [spawn_local.x,spawn_local.y]
    if restore_player_position and saved_position is Array and saved_position.size() >= 2:
        var saved_local := dungeon.to_local(Vector2(float(saved_position[0]), float(saved_position[1])))
        var saved_center := dungeon.cell_to_world_center(dungeon.world_to_cell(saved_local))
        if dungeon.is_world_position_walkable(saved_center): spawn_local = saved_center
    var spawn_cell := dungeon.world_to_cell(spawn_local)
    var spawn_center := dungeon.cell_to_world_center(spawn_cell)
    if dungeon.is_world_position_walkable(spawn_center):
        player.global_position = dungeon.to_global(spawn_center)
    else:
        var start_local := Vector2(float(floor_state.start_position[0]), float(floor_state.start_position[1]))
        player.global_position = dungeon.to_global(dungeon.cell_to_world_center(dungeon.world_to_cell(start_local)))
    player_data["position"] = [player.global_position.x, player.global_position.y]
    GameState.run_data["player"] = player_data
    navigation.configure(player, dungeon)
    _clear_floor_runtime()
    _spawn_floor_population()
    _spawn_floor_loot()
    if use_vault: _record_discovered_area()
    if use_vault and floor_state.get("vault", {}).is_empty(): floor_state["vault"] = dungeon.vault_plan.save_state()
    stairs_requested = false
    stairs_prompt_open = false
    floor_label.text = "KAT %02d" % floor_number
    if is_instance_valid(vault_key_indicator): vault_key_indicator.visible = use_vault and bool(floor_state.get("vault_key_taken",false))
    GameState.store_floor_state(floor_state)
    GameState.save_run()

func _clear_floor_runtime() -> void:
    if is_instance_valid(combat_controller): combat_controller.clear_target()
    for enemy in enemy_nodes:
        if is_instance_valid(enemy): enemy.queue_free()
    enemy_nodes.clear()
    for projectile in projectile_nodes:
        if is_instance_valid(projectile): projectile.queue_free()
    projectile_nodes.clear()
    for pickup in loot_nodes:
        if is_instance_valid(pickup): pickup.queue_free()
    loot_nodes.clear()
    enemy_spatial_buckets.clear()

func _spawn_floor_population() -> void:
    var records: Array = floor_state.get("enemies", [])
    var boss_record: Dictionary = floor_state.get("boss", {})
    if FLOOR_MANAGER.is_boss_floor(floor_number) and bool(boss_record.get("is_alive", false)):
        records = records.duplicate()
        records.append(boss_record)
    for record: Dictionary in records:
        if not bool(record.get("is_alive", false)): continue
        var enemy := ENEMY_SCRIPT.new() as DungeonEnemy
        enemy.configure(record, dungeon, player, Callable(self, "_nearby_enemies"))
        enemy.defeated.connect(_on_enemy_defeated)
        add_child(enemy)
        enemy_nodes.append(enemy)
    _rebuild_enemy_spatial_index()
    turn_manager.register_enemies(enemy_nodes)

func _spawn_floor_loot() -> void:
    for loot_record: Dictionary in floor_state.get("uncollected_loot", []):
        if bool(loot_record.get("collected", false)): continue
        _spawn_pickup(loot_record)

func _spawn_pickup(loot_record: Dictionary) -> void:
    var definition := _item_definition(str(loot_record.get("definition_id", "")))
    if definition.is_empty(): return
    var pickup := Node2D.new()
    pickup.set_script(preload("res://scripts/core/loot_pickup.gd"))
    pickup.definition = definition
    pickup.loot_id = str(loot_record.get("loot_id", ""))
    pickup.player = player
    var position_data: Array = loot_record.get("position", [0.0,0.0])
    var saved_pickup_position := Vector2(float(position_data[0]), float(position_data[1]))
    pickup.position = dungeon.world_to_cell_center(saved_pickup_position)
    loot_record["position"] = [pickup.position.x, pickup.position.y]
    pickup.collected.connect(_on_loot_collected)
    add_child(pickup)
    loot_nodes.append(pickup)

func _on_enemy_defeated(enemy: DungeonEnemy) -> void:
    if not is_instance_valid(enemy): return
    turn_effects.remove_actor(str(enemy.record.get("enemy_id", "")))
    if combat_controller.target == enemy: combat_controller.clear_target()
    kills += 1
    _emit_passive_event("enemy_killed")
    GameState.run_data["kills"] = kills
    _gain_experience(28 if bool(enemy.record.get("is_boss",false)) else 6+int(floor_number/3))
    var kill_heal := float(_skill_rank("WP13")+_skill_rank("SP06"))
    if kill_heal>0.0: _on_health_changed(minf(_player_max_health(),hp+kill_heal))
    var kill_mana := float((_skill_rank("MP06")+_skill_rank("SP12"))*3)
    if kill_mana>0.0: mana=minf(100.0,mana+kill_mana)
    mana = minf(100.0, mana + 6.0)
    _emit_passive_event("resource_gained")
    _emit_passive_event("mana_restored")
    var soul_bonus := floori(_equipped_trait_power(5))
    if soul_bonus > 0: GameState.run_data["souls"] = int(GameState.run_data.get("souls",0))+soul_bonus
    enemy.record["is_alive"] = false
    enemy.record["current_health"] = 0.0
    enemy.record["current_position"] = [enemy.global_position.x,enemy.global_position.y]
    enemy.record["current_state"] = "DEAD"
    if bool(enemy.record.get("is_boss", false)):
        floor_state["boss_defeated"] = true
        floor_state["stairs_unlocked"] = true
        var boss_record: Dictionary = floor_state.get("boss", {})
        boss_record["is_alive"] = false
        boss_record["current_health"] = 0.0
        boss_record["current_state"] = "DEAD"
        boss_record["current_position"] = [enemy.global_position.x,enemy.global_position.y]
        floor_state["boss"] = boss_record
        _show_status("%s DÜŞTÜ  ·  ÇIKIŞ AÇILDI" % enemy.boss_name().to_upper(), Color(0.95,0.74,0.42))
    if not bool(enemy.record.get("loot_generated", false)):
        enemy.record["loot_generated"] = true
        var loot_seed := hash("%d:%s:loot" % [int(GameState.run_data.get("seed",1)),str(enemy.record.get("enemy_id", ""))])
        var rng := RandomNumberGenerator.new(); rng.seed = loot_seed
        var loot_source := "major_boss" if bool(enemy.record.get("is_boss", false)) else "normal"
        var loot_bonus := 0.015+0.012*float(_skill_rank("AP19")+_skill_rank("SP15"))
        var loot := LootService.roll_equipment(rng, loot_source, GameState._equipment_catalog,"dungeon",floor_number>30,loot_bonus)
        enemy.record["reward_claimed"] = not bool(loot.get("dropped", false))
        if bool(loot.get("dropped", false)):
            var definition: Dictionary = loot.definition
            var loot_id := str(enemy.record.get("enemy_id", "")) + "_L"
            var loot_record := {"loot_id":loot_id,"definition_id":str(definition.get("id", "")),"position":[enemy.global_position.x,enemy.global_position.y],"collected":false}
            var uncollected: Array = floor_state.get("uncollected_loot", [])
            uncollected.append(loot_record)
            floor_state["uncollected_loot"] = uncollected
            _spawn_pickup(loot_record)
    enemy_nodes.erase(enemy)
    GameState.store_floor_state(floor_state)
    GameState.save_run()

func _gain_experience(amount: int) -> void:
    if amount <= 0 or not GameState.has_active_run(): return
    var xp := int(GameState.run_data.get("experience",0))+amount
    var level := int(GameState.run_data.get("level",1))
    var points := int(GameState.run_data.get("skill_points",0))
    var learned: Dictionary = GameState.run_data.get("ability_levels",{})
    var level_ups := 0
    while xp >= 32+12*level:
        xp -= 32+12*level
        level += 1
        points += 1
        level_ups += 1
        hp = minf(_player_max_health(),hp+18.0)
        mana = minf(100.0,mana+8.0)
        if level % 2 != 0: continue
        var choices: Array[Dictionary] = []
        for candidate: Dictionary in GameState._passive_catalog:
            choices.append(candidate)
        if choices.is_empty(): continue
        var picker := RandomNumberGenerator.new()
        picker.seed = hash("LAG_LEVEL:%d:%d" % [int(GameState.run_data.get("seed",1)),level])
        var selected: Dictionary = choices[picker.randi_range(0,choices.size()-1)]
        var id := str(selected.get("id",""))
        if id.is_empty(): continue
        learned[id] = mini(10 if floor_number > 30 else 5,int(learned.get(id,0))+1)
        var passive_ids: Array = GameState.run_data.get("passive_abilities",[])
        if not passive_ids.has(id): passive_ids.append(id)
        GameState.run_data["passive_abilities"] = passive_ids
        var slots: Array = GameState.run_data.get("passive_slots",["","","","",""])
        if slots.has(""):
            var empty_index := slots.find("")
            slots[empty_index] = id
        GameState.run_data["passive_slots"] = slots
    GameState.run_data["experience"] = xp
    GameState.run_data["level"] = level
    GameState.run_data["skill_points"] = points
    GameState.run_data["ability_levels"] = learned
    if is_instance_valid(hero_name_label): _refresh_level_label()
    if level_ups > 0:
        _show_status("SEVİYE %d  ·  YETENEK PUANI +%d" % [level,level_ups],Color(0.9,0.78,0.48))

func _refresh_level_label() -> void:
    if not is_instance_valid(hero_name_label): return
    var character_name := str(GameState.run_data.get("character_name","YOLCU")).to_upper()
    hero_name_label.text = "%s  ·  SEV. %d" % [character_name,int(GameState.run_data.get("level",1))]
    hero_name_label.tooltip_text = "Tecrübe %d / %d  ·  Yetenek puanı %d" % [int(GameState.run_data.get("experience",0)),32+12*int(GameState.run_data.get("level",1)),int(GameState.run_data.get("skill_points",0))]
    if is_instance_valid(experience_bar):
        experience_bar.max_value = 32+12*int(GameState.run_data.get("level",1))
        experience_bar.value = int(GameState.run_data.get("experience",0))

func _on_loot_collected(definition: Dictionary, loot_id: String) -> void:
    for pickup: Node2D in loot_nodes.duplicate():
        if not is_instance_valid(pickup):
            loot_nodes.erase(pickup)
        elif str(pickup.get("loot_id")) == loot_id:
            loot_nodes.erase(pickup)
            break
    var uncollected: Array = floor_state.get("uncollected_loot", [])
    for loot_record: Dictionary in uncollected:
        if str(loot_record.get("loot_id", "")) == loot_id:
            loot_record["collected"] = true
            var records: Array = floor_state.get("enemies", [])
            for record: Dictionary in records:
                if str(record.get("enemy_id", "")) == loot_id.trim_suffix("_L"): record["reward_claimed"] = true
            break
    floor_state["uncollected_loot"] = uncollected
    GameState.store_floor_state(floor_state)
    GameState.save_run()
    _emit_passive_event("loot_found")
    _show_status("EŞYA BULUNDU  ·  %s" % str(definition.get("name", {}).get("tr", "Eşya")), Color(0.92,0.77,0.43))

func _item_definition(definition_id: String) -> Dictionary:
    for definition: Variant in GameState._equipment_catalog:
        if str(definition.get("id", "")) == definition_id: return definition
    for definition: Variant in GameState._consumable_catalog:
        if str(definition.get("id", "")) == definition_id: return definition
    return {}

func _rebuild_enemy_spatial_index() -> void:
    enemy_spatial_buckets.clear()
    for enemy in enemy_nodes:
        if not is_instance_valid(enemy) or enemy.dead: continue
        var cell := Vector2i(floori(enemy.global_position.x / 128.0),floori(enemy.global_position.y / 128.0))
        if not enemy_spatial_buckets.has(cell): enemy_spatial_buckets[cell] = []
        enemy_spatial_buckets[cell].append(enemy)

func _record_discovered_area() -> void:
    if floor_state.is_empty() or not is_instance_valid(player): return
    var center := Vector2i(floori(player.global_position.x / 32.0),floori(player.global_position.y / 32.0))
    if center == _last_discovery_cell: return
    _last_discovery_cell = center
    if dungeon.vault_plan != null:
        dungeon.vault_plan.observe(center)
        _refresh_vault_enemy_visibility()
        dungeon.update_vault_view(center,bool(floor_state.get("vault_key_taken",false)))
        dungeon.queue_redraw()
        floor_state["vault"] = dungeon.vault_plan.save_state()
        GameState.store_floor_state(floor_state)
        return
    var discovered: Array = floor_state.get("discovered_cells", [])
    var known := {}
    for cell: Variant in discovered: known[str(cell)] = true
    for y in range(-3,4):
        for x in range(-3,4):
            if Vector2(x,y).length() > 3.5: continue
            var cell := center + Vector2i(x,y)
            if dungeon.is_world_walkable(Vector2(cell * 32) + Vector2(16,16)):
                var key := "%d,%d" % [cell.x,cell.y]
                if not known.has(key): discovered.append(key); known[key] = true
    floor_state["discovered_cells"] = discovered

func _refresh_vault_enemy_visibility() -> void:
    if dungeon.vault_plan == null: return
    for enemy in enemy_nodes:
        if not is_instance_valid(enemy): continue
        var enemy_cell := dungeon.world_to_cell(dungeon.to_local(enemy.global_position))
        enemy.visible = bool(dungeon.vault_plan.visible.get(enemy_cell, false))

func _nearby_enemies(position: Vector2, radius: float) -> Array:
    var result: Array = []
    var center := Vector2i(floori(position.x / 128.0),floori(position.y / 128.0))
    var cells := ceili(radius / 128.0)
    for y in range(-cells,cells+1):
        for x in range(-cells,cells+1):
            for enemy in enemy_spatial_buckets.get(center + Vector2i(x,y), []):
                if enemy.visible: result.append(enemy)
    return result

func _check_vault_key() -> void:
    if dungeon.vault_plan == null or bool(floor_state.get("vault_key_taken", false)): return
    var cell := dungeon.world_to_cell(dungeon.to_local(player.global_position))
    if cell != dungeon.vault_plan.key: return
    floor_state["vault_key_taken"] = true
    if is_instance_valid(vault_key_indicator): vault_key_indicator.visible = true
    dungeon.set_meta("vault_key_taken", true)
    floor_state["vault"] = dungeon.vault_plan.save_state()
    GameState.store_floor_state(floor_state)
    GameState.save_run()
    dungeon.queue_redraw()
    dungeon.update_vault_view(cell,true,true)
    _show_status("ANAHTAR ALINDI", Color(0.96,0.79,0.39))

func _check_stairs_arrival() -> void:
    if not stairs_requested or stairs_prompt_open or not running or paused: return
    if player.global_position.distance_to(dungeon.to_global(dungeon.stairs_position)) > 54.0: return
    stairs_requested = false
    if FLOOR_MANAGER.is_boss_floor(floor_number) and not bool(floor_state.get("boss_defeated", false)):
        _show_status("KAT MÜHRÜ KAPALI  ·  BU KATIN MUHAFIZI İÇERİKTE YOK", Color(0.9,0.57,0.4))
        return
    stairs_prompt_open = true
    paused = true
    var modal := _modal_base()
    var box := _modal_box(Vector2(350,250), Vector2((room_size.x-350)*0.5,(room_size.y-250)*0.5))
    modal.add_child(box)
    var col := VBoxContainer.new(); col.alignment = BoxContainer.ALIGNMENT_CENTER; col.add_theme_constant_override("separation",16); box.add_child(col)
    col.add_child(_small_label("Bir sonraki kata inmek istiyor musun?",18,Color(0.88,0.79,0.57)))
    col.add_child(_small_label("Bu kata tekrar dönemeyeceksin.",13,Color(0.7,0.75,0.77)))
    var next := _make_button("DEVAM ET",Vector2(260,48),15); next.pressed.connect(_advance_floor); col.add_child(next)
    var cancel := _make_button("VAZGEÇ",Vector2(260,44),13); cancel.pressed.connect(func(): _clear_modal(); paused=false; stairs_prompt_open=false); col.add_child(cancel)

func _advance_floor() -> void:
    _clear_modal(); paused=false; stairs_prompt_open=false
    if floor_number >= FLOOR_MANAGER.TOTAL_FLOORS:
        GameState.run_data["outcome"] = "Tamamlandı"
        completed_story_archive = (GameState.run_data.get("story_archive", []) as Array).duplicate(true)
        GameState.finish_run()
        game_over = true
        running = false
        hud.hide()
        _show_victory()
        return
    GameState.store_floor_state(floor_state)
    floor_number += 1
    GameState.run_data["floor"] = floor_number
    GameState.run_data["player"] = {"health":hp,"mana":mana,"position":[0.0,0.0]}
    turn_manager.reset_floor_queue()
    attack_after_approach = false
    auto_walk = false
    pending_player_command.clear()
    manual_escape_step = false
    move_dir = Vector2.ZERO
    hero_step_paused = false
    player_step_tween_active = false
    _create_or_load_floor(floor_number,false)
    navigation.cancel_movement()
    invulnerable = 1.0
    save_turn_state()

func _tick_passive_animation(delta: float) -> void:
    if passive_animation_id.is_empty(): return
    passive_animation_elapsed += delta
    var profile := _profile_for_ability(passive_animation_id)
    var level := clampi(int(GameState.run_data.get("ability_levels", {}).get(passive_animation_id, 1)), 1, 5)
    var progress := clampf(passive_animation_elapsed / maxf(0.001, passive_animation_duration), 0.0, 1.0)
    var motif_progress := clampf((progress - 0.2) / 0.35, 0.0, 0.999)
    var frame_level := mini(level, 1 + int(floor(motif_progress * level)))
    passive_fx.texture = load("res://assets/abilities/passive_motifs/%s_L%d.png" % [passive_animation_id, frame_level])
    var alpha := 1.0
    if progress < 0.2: alpha = progress / 0.2
    elif progress > 0.55: alpha = (1.0 - progress) / 0.45
    passive_fx.modulate.a = clampf(alpha, 0.0, 1.0)
    if progress >= 1.0:
        passive_fx.hide()
        passive_animation_id = ""
        passive_animation_elapsed = 0.0

func _start_passive_animation(ability_id: String) -> bool:
    var profile := _profile_for_ability(ability_id)
    if profile.is_empty() or profile.get("type", "") != "passive": return false
    if not GameState.run_data.get("passive_slots", []).has(ability_id): return false
    var catalog_entry := EquipmentRules.get_ability(ability_id, "passive")
    if not EquipmentRules.requirement_met(catalog_entry, GameState._equipment_catalog, GameState.equipped_definition_ids()): return false
    var timing: Dictionary = profile.get("timing", {})
    passive_animation_id = ability_id
    passive_animation_elapsed = 0.0
    passive_animation_duration = float(timing.get("appear_ms", 80) + timing.get("action_ms", 140) + timing.get("fade_ms", 160)) / 1000.0
    passive_fx.texture = load("res://assets/abilities/passive_motifs/%s_L1.png" % ability_id)
    var motion: String = str(profile.get("motion_description_tr", ""))
    passive_fx.position = Vector2(0, 30 if motion.contains("ayak") or motion.contains("zemin") or motion.contains("topuk") else -58)
    passive_fx.modulate.a = 0.0
    passive_fx.show()
    var cue := load("res://assets/audio/abilities/%s.wav" % ability_id) as AudioStream
    if cue != null:
        ability_sfx_player.stop()
        ability_sfx_player.stream = null
        ability_sfx_player.stream = cue
        ability_sfx_player.play()
    return true

func _emit_passive_event(event_id: String) -> void:
    if not GameState.has_active_run(): return
    var now := Time.get_ticks_msec()
    for ability_id: Variant in GameState.run_data.get("passive_slots", []):
        var id := str(ability_id)
        if id.is_empty() or str(_profile_for_ability(id).get("runtime_event", "")) != event_id: continue
        if now - int(passive_event_last_time.get(id, -10000)) < 350: continue
        if _start_passive_animation(id): passive_event_last_time[id] = now

func _start_run(seed_value: int = -1) -> void:
    if _menu_transition_locked: return
    if is_instance_valid(menu_layer) and not running:
        _begin_new_run_transition(seed_value)
        return
    _start_run_immediate(seed_value)

func _start_run_immediate(seed_value: int = -1, preserve_menu_ambience: bool = false) -> void:
    _initialize_gameplay()
    if is_instance_valid(menu_music_player): menu_music_player.stop()
    if is_instance_valid(menu_ambience_player): menu_ambience_player.stop()
    if not preserve_menu_ambience:
        for ambient_layer: AudioStreamPlayer in menu_ambience_layers: ambient_layer.stop()
    if is_instance_valid(ambient_player): ambient_player.play()
    _clear_modal()
    navigation.cancel_movement()
    pending_player_command.clear()
    manual_escape_step = false
    attack_after_approach = false
    auto_walk = false
    hero_step_paused = false
    player_step_tween_active = false
    hero_visual_state = HeroVisualState.IDLE
    hero_animation_controller.finish_action()
    GameState.begin_new_run(seed_value)
    GameState.run_data["character_name"] = new_character_name
    GameState.save_run()
    _refresh_level_label()
    turn_manager.configure(self)
    turn_effects.restore({})
    _sync_action_speed()
    running = true
    paused = false
    game_over = false
    hp = 100
    mana = 100
    invulnerable = 0.0
    kills = 0
    ability_cooldowns.clear()
    dash_cooldown = 0.0
    combo_stage = 0
    player.position = _hero_home()
    hud.show()
    _refresh_combat_controls()
    floor_number = 1
    _create_or_load_floor(floor_number, false)

func _continue_run() -> void:
    if _menu_transition_locked or not GameState.has_living_run(): return
    if is_instance_valid(menu_layer):
        _begin_continue_transition()
        return
    _initialize_gameplay()
    _continue_run_immediate()

func _continue_run_immediate() -> void:
    if not GameState.has_living_run(): return
    _initialize_gameplay()
    if is_instance_valid(menu_music_player): menu_music_player.stop()
    if is_instance_valid(menu_ambience_player): menu_ambience_player.stop()
    for ambient_layer: AudioStreamPlayer in menu_ambience_layers: ambient_layer.stop()
    if is_instance_valid(ambient_player): ambient_player.play()
    _clear_modal()
    pending_player_command.clear()
    manual_escape_step = false
    attack_after_approach = false
    auto_walk = false
    hero_step_paused = false
    player_step_tween_active = false
    hero_visual_state = HeroVisualState.IDLE
    hero_animation_controller.finish_action()
    move_dir = Vector2.ZERO
    turn_manager.configure(self, GameState.run_data.get("turn_state", {}))
    turn_manager.restore_action_number(int(GameState.run_data.get("turn_state", {}).get("action_number", 0)))
    turn_effects.restore(GameState.run_data.get("turn_effects", {}))
    _sync_action_speed()
    navigation.cancel_movement()
    running = true
    paused = false
    game_over = false
    hp = float(GameState.run_data.get("player", {}).get("health", 100.0))
    mana = float(GameState.run_data.get("player", {}).get("mana", 100.0))
    kills = int(GameState.run_data.get("kills", 0))
    _refresh_level_label()
    ability_cooldowns = GameState.run_data.get("ability_cooldowns_turns", {}).duplicate(true)
    dash_cooldown = float(GameState.run_data.get("dash_cooldown_turns", 0))
    floor_number = clampi(int(GameState.run_data.get("floor", 1)),1,FLOOR_MANAGER.TOTAL_FLOORS)
    hud.show()
    _refresh_combat_controls()
    _create_or_load_floor(floor_number, true)

func _make_transition_layer() -> Dictionary:
    var canvas := CanvasLayer.new()
    canvas.name = "CinematicTransitionLayer"
    canvas.layer = 20
    add_child(canvas)
    var root := Control.new()
    root.name = "CinematicTransitionInputLock"
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_STOP
    canvas.add_child(root)
    var underlay := ColorRect.new()
    underlay.name = "TransitionDimming"
    underlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    underlay.color = Color(0,0,0,0)
    underlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(underlay)
    var top_cover := ColorRect.new()
    top_cover.name = "TransitionBlackout"
    top_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    top_cover.color = Color(0,0,0,0)
    top_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(top_cover)
    return {"canvas":canvas,"root":root,"underlay":underlay,"top":top_cover}

func _fade_menu_nodes(tween: Tween, duration: float) -> void:
    if not is_instance_valid(menu_layer): return
    for child: Node in menu_layer.get_children():
        if child.name == "MenuBackground" or not child is CanvasItem: continue
        tween.parallel().tween_property(child,"modulate:a",0.0,duration).set_trans(Tween.TRANS_SINE)

func _begin_new_run_transition(seed_value: int) -> void:
    if _menu_transition_locked: return
    _menu_transition_locked = true
    var nodes := _make_transition_layer()
    _transition_canvas = nodes.canvas as CanvasLayer
    var underlay := nodes.underlay as ColorRect
    var top_cover := nodes.top as ColorRect
    var tween := create_tween()
    tween.tween_property(underlay,"color:a",0.94,0.85).set_trans(Tween.TRANS_SINE)
    _fade_menu_nodes(tween,0.78)
    if is_instance_valid(menu_music_player):
        tween.parallel().tween_property(menu_music_player,"volume_db",-42.0,0.78)
    tween.tween_interval(0.22)
    tween.tween_callback(_play_awakening_ambience.bind(_transition_canvas))
    tween.tween_property(top_cover,"color:a",1.0,0.35)
    tween.tween_callback(_commit_new_run_awakening.bind(seed_value,_transition_canvas,top_cover))

func _play_awakening_ambience(owner: Node) -> void:
    if not is_instance_valid(owner): return
    var breath := AudioStreamPlayer.new()
    breath.name = "AwakeningBreath"
    breath.bus = "Ambience"
    breath.stream = AWAKENING_BREATH
    breath.volume_db = -5.0
    owner.add_child(breath)
    breath.play()
    if menu_ambience_layers.size() > 1:
        menu_ambience_layers[1].stop()
        menu_ambience_layers[1].play()
    if menu_ambience_layers.size() > 2:
        menu_ambience_layers[2].stop()
        menu_ambience_layers[2].play()

func _commit_new_run_awakening(seed_value: int, owner: CanvasLayer, black_cover: ColorRect) -> void:
    if not is_instance_valid(owner): return
    # Stage 11 story entry hook: after menu blackout and before the first-room wake reveal.
    _start_run_immediate(seed_value,true)
    if is_instance_valid(menu_music_player): menu_music_player.stop()
    if not is_instance_valid(black_cover):
        _finish_new_run_awakening(owner)
        return
    var dimming := owner.find_child("TransitionDimming",true,false) as ColorRect
    black_cover.material = null
    black_cover.color = Color(0.006,0.012,0.018,0.68)
    black_cover.mouse_filter = Control.MOUSE_FILTER_STOP
    var transition_root := owner.find_child("CinematicTransitionInputLock",true,false) as Control
    var upper_lid := ColorRect.new()
    upper_lid.name = "AwakeningUpperEyelid"
    upper_lid.position = Vector2.ZERO
    upper_lid.size = Vector2(room_size.x,room_size.y * 0.5)
    upper_lid.color = Color(0.001,0.003,0.006,1.0)
    upper_lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var lower_lid := ColorRect.new()
    lower_lid.name = "AwakeningLowerEyelid"
    lower_lid.position = Vector2(0.0,room_size.y * 0.5)
    lower_lid.size = Vector2(room_size.x,room_size.y * 0.5)
    lower_lid.color = Color(0.001,0.003,0.006,1.0)
    lower_lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if is_instance_valid(transition_root):
        transition_root.add_child(upper_lid)
        transition_root.add_child(lower_lid)
    var wake_duration := 1.2 if bool(GameState.settings.get("reduced_motion",false)) else 2.2
    var reveal := create_tween()
    reveal.tween_property(black_cover,"color:a",0.0,wake_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    if is_instance_valid(transition_root):
        reveal.parallel().tween_property(upper_lid,"position:y",-room_size.y * 0.5,wake_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        reveal.parallel().tween_property(lower_lid,"position:y",room_size.y,wake_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    if is_instance_valid(dimming): reveal.parallel().tween_property(dimming,"color:a",0.0,wake_duration).set_trans(Tween.TRANS_SINE)
    reveal.tween_callback(_finish_new_run_awakening.bind(owner))

func _finish_new_run_awakening(owner: CanvasLayer) -> void:
    if is_instance_valid(owner): owner.queue_free()
    if is_instance_valid(menu_music_player): menu_music_player.stop()
    if is_instance_valid(menu_ambience_player): menu_ambience_player.stop()
    for ambient_layer: AudioStreamPlayer in menu_ambience_layers: ambient_layer.stop()
    _menu_transition_locked = false

func _begin_continue_transition() -> void:
    if _menu_transition_locked or not GameState.has_living_run(): return
    _menu_transition_locked = true
    var nodes := _make_transition_layer()
    _transition_canvas = nodes.canvas as CanvasLayer
    var top_cover := nodes.top as ColorRect
    var tween := create_tween()
    tween.tween_property(top_cover,"color:a",1.0,0.5).set_trans(Tween.TRANS_SINE)
    if is_instance_valid(menu_music_player) and menu_music_player.playing:
        tween.parallel().tween_property(menu_music_player,"volume_db",-42.0,0.5).set_trans(Tween.TRANS_SINE)
    tween.tween_callback(_load_continue_under_black.bind(_transition_canvas,top_cover))

func _load_continue_under_black(owner: CanvasLayer, black_cover: ColorRect) -> void:
    if not _menu_transition_locked or not is_instance_valid(owner) or not is_instance_valid(black_cover): return
    _continue_run_immediate()
    var reveal := owner.create_tween()
    reveal.tween_property(black_cover,"color:a",0.0,0.5).set_trans(Tween.TRANS_SINE)
    reveal.tween_callback(_finish_continue_transition.bind(owner))

func _finish_continue_transition(owner: CanvasLayer) -> void:
    if is_instance_valid(owner): owner.queue_free()
    _transition_canvas = null
    _menu_transition_locked = false

func _toggle_pause() -> void:
    if not running or game_over or not turn_manager.is_waiting(): return
    paused = not paused
    if paused:
        _show_pause()
        GameState.run_data["player"] = {"health":hp,"mana":mana,"position":[player.global_position.x,player.global_position.y]}
        GameState.store_floor_state(floor_state)
        GameState.save_run()
    else: _clear_modal()

func _end_run() -> void:
    if game_over: return
    _drop_equipped_weapon_visual()
    pending_player_command.clear()
    manual_escape_step = false
    if is_instance_valid(hero_animation_controller): hero_animation_controller.set_death(_hero_direction())
    hero_visual_state = HeroVisualState.DYING
    if is_instance_valid(player): player.visible = true
    if is_instance_valid(combat_controller): combat_controller.clear_target()
    navigation.cancel_movement()
    GameState.run_data["outcome"] = "Düştü"
    GameState.finish_run()
    game_over = true
    running = false
    hud.hide()
    for enemy in enemy_nodes:
        if is_instance_valid(enemy): enemy.queue_free()
    enemy_nodes.clear()
    for projectile in projectile_nodes:
        if is_instance_valid(projectile): projectile.queue_free()
    projectile_nodes.clear()
    for pickup in loot_nodes:
        if is_instance_valid(pickup): pickup.queue_free()
    loot_nodes.clear()
    var death_reveal := create_tween()
    death_reveal.tween_interval(0.95 if not bool(GameState.settings.get("reduced_motion",false)) else 0.35)
    if is_instance_valid(player): death_reveal.tween_property(player,"modulate:a",0.0,0.28).set_trans(Tween.TRANS_SINE)
    death_reveal.tween_callback(func():
        if is_instance_valid(player):
            player.hide()
            player.modulate.a = 1.0
        _show_death()
    )

func _drop_equipped_weapon_visual() -> void:
    var definition := _equipped_weapon_definition()
    var icon_path := str(definition.get("icon_path", ""))
    if icon_path.is_empty() or not ResourceLoader.exists(icon_path) or not is_instance_valid(player): return
    var texture := load(icon_path) as Texture2D
    if texture == null: return
    var start_world := player.global_position + Vector2(0.0, -18.0)
    if is_instance_valid(equipment_attachment) and is_instance_valid(equipment_attachment.visual) and equipment_attachment.visual.visible:
        start_world = equipment_attachment.to_global(equipment_attachment.visual.position)
        equipment_attachment.visual.hide()
    var dropped := Sprite2D.new()
    dropped.texture = texture
    dropped.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    dropped.scale = Vector2(0.48, 0.48)
    dropped.position = to_local(start_world)
    dropped.rotation = -0.25
    dropped.z_index = 1
    add_child(dropped)
    var tween := create_tween()
    tween.tween_property(dropped, "position", to_local(player.global_position + Vector2(12.0, -7.0)), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.parallel().tween_property(dropped, "rotation", 0.12, 0.18)
    tween.tween_property(dropped, "position", to_local(player.global_position + Vector2(20.0, 1.0)), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tween.parallel().tween_property(dropped, "rotation", 0.35, 0.18)

func _return_to_menu() -> void:
    pending_player_command.clear()
    manual_escape_step = false
    attack_after_approach = false
    auto_walk = false
    if is_instance_valid(combat_controller): combat_controller.clear_target()
    navigation.cancel_movement()
    running = false
    paused = false
    game_over = false
    hud.hide()
    for enemy in enemy_nodes:
        if is_instance_valid(enemy): enemy.queue_free()
    enemy_nodes.clear()
    for pickup in loot_nodes:
        if is_instance_valid(pickup): pickup.queue_free()
    loot_nodes.clear()
    for projectile in projectile_nodes:
        if is_instance_valid(projectile): projectile.queue_free()
    projectile_nodes.clear()
    GameState.save_run()
    _clear_modal()
    _release_gameplay()
    _show_main_menu()

func _release_gameplay() -> void:
    for node: Node in [player,dungeon,navigation,turn_manager,hud,game_backdrop_layer,game_atmosphere_layer,ambient_player,ability_sfx_player,combat_sfx_player]:
        if is_instance_valid(node): node.queue_free()
    ability_buttons.clear()
    player=null; game_camera=null; hero_sprite=null; hero_animation_controller=null; equipment_attachment=null
    dungeon=null; navigation=null; combat_controller=null; turn_manager=null; hud=null
    game_backdrop_layer=null; game_atmosphere_layer=null; menu_backdrop=null; fog_overlay=null
    ambient_player=null; ability_sfx_player=null; combat_sfx_player=null; gameplay_initialized=false
    enemy_nodes.clear(); projectile_nodes.clear(); loot_nodes.clear(); torch_lights.clear()

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_PAUSED:
        for audio_player: AudioStreamPlayer in [menu_music_player,menu_ambience_player,ambient_player,ability_sfx_player,combat_sfx_player]:
            if is_instance_valid(audio_player): audio_player.stream_paused=true
        for ambience_layer: AudioStreamPlayer in menu_ambience_layers:
            if is_instance_valid(ambience_layer): ambience_layer.stream_paused=true
        if is_instance_valid(menu_layer):
            var dust := menu_layer.find_child("DustMotes",true,false) as CPUParticles2D
            if is_instance_valid(dust): dust.emitting=false
        GameState.save_run()
    elif what == NOTIFICATION_APPLICATION_RESUMED:
        for audio_player: AudioStreamPlayer in [menu_music_player,menu_ambience_player,ambient_player,ability_sfx_player,combat_sfx_player]:
            if is_instance_valid(audio_player): audio_player.stream_paused=false
        for ambience_layer: AudioStreamPlayer in menu_ambience_layers:
            if is_instance_valid(ambience_layer): ambience_layer.stream_paused=false
        if is_instance_valid(menu_layer):
            var dust := menu_layer.find_child("DustMotes",true,false) as CPUParticles2D
            if is_instance_valid(dust): dust.emitting=true

func _on_health_changed(value: float, source_direction: Vector2 = Vector2.ZERO) -> void:
    var previous_hp := hp
    if value < previous_hp:
        var actor_effects: Dictionary = turn_effects.effects.get("player",{})
        if actor_effects.has("veil") or actor_effects.has("wall") or actor_effects.has("time"):
            value = previous_hp
        else:
            var evade_rank := _skill_rank("SP09")+_skill_rank("SP10")+_skill_rank("AP17")+_skill_rank("SP01")+_skill_rank("AP09")
            var evaded := randf()<minf(0.4,float(evade_rank)*0.035)
            if evaded:
                value=previous_hp
            else:
                var incoming := previous_hp-value
                var defense_rank := _skill_rank("WP01")+_skill_rank("WP09")+_skill_rank("WP15")+_skill_rank("WP16")+_skill_rank("WP18")+_skill_rank("AP13")
                if hp < _player_max_health()*0.33:
                    defense_rank += _skill_rank("WP07")+_skill_rank("SP17")+_skill_rank("WP20")
                var mana_absorb := minf(mana,float(_skill_rank("MP12")))
                if mana_absorb>0.0: mana-=mana_absorb
                incoming=maxf(1.0,incoming-float(GameState.stat_totals().get("defense",0.0))-float(defense_rank)-mana_absorb)
                value=previous_hp-incoming
                var gear_resistance := minf(0.65,_equipped_trait_power(4)*0.025)
                var guard_factor := (0.35 if actor_effects.has("guard") or actor_effects.has("shell") else (0.55 if actor_effects.has("smoke") else 1.0))*(1.0-gear_resistance)
                value = previous_hp-(previous_hp-value)*guard_factor
    var max_health := _player_max_health() if GameState.has_active_run() else 100.0
    hp = clampf(value, 0.0, max_health)
    if is_instance_valid(health_bar): health_bar.max_value = max_health
    if hp < previous_hp and bool(GameState.settings.get("camera_shake",true)) and not bool(GameState.settings.get("reduced_motion",false)):
        _trigger_camera_shake(minf(5.0,(previous_hp-hp)*0.12))
    health_bar.value = hp
    if hp < previous_hp and hp > 0.0 and running and not paused:
        hit_reaction_time = 0.58
        hero_visual_state = HeroVisualState.HIT_REACTION
        hero_animation_controller.set_hit(_direction_for_vector(source_direction) if source_direction.length_squared() > 0.01 else _hero_direction())
    if hp<=0.0 and GameState.has_active_run() and _skill_rank("WP17")+_skill_rank("MP18")>0 and not bool(GameState.run_data.get("revive_used",false)):
        hp=12.0
        GameState.run_data["revive_used"]=true
        if is_instance_valid(health_bar): health_bar.value=hp
        _show_status("ÖLÜMÜN EŞİĞİNDEN DÖNDÜN",Color(0.86,0.68,0.5))
    if hp <= 30.0: _emit_passive_event("low_health")

func _trigger_camera_shake(intensity: float) -> void:
    if not is_instance_valid(game_camera): return
    game_camera.offset = Vector2(randf_range(-intensity,intensity),randf_range(-intensity,intensity))
    var shake := create_tween()
    shake.tween_property(game_camera,"offset",Vector2.ZERO,0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _direction_for_vector(direction: Vector2) -> String:
    if direction.length_squared() < 0.0001: return _hero_direction()
    var angle := wrapf(direction.angle(), -PI, PI)
    if angle >= -PI/8 and angle < PI/8: return "e"
    if angle < -3*PI/8 and angle >= -5*PI/8: return "n"
    if angle >= 3*PI/8 and angle < 5*PI/8: return "s"
    if angle >= PI/8 and angle < 3*PI/8: return "se"
    if angle >= 5*PI/8 and angle < 7*PI/8: return "sw"
    if angle >= 7*PI/8 or angle < -7*PI/8: return "w"
    if angle < -PI/8 and angle >= -3*PI/8: return "ne"
    return "nw"

func _on_viewport_resized() -> void:
    room_size = get_viewport_rect().size
    _apply_camera_columns(float(GameState.settings.get("camera_columns", DEFAULT_CAMERA_COLUMNS)), false)
    # Fog is anchored to its CanvasLayer viewport and resizes with the viewport.
    if is_instance_valid(hud):
        var top: PanelContainer = hud.get_child(0) as PanelContainer
        if is_instance_valid(top): top.size.x = room_size.x - 28
        var lower: HBoxContainer = hud.get_child(1) as HBoxContainer
        if is_instance_valid(lower): lower.position.y = room_size.y - 134
    if is_instance_valid(player) and not running: player.position = _hero_home()
    _layout_modal()

func _layout_for_viewport() -> void:
    _on_viewport_resized()

func _layout_modal() -> void:
    if not is_instance_valid(menu_layer): return
    if menu_layer.get_child_count() < 2: return
    var box := menu_layer.get_child(1) as PanelContainer
    if not is_instance_valid(box): return
    if game_over: box.position = Vector2((room_size.x-350)*0.5,(room_size.y-320)*0.5)
    elif paused: box.position = Vector2((room_size.x-340)*0.5,(room_size.y-290)*0.5)
    else: box.position = Vector2((room_size.x-365)*0.5,(room_size.y-410)*0.5)

func _impact(position: Vector2, heavy: bool, critical: bool = false) -> void:
    var flash := Node2D.new()
    flash.position = position
    flash.set_script(preload("res://scripts/impact_fx.gd"))
    flash.heavy = heavy
    flash.critical = critical
    add_child(flash)

func _impact_ability(position: Vector2, ability_id: String) -> void:
    var flash := Node2D.new()
    flash.position = position
    flash.set_script(preload("res://scripts/impact_fx.gd"))
    flash.heavy = true
    flash.ability_id = ability_id
    add_child(flash)

func _spawn_afterimage() -> void:
    var ghost := Sprite2D.new()
    ghost.texture = hero_sprite.sprite_frames.get_frame_texture(hero_sprite.animation, hero_sprite.frame)
    ghost.position = player.position
    ghost.scale = hero_sprite.scale
    ghost.centered = false
    ghost.position += hero_sprite.position
    ghost.modulate = Color(0.24,0.83,0.91,0.38)
    ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    ghost.z_index = 7
    add_child(ghost)
    var tw := create_tween()
    tw.tween_property(ghost,"modulate:a",0.0,0.22)
    tw.tween_callback(ghost.queue_free)

func _show_status(text: String, color: Color) -> void:
    status_label.text = text
    status_label.add_theme_color_override("font_color", color)
    status_label.modulate.a = 1.0
    var tw := create_tween()
    tw.tween_interval(1.1)
    tw.tween_property(status_label,"modulate:a",0.0,0.4)

func _make_bar(color: Color) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bar.custom_minimum_size = Vector2(165,12)
    bar.max_value = 100
    bar.value = 100
    bar.show_percentage = false
    bar.add_theme_stylebox_override("background", _panel_style(Color(0.05,0.07,0.1),Color(0.2,0.24,0.27,0.5)))
    bar.add_theme_stylebox_override("fill", _panel_style(color,color))
    return bar

func _small_label(text: String, size: int, color: Color) -> Label:
    var label := Label.new()
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.text = text
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_font_override("font", MENU_FONT)
    label.add_theme_color_override("font_color", color)
    label.add_theme_color_override("font_shadow_color", Color(0,0,0,0.9))
    label.add_theme_constant_override("shadow_offset_x",1)
    label.add_theme_constant_override("shadow_offset_y",2)
    return label

func _make_button(text: String, dimensions: Vector2, size: int) -> Button:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = dimensions
    button.add_theme_font_size_override("font_size", size)
    button.add_theme_font_override("font", MENU_FONT)
    button.add_theme_color_override("font_color", Color(0.86,0.89,0.85))
    button.add_theme_color_override("font_hover_color", Color(0.97,0.93,0.79))
    button.add_theme_stylebox_override("normal", _panel_style(Color(0.018,0.027,0.034,0.91),Color(0.58,0.42,0.22,0.86)))
    button.add_theme_stylebox_override("hover", _panel_style(Color(0.085,0.075,0.043,0.96),Color(0.9,0.7,0.36,1)))
    button.add_theme_stylebox_override("pressed", _panel_style(Color(0.16,0.12,0.062,1),Color(1,0.81,0.46,1)))
    button.add_theme_stylebox_override("focus", _panel_style(Color(0.07,0.065,0.045,0.98),Color(0.82,0.68,0.4,1)))
    button.pressed.connect(_haptic_feedback)
    return button

func _panel_style(fill: Color, border: Color, border_width: int = 1) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(border_width)
    style.set_corner_radius_all(5)
    style.content_margin_left = 10
    style.content_margin_right = 10
    style.content_margin_top = 7
    style.content_margin_bottom = 7
    return style

func _modal_base() -> Control:
    var layer := Control.new()
    layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.mouse_filter = Control.MOUSE_FILTER_STOP
    var veil := ColorRect.new()
    veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    veil.color = Color(0.012,0.018,0.034,0.76)
    veil.mouse_filter = Control.MOUSE_FILTER_STOP
    layer.add_child(veil)
    var canvas := CanvasLayer.new()
    canvas.layer = 5
    add_child(canvas)
    canvas.add_child(layer)
    layer.set_meta("canvas_layer",canvas)
    return layer

func _haptic_feedback() -> void:
    if bool(GameState.settings.get("vibration",true)) and OS.has_feature("android"):
        Input.vibrate_handheld(16)

func _modal_box(dimensions: Vector2, position: Vector2) -> PanelContainer:
    var box := PanelContainer.new()
    box.position = position
    box.size = dimensions
    box.add_theme_stylebox_override("panel", _panel_style(Color(0.025,0.041,0.067,0.97),Color(0.42,0.66,0.7,0.85)))
    return box

func _clear_modal() -> void:
    for motion_tween: Tween in _menu_motion_tweens:
        if is_instance_valid(motion_tween) and motion_tween.is_running():
            motion_tween.kill()
    _menu_motion_tweens.clear()
    if is_instance_valid(menu_layer):
        var canvas: CanvasLayer = menu_layer.get_meta("canvas_layer")
        if is_instance_valid(canvas): canvas.queue_free()
    menu_layer = null

func _is_attacking() -> bool:
    return attack_duration > 0.05
