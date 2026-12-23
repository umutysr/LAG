extends RefCounted
const BASE=["475563","355747","59404a","456078","584e46","423d59"]
var tile:Image
var rng:=RandomNumberGenerator.new()
func box(x,y,w,h,c):
	tile.fill_rect(Rect2i(x,y,w,h),Color(c) if c is String else c)

func make(b:int,id:int)->Image:
	rng.seed=9917+b*300+id
	tile=Image.create(32,32,false,Image.FORMAT_RGBA8)
	var c:=Color(BASE[b])
	var dark:=c.darkened(.6)
	if id<=7:
		tile.fill(dark)
		var fog:=c.darkened(.09+min(id,4)*.018)
		box(1,1,31,31,fog.darkened(.23))
		box(1,1,30,29,fog)
		box(2,1,27,1,fog.lightened(.09))
		box(1,2,1,25,fog.lightened(.045))
		for i in 31:
			box(rng.randi_range(2,26),rng.randi_range(2,28),rng.randi_range(1,4),rng.randi_range(1,2),fog.lightened(rng.randf_range(-.1,.06)))
		if id==3 or id==6:
			for i in 11:
				box(10+i/2+int(sin(i*.8)*2),i+1,2,1,dark)
		if id>=5:
			for i in 28:
				box(rng.randi_range(0,12),rng.randi_range(0,8),3,2,["34473b","4b6446","789049"][i%3])
	elif id==8:
		tile.fill("121620")
		for y in 3:
			for x in 3:
				var left:=x*16-y%2*8
				var col:=c.darkened(rng.randf_range(.05,.29))
				box(left,y*10,15,9,col.darkened(.3))
				box(left+1,y*10,14,7,col)
				box(left+1,y*10,13,1,col.lightened(.18))
				box(left+2,y*10+2,3,1,col.lightened(.06))
		box(0,0,32,2,"9b9b86")
	elif id==9 or id==10:
		box(1,2,30,30,"1f171c")
		for i in 5:
			box(4+i*5,5,4,27,"885033")
			box(4+i*5,5,1,27,"b87842")
		for y in [7,24]:
			box(2,y,28,4,"2a2630")
			for x in [5,24]: box(x,y+1,2,2,"b9a88a")
		box(19,15,6,5,"f3ba55")
		if id==10: box(9,13,11,10,"ffbf48")
	elif id==11:
		for i in 5:
			box(2+i,6+i*5,28-2*i,5,"1a1e2a")
			box(2+i,6+i*5,28-2*i,2,"b6ad99")
	elif id==12:
		box(5,15,18,3,"ffce5b")
		box(5,17,3,5,"d78836")
		box(10,17,3,4,"ffce5b")
		box(19,11,10,11,"ffdf7e")
		box(22,14,4,5,"413638")
	elif id==13:
		for i in 3:
			for j in 9: box(5+i*8+j/2,23-j,9-j,1,"df8261")
	elif id==14:
		box(10,10,12,16,"492e24")
		box(8,9,16,4,"d89459")
		box(12,15,3,8,"b86a43")
	elif id==15:
		box(13,12,6,17,"33242a")
		box(10,9,12,8,"ff7031")
		box(12,6,8,9,"ffc24e")
		box(14,3,4,10,"fff2ab")
	elif id==16:
		box(6,25,21,5,"13121b")
		box(9,15,14,12,"671e35")
		box(7,21,6,6,"bb3444")
		box(8,6,16,11,"c53643")
		box(11,3,10,4,"f35b49")
		box(10,9,12,7,"281b2a")
		box(12,11,2,2,"ffebcc")
		box(18,11,2,2,"ffebcc")
		box(10,17,12,2,"ffbe59")
		box(22,14,2,11,"f8e2b1")
	elif id==17:
		box(5,9,22,17,"583623")
		box(6,10,20,5,"bc7336")
		box(5,15,22,2,"ffd260")
		box(14,15,4,5,"ffed96")
	return tile
