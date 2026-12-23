extends RefCounted

# Call on a cleared floor, instead of the lattice generator for new saves.
static func apply(dungeon,plan):
	dungeon.rooms.assign(plan.rooms)
	dungeon.floors=plan.floors.duplicate()
	dungeon.floor_number=plan.depth
	dungeon.seed_value=plan.floor_seed
	dungeon.room_centers.clear()
	dungeon.corridors.clear()
	dungeon.trap_cells.assign(plan.hazards)
	for rect:Rect2i in plan.rooms:
		dungeon.room_centers.append(dungeon.cell_to_world_center(rect.get_center()))
	for edge in plan.corridors:
		var a:Vector2i=plan.rooms[edge.from].get_center()
		var b:Vector2i=plan.rooms[edge.to].get_center()
		dungeon.corridors.append({"from":[a.x,a.y],"to":[b.x,b.y],"width":edge.width})
	dungeon.stairs_position=dungeon.cell_to_world_center(plan.stairs)
	dungeon._build_navigation()
	sync(dungeon,plan)

static func sync(dungeon,plan):
	for p:Vector2i in plan.doors:
		dungeon.navigation.set_point_solid(p,plan.blocked(p))
