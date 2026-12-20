extends Node2D

signal collected(definition: Dictionary, loot_id: String)
var definition: Dictionary = {}
var loot_id := ""
var player: Node2D
var elapsed := 0.0
var label: Label
var icon: Sprite2D
var collect_requested := false

func _ready() -> void:
    z_index=5
    icon=Sprite2D.new(); icon.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST; icon.scale=Vector2(0.55,0.55); add_child(icon)
    var path:=str(definition.get("icon_path", ""))
    if not path.is_empty() and ResourceLoader.exists(path):
        icon.texture=load(path)
    else:
        icon.hide()
    label=Label.new(); label.text=str(definition.get("name",{}).get("tr","Eşya")); label.position=Vector2(-70,-58); label.size=Vector2(140,22); label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; label.add_theme_font_size_override("font_size",9); label.add_theme_color_override("font_color",Color(0.9,0.77,0.49)); add_child(label)

func _draw() -> void:
    if not is_instance_valid(icon) or not icon.visible:
        draw_circle(Vector2.ZERO,11.0,Color(0.68,0.56,0.27,0.20))
        draw_circle(Vector2.ZERO,5.0,Color(0.88,0.75,0.4,0.82))

func _process(delta: float) -> void:
    elapsed+=delta
    icon.position.y=sin(elapsed*3.0)*3.0
func collect_now() -> bool:
    if collect_requested: return false
    if not is_instance_valid(player) or global_position.distance_to(player.global_position) >= 38.0: return false
    collect_requested = true
    var is_consumable := str(definition.get("category", "")) == "consumable"
    var added := GameState.add_consumable(str(definition.get("id", "")), loot_id) if is_consumable else not GameState.add_item(str(definition.get("id", "")), loot_id).is_empty()
    if not added:
        collect_requested = false
        label.text="ENVANTER DOLU"
        return false
    collected.emit(definition, loot_id)
    queue_free()
    return true
