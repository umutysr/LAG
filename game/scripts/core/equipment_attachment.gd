extends Node2D
class_name LAGEquipmentAttachment

## Equipment sprites are optional until the equipment rendering stage.
## This node provides stable per-frame anchors without changing combat data.
var attachment_name := "RightHand"
var visual: Sprite2D
var texture_by_definition: Dictionary = {}

func _ready() -> void:
	visual = Sprite2D.new()
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.centered = true
	visual.hide()
	add_child(visual)

func apply_definition(definition: Dictionary) -> void:
	var texture_path := str(definition.get("world_sprite", ""))
	if texture_path.is_empty() or not ResourceLoader.exists(texture_path):
		visual.texture = null
		visual.hide()
		return
	visual.texture = load(texture_path) as Texture2D
	visual.scale = Vector2.ONE * 0.56
	visual.visible = visual.texture != null

func apply_pose(clip: String, direction: String, frame_index: int) -> void:
	var anchors := LAGHeroVisualProfile.attachments_for(direction)
	visual.position = anchors.get(attachment_name, LAGHeroVisualProfile.RIGHT_HAND_ANCHOR)
	visual.z_index = 2 if attachment_name in ["RightHand", "LeftHand"] else -1
	var direction_vector: Vector2 = {"n":Vector2.UP,"ne":Vector2(1,-1).normalized(),"e":Vector2.RIGHT,"se":Vector2(1,1).normalized(),"s":Vector2.DOWN,"sw":Vector2(-1,1).normalized(),"w":Vector2.LEFT,"nw":Vector2(-1,-1).normalized()}.get(direction,Vector2.DOWN)
	visual.rotation = direction_vector.angle() + PI*0.5
