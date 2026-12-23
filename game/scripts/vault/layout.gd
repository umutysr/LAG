extends RefCounted

const VERSION = 3
const DIR = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const THEMES = ["Mahzen","Orman","Katedral","Mezarlık","Şehir","Uçurum"]
var rooms: Array[Rect2i] = []
var corridors: Array[Dictionary] = []
var floors := {}
var doors := {}
var seen := {}
var visible := {}
var hazards: Array[Vector2i] = []
var kinds := []
var size: Vector2i
var start: Vector2i
var stairs: Vector2i
var exit_index: int
var depth: int
var key: Vector2i
var secret: Rect2i
var rng := RandomNumberGenerator.new()
var floor_seed: int
var biome: int

static func seed_for(run:int, n:int)->int:
	var stream := RandomNumberGenerator.new()
	stream.seed = hash("LAG_FLOOR:%d:%d" % [run,n])
	return stream.randi()

func stream(label:String)->RandomNumberGenerator:
	var s := RandomNumberGenerator.new()
	s.seed = hash("vault2/%s/%s" % [floor_seed,label])
	return s

# One instance per floor. Use existing floor_seed directly.
func build(value:int, n:int):
	assert(n>=1 and n<=35)
	rooms.clear()
	corridors.clear()
	floors.clear()
	hazards.clear()
	doors.clear()
	seen.clear()
	visible.clear()
	kinds.clear()
	secret=Rect2i()
	depth=n
	biome=mini(5,floori((n-1)/5.0))
	floor_seed=value
	rng=stream("layout")
	var side:=43+biome*4
	size=Vector2i(side+rng.randi_range(0,8),side+rng.randi_range(0,8))
	var target:=rng.randi_range(10+biome,15+biome*2)
	var parts:Array[Rect2i]=[Rect2i(Vector2i.ONE,size-Vector2i.ONE*2)]
	while parts.size()<target:
		var best:=-1
		var score:=0.0
		for i in parts.size():
			var dim:=parts[i].size
			if maxi(dim.x,dim.y)<16: continue
			var weight:=parts[i].get_area()*rng.randf_range(.65,1.35)
			if weight>score:
				score=weight
				best=i
		if best<0: break
		var a:Rect2i=parts.pop_at(best)
		var axis:=0 if a.size.x>=a.size.y else 1
		if mini(a.size.x,a.size.y)>=16 and rng.randf()<.28: axis=1-axis
		var b:=a
		a.size[axis]=rng.randi_range(8,a.size[axis]-8)
		b.position[axis]+=a.size[axis]
		b.size[axis]-=a.size[axis]
		parts.append(a)
		parts.append(b)
	var spawn:=rng.randi_range(0,parts.size()-1)
	parts.push_front(parts.pop_at(spawn))
	var largest:=1
	for i in range(1,parts.size()):
		if parts[i].get_area()>parts[largest].get_area(): largest=i
	for i in parts.size():
		var p:=parts[i]
		var box:=p
		for axis in 2:
			var cap:=mini(p.size[axis]-2,8 if i==0 else 12)
			box.size[axis]=cap if i==largest and n%5==0 else rng.randi_range(5,cap)
			box.position[axis]+=rng.randi_range(1,p.size[axis]-box.size[axis]-1)
		rooms.append(box)
		kinds.append("ordinary")
		carve(box)
	if n%5==0:
		var arena:Rect2i=rooms[largest]
		var arena_size:=Vector2i(maxi(11,arena.size.x),maxi(11,arena.size.y))
		var arena_origin:=arena.get_center()-arena_size/2
		arena_origin.x=clampi(arena_origin.x,1,size.x-arena_size.x-1)
		arena_origin.y=clampi(arena_origin.y,1,size.y-arena_size.y-1)
		arena=Rect2i(arena_origin,arena_size)
		rooms[largest]=arena
		carve(arena)
	# Randomized Prim with extra edges. Prefer short, local connections.
	var linked:={0:true}
	var edges:={}
	while linked.size()<rooms.size():
		var best:=INF
		var pick:=Vector2i.ZERO
		for i:int in linked:
			for j in rooms.size():
				if linked.has(j): continue
				var cost:=rooms[i].get_center().distance_squared_to(rooms[j].get_center())*rng.randf_range(.78,1.22)
				if cost<best:
					best=cost
					pick=Vector2i(i,j)
		connect_rooms(pick.x,pick.y)
		linked[pick.y]=true
		edges[Vector2i(mini(pick.x,pick.y),maxi(pick.x,pick.y))]=true
	var extra:=rng.randi_range(2,4)
	for attempt in 120:
		var i:=rng.randi_range(0,rooms.size()-1)
		var j:=rng.randi_range(0,rooms.size()-1)
		if i>=j or edges.has(Vector2i(i,j)): continue
		if rooms[i].get_center().distance_to(rooms[j].get_center())>23: continue
		var old:=floors.size()
		connect_rooms(i,j)
		edges[Vector2i(i,j)]=true
		if floors.size()-old>=2: extra-=1
		if extra==0: break
	start=rooms[0].get_center()
	var dist:=distances(start)
	var far:=0
	exit_index=1
	for i in range(1,rooms.size()):
		var hops:int=dist[rooms[i].get_center()]
		var score:=hops
		if n%5==0: score+=mini(rooms[i].size.x,rooms[i].size.y)*4
		if score>far:
			far=score
			exit_index=i
	if n%5==0: exit_index=largest
	stairs=rooms[exit_index].get_center()
	kinds[0]="start"
	kinds[exit_index]="boss" if n%5==0 else "exit"
	var decor:=stream("rooms")
	for i in range(1,rooms.size()):
		if i!=exit_index: kinds[i]=["ordinary","tomb","guard","cistern","supply","ordinary"][decor.randi_range(0,5)]
	key=rooms[0].position+Vector2i.ONE
	_normalize_gates()
	add_secret()
	var trap_rng:=stream("traps")
	for i in range(1,rooms.size()):
		if i==exit_index or trap_rng.randf()>.58: continue
		var r:=rooms[i]
		var t:=r.position+Vector2i(trap_rng.randi_range(1,r.size.x-2),trap_rng.randi_range(1,r.size.y-2))
		if t!=r.get_center(): hazards.append(t)
	return self

