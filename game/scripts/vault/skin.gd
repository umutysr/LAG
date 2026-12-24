extends RefCounted
# Source detail is independent of 32px world coordinates. No viewport screenshots.
const T=80
const U=Vector2i.UP
const L=Vector2i.LEFT
const R=Vector2i.RIGHT
const D=Vector2i.DOWN
var floor_tiles:=[]
var stone:=[]
var props:=[]
var cache:={}
var shaded:={}
var theme:=1
var features:={}
var ground:={}
var lights:=[]
var arena:=Rect2i()
var crossing:={}
var path:String

func _init():
	path=get_script().resource_path.get_base_dir()
	for name in ["slate","props"]:
		var source:Image=load(path+"/"+name+".png").get_image()
		if source.is_compressed(): source.decompress()
		source.convert(Image.FORMAT_RGBA8)
		for i in 16:
			var x:=roundi((i%4)*source.get_width()/4.0)
			var y:=roundi(floori(i/4.0)*source.get_height()/4.0)
			var cut:=source.get_region(Rect2i(x,y,313,313))
			if name=="slate":
				cut.resize(T,T,Image.INTERPOLATE_LANCZOS)
				stone.append(cut)
			else: props.append(cut)
func decorate(a):
	theme=1+(a.depth-1)%5
	cache.clear()
	shaded.clear()
	floor_tiles.clear()
	var sheet:Image=load("res://assets/vault/stone36.png").get_image()
	if sheet.is_compressed(): sheet.decompress()
	sheet.convert(Image.FORMAT_RGBA8)
	for n in 6:
		var slab:=sheet.get_region(Rect2i(160*n,160*a.biome,160,160))
		slab.resize(T,T,Image.INTERPOLATE_LANCZOS)
		slab.adjust_bcs(1.19,1.0,0.94)
		floor_tiles.append(slab)
	features.clear()
	ground.clear()
	crossing.clear()
	lights.clear()
	arena=Rect2i()
	for i in a.rooms.size():
		var r:Rect2i=a.rooms[i]
		var c:=r.get_center()
		var boss:bool=a.kinds[i]=="boss"
		if boss: arena=r
		var ids:Array=[[3,3,6],[8,3,3],[3,6,3],[11,3,11],[12,13,12]][theme-1]
		if boss: ids=[3,14,3]
		elif i!=0 and i!=a.exit_index and i%2==0:
			ids=[3,6,3] if a.kinds[i]!="tomb" else [6,3,6]
		var side:=Vector2i(r.position.x-1,c.y-1) if i%3!=1 else Vector2i(r.end.x,c.y+1)
		var bottom:=Vector2i(r.end.x-1,r.end.y-1)
		for spot:Vector2i in [bottom,Vector2i(r.position.x,r.end.y-1),r.position,Vector2i(r.end.x-1,r.position.y)]:
			if spot==a.key or spot==a.start or spot==a.stairs or a.hazards.has(spot): continue
			if a.floors.has(spot+U) and a.floors.has(spot+D): continue
			if a.floors.has(spot+L) and a.floors.has(spot+R): continue
			if a.doors.has(spot+L) or a.doors.has(spot+R) or a.doors.has(spot+U) or a.doors.has(spot+D): continue
			ground[spot]=[4,7,5,4][i%4]
			break
		if not a.floors.has(side):
			lights.append(side)
			features[side]=2
		for k in 3:
			var p:=Vector2i([r.position.x+1,c.x,r.end.x-1][k],r.position.y-1)
			if not a.floors.has(p) and (k!=1 or ids[k]!=3): features[p]=ids[k]
		if theme==5 and not boss:
			for y in range(r.position.y,c.y): crossing[Vector2i(c.x,y)]=true
		if theme==2 or theme==4:
			for x in range(r.position.x,r.end.x):
				for y in range(r.position.y,r.end.y):
					var q:=Vector2i(x,y)
					if abs(x-c.x)>1 and abs(y-c.y)>1 and q!=a.key and not a.hazards.has(q):
						crossing[q]=true

func stamp(out:Image,id:int,center:Vector2i,width:int):
	var token:=id*1000+width
	if not cache.has(token):
		var pic:Image=props[id].duplicate()
		pic.resize(width,width,Image.INTERPOLATE_LANCZOS)
		cache[token]=pic
	out.blend_rect(cache[token],Rect2i(0,0,width,width),center-Vector2i.ONE*(width/2))

