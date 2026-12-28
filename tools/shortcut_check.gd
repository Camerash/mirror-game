extends SceneTree
## Finds shortcuts in a place with `meet`: can she get to the ring with the
## mirror already in its cut, or with only one bridge before that? A stage that
## says yes is not a puzzle. Upright mirrors at foot height only, eight ways.
## godot --headless --path . -s tools/shortcut_check.gd -- <level> <part 0..3>
## Each part tries two opposite ways; run all four.
const L:=preload("res://core/level_loader.gd")
const M:=preload("res://core/mirror_state.gd")
const Geo:=preload("res://core/world_geometry.gd")
const Graph:=preload("res://core/walk_graph.gd")
func _initialize():
	var a:=OS.get_cmdline_user_args(); var level:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://levels/%s.json"%a[0]))
	var face:=Geo.vector(level.meet).normalized(); var goal:=Geo.vector(level.goal); var spot:=goal-face*0.2; var start:=Geo.vector(level.start)
	var cells:Array[Vector3]=[]
	for x in range(-3,7): for z in range(-6,3): cells.append(Vector3(x,0,z))
	var part:=int(a[1]); var g:=Graph.new(); var ring:Dictionary={}
	var base:Dictionary=level.mirror.duplicate(true); base.enabled=true; base.width=3.0; base.height=3.0
	for off in [-1.0,0.0,1.0]:
		var m:Dictionary=base.duplicate(true); m.pivot=goal; m=M.faced(m,face); m.pivot=goal+Vector3(-face.z,0,face.x)*off; m=M.sync(m)
		g.rebuild(Geo.generate(level,m))
		for c in cells: if not g.route(c,spot).is_empty(): ring[c]=true
	var n:=0; var straight:=0; var two:=0; var hits:=[]
	for k in 8:
		if k%4!=part: continue
		var dir:=Vector3(sin(k*PI/4),0,cos(k*PI/4)); if k%2==0: dir=dir.round()
		for i in range(-8,13): for j in range(-12,7):
			if (k%2==1 and (i%2!=0 or j%2!=0)): continue
			if k%2==0 and ((absf(dir.x)>0.5 and j%2!=0) or (absf(dir.z)>0.5 and i%2!=0)): continue
			var m:Dictionary=base.duplicate(true); m.pivot=Vector3(i*0.5,0,j*0.5); m=M.sync(M.faced(m,dir)); m.pivot=Vector3(i*0.5,0,j*0.5); m=M.sync(m)
			g.rebuild(Geo.generate(level,m)); n+=1
			var hit:=not g.route(start,spot).is_empty()
			for c in ring: if not hit and not g.route(start,c).is_empty(): hit=true
			if hit: two+=1; hits.append([m.pivot,dir])
	print(a[0]," part ",part," places ",n," start in ring world ",ring.has(start)," one bridge is enough: ",two," ",hits.slice(0,6)); quit()
