extends SceneTree

const Attachment = preload("res://scripts/core/equipment_attachment.gd")
const Plan = preload("res://scripts/vault/layout.gd")
const DungeonPaint = preload("res://scripts/vault/skin.gd")
func _initialize():
	call_deferred("check")

func read(key):
	return JSON.parse_string(FileAccess.get_file_as_string("res://resources/catalogs/"+key+".json"))

func check():
	var equipment = read("equipment_definitions")
	assert(read("active_abilities").size()==40 and read("passive_abilities").size()==80)
	assert(JSON.parse_string(FileAccess.get_file_as_string("res://resources/story/descent_stories.json")).has("35"))
	assert(ResourceLoader.exists("res://assets/enemies/lag_run_bosses.png"))
	assert(equipment.size()==200)
	var pixels={}
	var small={}
	var stories={}
	var hand=Attachment.new()
	root.add_child(hand)
	var weapons=0
	var poses=0
	for item in equipment:
		stories[item.lore.tr]=true
		for key in ["icon_path","world_sprite"]:
			if key=="world_sprite" and item.category!="weapon":continue
			var path=item[key]
			var tex=load(path)
			assert(tex!=null)
			var pic=tex.get_image()
			if pic.is_compressed():pic.decompress()
			var size=128 if key=="icon_path" else 64
			assert(pic.get_size()==Vector2i(size,size))
			var bounds=pic.get_used_rect()
			assert(bounds.has_area() and bounds.position.x>0 and bounds.position.y>0 and bounds.end.x<size and bounds.end.y<size)
			var digest=hash(pic.get_data())
			assert(not pixels.has(digest),str(path))
			pixels[digest]=true
			if key=="icon_path":
				pic.resize(40,40,Image.INTERPOLATE_LANCZOS)
				small[hash(pic.get_data())]=true
				continue
			assert(pic.get_pixel(int(item.grip[0]),int(item.grip[1])).a>0.5,str(path))
			weapons+=1
			hand.apply_definition(item)
			assert(hand.kind==int(weapons-1)/20)
			for face in hand.HANDS:
				for action in ["idle","walk","run"]:
					for frame in 12:
						hand.apply_pose(action+"_"+face,face,frame)
						assert(hand.visual.visible and hand.visual.texture==tex)
						poses+=1
			hand.apply_pose("bow_attack_n","n",5)
			assert(not hand.visual.visible)
			hand.apply_definition({})
			assert(hand.visual.texture==null and not hand.visual.visible)
	assert(weapons==80 and small.size()==200 and stories.size()==200)
	hand.free()
	var themes={}
	for n in range(1,36):
		var a=Plan.new().build(Plan.seed_for(235,n),n)
		var skin=DungeonPaint.new()
		skin.decorate(a)
		a.observe(a.start)
		var im=skin.render(a,a.start-Vector2i(4,5),Vector2i(9,11),false,false)
		assert(not im.is_empty())
		themes[hash(skin.floor_tiles[0].get_data())]=true
	assert(themes.size()==6)
	print("LAG_RUN_CONTENT_PASS: 200 different icons at 40px; 80 held; ",poses," transforms; 35 floors rendered, 6 themes")
	quit()
