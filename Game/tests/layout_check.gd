extends SceneTree

const START := Vector2i(0,13)
var failures := 0
var checks := 0
var number := 0
var g
var blocks: Array
var marks := {}

func check(ok: bool, msg: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED sector ", number, " ", msg)

func _initialize():
	call_deferred("run")

func target(label: String, p: Vector2, symbol: String, clearance := 0.5):
	var cell: Vector2i = g.grid_point(Vector3(p.x,0,p.y))
	marks[cell] = symbol
	check(absf(p.x)<=11.7 and absf(p.y)<=15.8 and not g.grid.get_id_path(START,cell).is_empty(), label+" unreachable")
	for b in blocks:
		var offset := (p-Vector2(b[0],b[1])).abs()-Vector2(b[2],b[3])*0.5
		check(offset.max(Vector2.ZERO).length()>=clearance, label+" near "+str(b))

func run():
	g = preload("res://main.gd").new()
	g.testing = true
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	for i in range(6):
		number = i+1
		var s = g.Data.SECTORS[i]
		var required = "title tool accent intro verb hint walls crates barrels lamps outlets medkits ammo panels waves".split(" ")
		required.append_array(["mood","floor","signs"])
		if i==0: required.append("guns")
		if i<4: required.append_array(["teleporter","kinds","dynamite"])
		var before := failures
		for key in required: check(s.has(key),"missing "+key)
		if failures!=before: continue
		if i>0:
			for key in ["air","ambient","lamp"]: check(s.mood.has(key),"missing mood "+key)
			check(not s.has("guns"),"guns")
			for key in ["teleporter","kinds","dynamite"]: check(s.has(key)==(i<4),key)
			for rule in [["lamps",5,8],["barrels",3,6],["crates",3,6],["medkits",3,4],["ammo",4,6],["outlets",2,2]]:
				var count = s[rule[0]].size()
				check(count>=rule[1] and count<=rule[2],rule[0]+" count "+str(count))
		check(s.waves.size()==s.panels.size()+1,"wave count")
		g.start_stage(i)
		blocks = g.obstacles()
		marks.clear()
		target("start",Vector2(START),"S",1.5)
		target("exit",Vector2(0,-15),"X",1.5)
		var blocked := false
		for w in s.walls:
			if absf(w[0])<=w[2]*0.5 and w[1]>=-15 and w[1]<=13: blocked=true
		check(blocked,"open exit sightline")
		for key in ["lamps","signs"]:
			for entry in s.get(key,[]):
				var p := Vector2(entry[-2],entry[-1]) if key=="lamps" else Vector2(entry[1],entry[2])
				for w in s.walls:
					check(absf(p.x-w[0])>w[2]*0.5 or absf(p.y-w[1])>w[3]*0.5,key+str(entry)+" in wall")
		for key in ["panels","medkits","ammo","guns","outlets"]:
			for entry in s.get(key,[]):
				target(key+str(entry),Vector2(entry[-2],entry[-1]),key.left(1))
		for key in ["teleporter","dynamite"]:
			if s.has(key): target(key,Vector2(s[key][0],s[key][1]),key.left(1))
		for n in s.waves.size():
			for alien in s.waves[n]:
				var p := Vector2(alien[1],alien[2])
				var label := "wave %d alien %s" % [n,alien]
				target(label,p,str(alien[0]))
				if n==0: check(p.distance_to(Vector2(START))>=7,label+" near start")
		print(number," ",s.title)
		for z in range(-15,16):
			var row := ""
			for x in range(-11,12):
				var cell := Vector2i(x,z)
				row += marks.get(cell,"#" if g.grid.is_point_solid(cell) else ".")
			print(row)
	print("Layout / ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
