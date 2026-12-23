extends Node2D
class_name LAGEquipmentAttachment

var visual: Sprite2D
var current := ""
var kind := -1
const HANDS := {"n":Vector2(65,60),"ne":Vector2(60,59),"e":Vector2(55,61),"se":Vector2(50,60),"s":Vector2(31,60),"sw":Vector2(31,61),"w":Vector2(40,60),"nw":Vector2(34,61)}

func _ready() -> void:
	visual = Sprite2D.new()
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.hide()
	add_child(visual)

func apply_definition(definition: Dictionary) -> void:
	var path := str(definition.get("world_sprite",""))
	if path == current: return
	current = path
	visual.hide()
	visual.texture = null
	kind = -1
	if path.is_empty() or not ResourceLoader.exists(path): return
	visual.texture = load(path) as Texture2D
	kind = clampi(int(definition.get("visual_kind",0)),0,3)
	var grip: Array = definition.get("grip",[32,48])
	visual.offset = Vector2(32,32)-Vector2(grip[0],grip[1])
	visual.scale = Vector2.ONE * float([0.86,0.84,0.52,1.06][kind])
	visual.show()

func apply_pose(clip: String, direction: String, frame_index: int) -> void:
	# Combat atlas already contains the attack weapon.
	visual.visible = kind>=0 and (clip.begins_with("idle") or clip.begins_with("walk") or clip.begins_with("run") or clip.is_empty())
	if not visual.visible:return
	var motion := 0.0 if clip.begins_with("idle") else sin(frame_index*TAU/12.0)
	var side := -1.0 if direction in ["s","sw","w","nw"] else 1.0
	visual.position = HANDS.get(direction,Vector2(31,60))
	visual.position += Vector2(3.0*motion,absf(motion)*2.0)
	visual.z_index = -1 if direction in ["n","nw","ne"] else 1
	visual.rotation = side * (float([0.69,0.22,0.98,0.24][kind])+motion*0.13)
	visual.scale.x = absf(visual.scale.x)*side
