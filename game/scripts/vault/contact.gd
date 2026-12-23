extends RefCounted
static func shadow(width:int,height:int)->Image:
	var out:=Image.create(width,height,false,Image.FORMAT_RGBA8)
	for y in height:
		for x in width:
			var q:=Vector2(2.0*x/width-1.0,2.0*y/height-1.0)
			var a:=pow(maxf(0.0,1.0-q.length_squared()),1.55)
			out.set_pixel(x,y,Color(.016,.012,.023,.88*a))
	return out
static func tone(p:Vector2,lights:Array)->Color:
	var power:=0.0
	for point in lights:
		power=maxf(power,clampf(1.0-p.distance_to(Vector2(point)+Vector2(.66,.4))/4.8,0,1))
	return Color(.71+.35*power,.74+.19*power,.81+.015*power)
static func finish_frame(out:Image,pose:Image,foot:Vector2i,cell:Vector2,lights:Array):
	var mark:=shadow(76,25)
	out.blend_rect(mark,Rect2i(0,0,76,25),foot-Vector2i(38,13))
	var body:Image=pose.duplicate()
	body.adjust_bcs(1,1,.65)
	var tint:=tone(cell,lights)
	for y in body.get_height():
		for x in body.get_width():
			var c:=body.get_pixel(x,y)
			if c.a>0: body.set_pixel(x,y,c*tint)
	out.blend_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),foot-Vector2i(58,111))
