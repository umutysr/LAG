extends RefCounted
class_name LAGHeroVisualProfile

const CANVAS_SIZE := Vector2i(96, 96)
const FEET_ANCHOR := Vector2(48, 92)
const ROOT_OFFSET := Vector2(-48, -92)
const HEAD_ANCHOR := Vector2(48, 18)
const CHEST_ANCHOR := Vector2(48, 39)
const WAIST_ANCHOR := Vector2(48, 54)
const LEFT_HAND_ANCHOR := Vector2(34, 46)
const RIGHT_HAND_ANCHOR := Vector2(62, 46)
const BACK_ANCHOR := Vector2(37, 40)
const LEFT_FOOT_ANCHOR := Vector2(39, 87)
const RIGHT_FOOT_ANCHOR := Vector2(57, 87)

static func attachments_for(direction: String) -> Dictionary:
	var result := {
		"Head": HEAD_ANCHOR,
		"Neck": Vector2(48, 28),
		"Chest": CHEST_ANCHOR,
		"Waist": WAIST_ANCHOR,
		"LeftHand": LEFT_HAND_ANCHOR,
		"RightHand": RIGHT_HAND_ANCHOR,
		"LeftFoot": LEFT_FOOT_ANCHOR,
		"RightFoot": RIGHT_FOOT_ANCHOR,
		"Back": BACK_ANCHOR,
		"FeetAnchor": FEET_ANCHOR,
	}
	if direction in ["w", "sw", "nw"]:
		for key: String in result:
			var point: Vector2 = result[key]
			result[key] = Vector2(CANVAS_SIZE.x - point.x, point.y)
	return result

static func layer_order(clip: String) -> Array[String]:
	if clip.begins_with("bow_") or clip.begins_with("staff_"):
		return ["Back", "Body", "WeaponBack", "WeaponHand", "FrontCloth", "Effects"]
	return ["Back", "Body", "WeaponBack", "WeaponHand", "FrontCloth", "Effects"]
