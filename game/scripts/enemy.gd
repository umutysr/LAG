extends Node2D
class_name DungeonEnemy
signal defeated(enemy: DungeonEnemy)
@export var archetype := "rat"
@export var health := 42.0
@export var speed := 42.0
@export var damage := 8.0
@export var attack_range := 42.0
var target: Node2D
var windup := 0.0
var cooldown := 0.5
var hit_flash := 0.0
var dead := false
var art: Sprite2D
func _ready() -> void:
    art = Sprite2D.new()
    var path := "res://assets/enemies/hollow_rat.png"
    if archetype == "guard": path = "res://assets/enemies/fallen_guard.png"
    if archetype == "wraith": path = "res://assets/enemies/chain_wraith.png"
    if archetype == "crawler": path = "res://assets/enemies/bone_crawler.png"
    if archetype == "cultist": path = "res://assets/enemies/lantern_cultist.png"
    if archetype == "crawler":
        speed = 72.0
        damage = 7.0
        attack_range = 34.0
        health = 36.0
    elif archetype == "guard":
        speed = 30.0
        damage = 13.0
        health = 68.0
    elif archetype == "wraith":
        speed = 39.0
        damage = 10.0
        attack_range = 82.0
    elif archetype == "cultist":
        speed = 26.0
        damage = 7.0
        attack_range = 142.0
        health = 38.0
    elif archetype == "rat":
        speed = 63.0
        damage = 8.0
        health = 40.0
    art.texture = load(path) as Texture2D
    art.scale = Vector2(0.56, 0.56)
    art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    add_child(art)
    z_index = 0
func _process(delta: float) -> void:
    if dead or target == null: return
    cooldown = maxf(0.0, cooldown - delta)
    hit_flash = maxf(0.0, hit_flash - delta)
    if windup > 0.0:
        windup -= delta
        if windup <= 0.0 and global_position.distance_to(target.global_position) <= attack_range + 12.0:
            if target.has_method("take_damage"): target.take_damage(damage)
            cooldown = 1.1
        queue_redraw()
        return
    var to_player := target.global_position - global_position
    var dist := to_player.length()
    if dist > attack_range:
        global_position += to_player.normalized() * speed * delta
        _separate_from_neighbors(delta)
    elif cooldown <= 0.0:
        windup = 0.82 if archetype == "cultist" else (0.58 if archetype == "guard" else 0.34)
    queue_redraw()
func _separate_from_neighbors(delta: float) -> void:
    for other in get_parent().get_children():
        if other == self or not other is DungeonEnemy or other.dead: continue
        var away: Vector2 = global_position - other.global_position
        var distance := away.length()
        if distance > 0.0 and distance < 46.0:
            global_position += away / distance * (46.0 - distance) * minf(1.0, delta * 4.0)

func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO) -> void:
    if dead: return
    health -= amount
    hit_flash = 0.14
    global_position += knockback
    if health <= 0.0:
        dead = true
        defeated.emit(self)
        queue_free()
    queue_redraw()
func _draw() -> void:
    draw_ellipse_shadow()
    if windup > 0.0:
        var ratio := 1.0 - windup / 0.48
        draw_arc(Vector2(0,-18), 30.0, -PI*0.85, -PI*0.15, 24, Color(1.0,0.25+ratio*0.4,0.18,0.85), 3.0, true)
    var w := 42.0
    draw_rect(Rect2(-w/2,-70,w,5), Color(0.035,0.045,0.06,0.9))
    draw_rect(Rect2(-w/2,-70,w*clampf(health/42.0,0.0,1.0),5), Color(0.68,0.24,0.26,0.95))
func draw_ellipse_shadow() -> void:
    draw_set_transform(Vector2(0, 38), 0.0, Vector2(1.0,0.34))
    draw_circle(Vector2.ZERO, 29.0, Color(0.01,0.015,0.03,0.5))
    draw_set_transform(Vector2.ZERO)