func surface(p:Vector2i,wall:bool)->Image:
	var idx:=absi(hash(p))%16
	var k:=idx+(16 if wall else 0)
	if cache.has(-k-1): return cache[-k-1]
	var pic:Image=stone[idx].duplicate()
	if not wall and not floor_tiles.is_empty():
		pic=floor_tiles[idx%6].duplicate()
		if idx>=6:pic.flip_x()
		if idx>=12:pic.flip_y()
	if wall:
		pic.fill(Color("090c10"))
		for row in 4:
			for col in 3:
				var pos:=Vector2i(col*40-row%2*20,row*20)
				var chip:Image=stone[(idx+row+col)%16].get_region(Rect2i(5,6,39,18))
				chip.adjust_bcs(.66+.08*((idx+col+row)%4),1.05,.9)
				pic.blit_rect(chip,Rect2i(0,0,39,18),pos)
				pic.fill_rect(Rect2i(pos.x+2,pos.y,35,1),Color("525658"))
	cache[-k-1]=pic
	return pic

# CPU reference painter. Reuse prebuilt stamps, only rebuild on changed cells.
func render(a,origin:Vector2i,span:Vector2i,reveal:bool,taken:bool,show_boss:=false)->Image:
	var out:=Image.create(span.x*T,span.y*T,false,Image.FORMAT_RGBA8)
	out.fill(Color("030507"))
	var decals:=[]
	var bounds:=Rect2i(origin,span)
	for y in span.y:
		for x in span.x:
			var p:=origin+Vector2i(x,y)
			if not reveal and not a.seen.has(p): continue
			var wall:bool=not a.floors.has(p) or a.doors.get(p)=="hidden"
			if wall:
				var edge:=false
				for v in [U,D,L,R,U+L,U+R,D+L,D+R]:
					if a.floors.has(p+v): edge=true
				if not edge: continue
			var t:Image=surface(p,wall).duplicate()
			var dest:=Vector2i(x,y)*T
			if not wall:
				if arena.has_point(p):
					var radius:=float(mini(arena.size.x,arena.size.y))*.41
					var shift:=Vector2(p-arena.get_center())*T-Vector2.ONE*T*.5
					if absf(shift.length()/T-radius)<1.6:
						for yy in T:
							for xx in T:
								var delta:=absf((shift+Vector2(xx,yy)).length()-radius*T)
								if delta<10:
									var color:=t.get_pixel(xx,yy)
									t.set_pixel(xx,yy,color.lerp(Color("84694c"),.77) if delta<2 or delta>8 else color*.62)
				if crossing.has(p):
					if theme==5:
						t.adjust_bcs(.7,1,.3)
						for yy in T:
							for xx in T:
								var col:=t.get_pixel(xx,yy)
								t.set_pixel(xx,yy,col*Color(1.45,.65,.64))
						for xx in [4,7,72,75]: t.fill_rect(Rect2i(xx,0,1,T),Color("755441"))
					elif theme==2:
						for yy in T:
							for xx in T:
								var f:=sin(yy*.29+sin(xx*.09)*.7)+sin(yy*.53+xx*.055)
								var glow:=maxf(f-1.32,0.0)*.45
								t.set_pixel(xx,yy,Color(.03,.13,.15)+Color(.26,.57,.58)*glow+t.get_pixel(xx,yy)*.15)
						for dir:Vector2i in [L,U,R,D]:
							if crossing.has(p+dir): continue
							var border:=Rect2i(0,0,T,4) if dir.y else Rect2i(0,0,4,T)
							if dir==D: border.position.y=T-4
							if dir==R: border.position.x=T-4
							t.fill_rect(border,Color("586469"))
					elif theme==4:
						stamp(t,6,Vector2i(40,40),92)
				if p==a.stairs:
					for j in 6:
						t.fill_rect(Rect2i(7+j*3,10+j*10,66-j*6,10),Color("101114"))
						t.fill_rect(Rect2i(7+j*3,10+j*10,66-j*6,3),Color("827a6b").darkened(.10*j))
				elif p==a.key and not taken:
					for yy in range(-11,12):
						for xx in range(-20,21):
							var d := Vector2(xx/1.5,yy/1.2).length()
							if d < 12.0:
								var glow := (1.0-d/12.0)*0.11
								var prior := t.get_pixel(40+xx,43+yy)
								t.set_pixel(40+xx,43+yy,prior.lerp(Color(0.92,0.62,0.20),glow))
					for xx in range(23,58):
						var dx := float(xx-40)/17.5
						var shadow_y := 49.0 + 3.0*sqrt(maxf(0.0,1.0-dx*dx))
						for yy in range(46,54):
							if absf(yy-shadow_y) < 2.0: t.set_pixel(xx,yy,t.get_pixel(xx,yy).darkened(0.42))
					for yy in range(-15,16):
						for xx in range(-24,25):
							var v:=Vector2(xx,yy).rotated(.41)
							var rim:=absf(v.distance_to(Vector2(13,0))-7.0)
							if rim<1.9 or (v.x>=-18 and v.x<7 and absf(v.y)<1.8) or ((absf(v.x+16)<2 or absf(v.x+10)<2) and v.y>=0 and v.y<7):
								t.set_pixel(40+xx,43+yy,Color("101014"))
								t.set_pixel(40+xx,40+yy,Color("d4aa60") if v.y>0 else Color("ffdc93"))
				elif a.hazards.has(p):
					stamp(t,6,Vector2i(40,40),56)
					for j in 3: t.fill_rect(Rect2i(26+j*13,36,3,10),Color("cc6341"))
				elif a.secret.has_point(p) and p==a.secret.get_center(): stamp(t,10,Vector2i(40,40),76)
				if ground.has(p):
					var gid:int=ground[p]
					var mark:=preload("contact.gd").shadow(76,16)
					t.blend_rect(mark,Rect2i(0,0,76,16),Vector2i(2,61))
					stamp(t,gid,Vector2i(40,35),81 if gid==4 else 74)
				if a.doors.has(p):
					var id:=1 if not a.blocked(p) else (13 if a.doors[p]=="locked" else 0)
					decals.append([id,dest+Vector2i(40,34),107])
			elif features.has(p):
				var id:int=features[p]
				var w:=136 if id in [8,13,14] else 85
				decals.append([id,dest+Vector2i(40,34),w])
			if not wall:
				var edges:=[not a.floors.has(p+U),not a.floors.has(p+L),not a.floors.has(p+D),not a.floors.has(p+R)]
				var token:=[absi(hash(p))%16,edges]
				var plain:bool=not ground.has(p) and not a.doors.has(p) and not crossing.has(p) and not arena.has_point(p) and not a.hazards.has(p) and p!=a.key and p!=a.stairs and not a.secret.has_point(p)
				if plain and shaded.has(token):
					t=shaded[token].duplicate()
				elif edges.has(true):
					for yy in T:
						for xx in T:
							var edge_dist:=minf(minf(yy if edges[0] else T,xx if edges[1] else T),minf(T-yy if edges[2] else T,T-xx if edges[3] else T))
							if edge_dist<30:
								var fac:=.57+.43*edge_dist/30.0
								t.set_pixel(xx,yy,t.get_pixel(xx,yy)*Color(fac,fac,fac))
					if plain: shaded[token]=t.duplicate()
			else:
				t.fill_rect(Rect2i(0,0,T,4),Color("373b3e"))
				if a.floors.has(p+D):
					t.fill_rect(Rect2i(0,74,T,6),Color("101216"))
					t.fill_rect(Rect2i(0,72,T,2),Color("484441"))
			out.blit_rect(t,Rect2i(0,0,T,T),dest)
	for a1 in decals: stamp(out,a1[0],a1[1],a1[2])
	for p:Vector2i in lights:
		if not bounds.has_point(p) or (not reveal and not a.visible.has(p)): continue
		var mid:=(p-origin)*T+Vector2i(50,30)
		for y in range(maxi(0,mid.y-154),mini(span.y*T,mid.y+154)):
			for x in range(maxi(0,mid.x-154),mini(span.x*T,mid.x+154)):
				var q:=origin+Vector2i(x/T,y/T)
				if q!=p and (not a.floors.has(q) or (not reveal and not a.visible.has(q)) or not a.clear_ray(p,q)): continue
				var f:=maxf(0,1-Vector2i(x,y).distance_to(mid)/154)
				out.set_pixel(x,y,out.get_pixel(x,y)+Color(.63,.32,.08,0)*f*f)
	if show_boss and arena.has_area():
		stamp(out,15,(arena.get_center()-origin)*T+Vector2i(40,-40),240)
	return out