func carve(rect:Rect2i):
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x): floors[Vector2i(x,y)]=true

func connect_rooms(i:int,j:int):
	var p:=rooms[i].get_center()
	var goal:=rooms[j].get_center()
	var axis:=rng.randi_range(0,1)
	var bend:=p
	bend[axis]=goal[axis]
	var path:Array[Vector2i]=[p]
	for dest:Vector2i in [bend,goal]:
		while p!=dest:
			p+=(dest-p).sign()
			if not floors.has(p) and rooms[i].grow(1).has_point(p) and rng.randf()<.60: doors[p]="closed"
			floors[p]=true
			path.append(p)
	corridors.append({"from":i,"to":j,"path":path,"width":1})

# Carve a leaf vault with exactly one approach, never on the required route.
func add_secret():
	var s:=stream("secret")
	var choices:=floors.keys()
	var offset:=s.randi_range(0,choices.size()-1)
	for i in choices.size():
		var p:Vector2i=choices[(i+offset)%choices.size()]
		if doors.has(p) or rooms[0].has_point(p): continue
		for d:Vector2i in DIR:
			var box:=Rect2i(p+d*3-Vector2i.ONE,Vector2i(3,3))
			if not Rect2i(Vector2i.ZERO,size).encloses(box.grow(1)): continue
			var ok:=true
			for y in range(box.position.y-1,box.end.y+1):
				for x in range(box.position.x-1,box.end.x+1):
					if floors.has(Vector2i(x,y)): ok=false
			if not ok: continue
			secret=box
			carve(box)
			floors[p+d]=true
			doors[p+d]="hidden"
			return

func distances(origin:Vector2i,avoid:= {})->Dictionary:
	var q:Array[Vector2i]=[origin]
	var dist:={origin:0}
	var i:=0
	while i<q.size():
		var p:=q[i]
		i+=1
		for d:Vector2i in DIR:
			var t:=p+d
			if floors.has(t) and not dist.has(t) and not avoid.has(t):
				dist[t]=dist[p]+1
				q.append(t)
	return dist

func blocked(p:Vector2i)->bool:
	return not floors.has(p) or doors.get(p,"open")!="open"

