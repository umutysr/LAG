extends RefCounted
const Art=preload("art.gd")
var sprites:=[]
var biome:=-1
func setup(b:int):
	if biome==b: return
	biome=b
	sprites.clear()
	var art=Art.new()
	for i in 18: sprites.append(art.make(b,i))
func view(a,player:Vector2i,all:=false,key_taken:=false,span:=Vector2i(11,17))->Image:
	setup(a.biome)
	if all: span=a.size
	var origin:=Vector2i.ZERO if all else player-span/2
	var out:=Image.create(span.x*32,span.y*32,false,Image.FORMAT_RGBA8)
	out.fill(Color("070911"))
	for y in span.y:
		for x in span.x:
			var p:=origin+Vector2i(x,y)
			if not all and not a.seen.has(p): continue
			var ids:=[]
			var h:=absi(hash(Vector3i(p.x,p.y,a.floor_seed)))
			if not a.floors.has(p) or a.doors.get(p)=="hidden":
				for d:Vector2i in a.DIR:
					if a.floors.has(p+d):
						ids.append(8)
						if d==Vector2i.DOWN and h%8==0: ids.append(15)
						break
			else:
				ids.append(h%5 if hash(Vector3i(p.x/3,p.y/3,a.floor_seed))%6!=0 else 5+h%3)
				if a.blocked(p): ids.append(10 if a.doors[p]=="locked" else 9)
				elif p==a.stairs: ids.append(11)
				elif p==a.key and not key_taken: ids.append(12)
				elif a.hazards.has(p): ids.append(13)
				elif a.secret.has_point(p) and p==a.secret.get_center(): ids.append(17)
				elif h%69==0: ids.append(14)
			if p==player: ids.append(16)
			var pos:=Vector2i(x,y)*32
			for id in ids: out.blend_rect(sprites[id],Rect2i(0,0,32,32),pos)
			if not all and not a.visible.has(p):
				var dim:=out.get_region(Rect2i(pos,Vector2i(32,32)))
				dim.adjust_bcs(.36,1,0.45)
				out.blit_rect(dim,Rect2i(0,0,32,32),pos)
	return out