func interact(p:Vector2i,t:Vector2i,has_key:bool)->String:
	if abs(p.x-t.x)+abs(p.y-t.y)!=1: return "invalid"
	match doors.get(t,""):
		"hidden": doors[t]="locked"
		"locked":
			if not has_key: return "need_key"
			doors[t]="open"
		"closed": doors[t]="open"
		_: return "invalid"
	return doors[t]

func clear_ray(p:Vector2i,t:Vector2i)->bool:
	var gap:=(t-p).abs()
	var step:=(t-p).sign()
	var err:=gap.x-gap.y
	while p!=t:
		var e:=2*err
		if e > -gap.y and e < gap.x:
			if blocked(p+Vector2i(step.x,0)) or blocked(p+Vector2i(0,step.y)): return false
		if e > -gap.y:
			err-=gap.y
			p.x+=step.x
		if e < gap.x:
			err+=gap.x
			p.y+=step.y
		if p!=t and blocked(p): return false
	return true

func observe(p:Vector2i,radius:=7):
	visible.clear()
	for x in range(-radius,radius+1):
		for y in range(-radius,radius+1):
			var t:=p+Vector2i(x,y)
			if x*x+y*y<=radius*radius and clear_ray(p,t):
				visible[t]=true
				seen[t]=true

	# Show adjacent wall faces without revealing anything behind them.
	for cell:Vector2i in visible.keys():
		if blocked(cell): continue
		for d:Vector2i in DIR:
			if not floors.has(cell+d):
				visible[cell+d]=true
				seen[cell+d]=true

func save_state()->Dictionary:
	var data:={"version":VERSION,"seed":floor_seed,"depth":depth,"doors":[],"seen":[]}
	for p:Vector2i in doors: data.doors.append([p.x,p.y,doors[p]])
	for p:Vector2i in seen: data.seen.append([p.x,p.y])
	return data

func restore(data:Dictionary)->bool:
	if int(data.get("version",-1))!=VERSION: return false
	build(int(data.seed),int(data.depth))
	for a in data.doors: doors[Vector2i(int(a[0]),int(a[1]))]=a[2]
	for a in data.seen: seen[Vector2i(int(a[0]),int(a[1]))]=true
	return true

func axis_at(t:Vector2i)->Vector2i:
	for d:Vector2i in [Vector2i.DOWN,Vector2i.RIGHT]:
		var side:=Vector2i(d.y,d.x)
		if floors.has(t+d) and floors.has(t-d) and not floors.has(t+side) and not floors.has(t-side): return d
	return Vector2i.ZERO

func _normalize_gates():
	# Only close redundant corridor cells. Never cut a room, junction or required route.
	var protected:={}
	for t:Vector2i in doors:
		for d:Vector2i in [Vector2i.DOWN,Vector2i.RIGHT]:
			if floors.has(t+d) and floors.has(t-d):
				protected[t+d]=true
				protected[t-d]=true
	for t:Vector2i in doors.keys():
		if axis_at(t)!=Vector2i.ZERO: continue
		for d:Vector2i in [Vector2i.DOWN,Vector2i.RIGHT]:
			if not floors.has(t+d) or not floors.has(t-d): continue
			var side:=Vector2i(d.y,d.x)
			var gaps:=[]
			for q:Vector2i in [t+side,t-side]:
				if floors.has(q): gaps.append(q)
			if gaps.size()!=1: continue
			var gap:Vector2i=gaps[0]
			if doors.has(gap) or protected.has(gap) or floors.has(gap+gap-t): continue
			if rooms.any(func(rect:Rect2i):return rect.has_point(gap)): continue
			if distances(start,{gap:true}).size()!=floors.size()-1: continue
			floors.erase(gap)
			for edge in corridors:
				var route:Array=edge.path
				if not route.has(gap): continue
				var k:=route.find(gap)
				var via:Array[Vector2i]=[]
				if route[k-1]!=t: via.append(route[k-1]+t-gap)
				via.append(t)
				if route[k+1]!=t: via.append(route[k+1]+t-gap)
				route.remove_at(k)
				for j in via.size(): route.insert(k+j,via[j])
			break
		if axis_at(t)==Vector2i.ZERO: doors.erase(t)
	for t:Vector2i in doors.keys():
		for d:Vector2i in DIR:
			if doors.has(t+d): doors.erase(t+d)
