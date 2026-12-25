extends Node3D

const Data=preload("res://campaign.gd")
const EXIT=Vector3(0,0,-15)
const SPAWN=Vector3(0,0,13)
const SHOOT_SOUNDS=["shot","boom","rivet","heat"]
var art=preload("res://art.gd").new()
var echo=preload("res://echo.gd").new()
var sfx=preload("res://effects.gd").new()
var hud=preload("res://hud.gd").new()
var state="menu"
var unlocked=0
var selected=0
var stage=0
var completed=false
var testing=false
var sensitivity=0.0027
var sector={}
var arena:Node3D
var player:CharacterBody3D
var rig={}
var camera:Camera3D
var grid:AStarGrid2D
var enemies=[]
var markers=[]
var panels=[]
var outlets=[]
var gate
# Only in sectors with a teleporter.
var tele=null
var tele_model={}
var dynamite=null
var has_dynamite=false
var barrels=[]
var panel_no=0
var health=100
var yaw=0.0
var pitch=-0.12
var shoulder=1
var weapon=0
var ammo=[12,5,6,30]
var reload=0.0
var cooldown=0.0
var dash=0.0
var dash_wait=0.0
var dash_dir=Vector3.ZERO
var immune=0.0
var hurt=0.0
var kick=0.0
var hit=0.0
var timer=0.0
var aim=false
var caption=""
var caption_left=0.0
var kills=0
var targeted=false
var save_path="user://salt_progress.cfg"

func _ready():
	add_child(sfx)
	var overlay=CanvasLayer.new()
	add_child(overlay)
	hud.game=self
	overlay.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not testing: read_progress()
	set_mode("menu")

func read_progress():
	var c=ConfigFile.new()
	if c.load(save_path)==OK:
		unlocked=clampi(int(c.get_value("campaign","chapter",0)),0,5)
		completed=bool(c.get_value("campaign","finished",false))
		sensitivity=clampf(float(c.get_value("input","mouse",0.0027)),0.0008,0.006)
	selected=unlocked

func save_progress():
	if testing and save_path=="user://salt_progress.cfg": return
	var c=ConfigFile.new()
	c.set_value("campaign","chapter",unlocked)
	c.set_value("campaign","finished",completed)
	c.set_value("input","mouse",sensitivity)
	if c.save(save_path)!=OK: push_warning("Could not write chapter progress")

func set_mode(next):
	state=next
	if is_instance_valid(arena): arena.visible=state in ["play","pause","dead"]
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if state=="play" and not testing else Input.MOUSE_MODE_VISIBLE
	hud.queue_redraw()

func _notification(what):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and state=="play" and not testing: set_mode("pause")

func _input(event):
	if event is InputEventMouseMotion and state=="play":
		var rate=sensitivity*(0.65 if aim else 1.0)
		yaw-=event.relative.x*rate
		pitch=clampf(pitch-event.relative.y*rate,-1.02,0.82)
	if event is InputEventMouseButton and event.pressed:
		if state!="play" and event.button_index==MOUSE_BUTTON_LEFT:
			hud.clicked(event.position)
		elif state=="play" and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			select_gun(posmod(weapon+(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1),mini(stage+1,4)))
	if not event is InputEventKey or not event.pressed or event.echo: return
	var k=event.keycode
	if k in [KEY_ENTER,KEY_KP_ENTER] or (k==KEY_SPACE and state!="play"):
		confirm()
		return
	if k==KEY_F11:
		var win=get_window()
		win.mode=Window.MODE_FULLSCREEN if win.mode==Window.MODE_WINDOWED else Window.MODE_WINDOWED
		return
	if k==KEY_ESCAPE:
		match state:
			"play": set_mode("pause")
			"pause": set_mode("play")
			"menu": get_tree().quit()
			_: set_mode("menu")
		return
	if state=="menu":
		if k in [KEY_A,KEY_LEFT]: cycle(-1)
		if k in [KEY_D,KEY_RIGHT]: cycle(1)
		if k==KEY_N: selected=0; confirm()
	elif state=="pause":
		if k==KEY_M: set_mode("menu")
		if k==KEY_R: start_stage(stage)
		if k in [KEY_LEFT,KEY_RIGHT]:
			sensitivity=clampf(sensitivity+(0.0003 if k==KEY_RIGHT else -0.0003),0.0008,0.006)
			save_progress()
	elif state=="play":
		match k:
			KEY_R: begin_reload()
			KEY_Q: shoulder=-shoulder
			KEY_G: knock()
			KEY_E: use()
			KEY_SPACE: evade()
			KEY_1,KEY_2,KEY_3,KEY_4: select_gun(k-KEY_1)

func cycle(dir):
	selected=posmod(selected+dir,unlocked+1)
	sfx.play("click")

func confirm():
	match state:
		"menu": set_mode("brief")
		"brief": start_stage(selected)
		"pause": set_mode("play")
		"dead": start_stage(stage)
		"ending": set_mode("credits")
		"credits": selected=0; set_mode("menu")

func tell(line,seconds=2.5):
	caption=line
	caption_left=seconds

func start_stage(index):
	if is_instance_valid(arena): arena.free()
	stage=index
	selected=stage
	sector=Data.SECTORS[index]
	kills=0
	panel_no=0
	enemies.clear()
	markers.clear()
	panels.clear()
	outlets.clear()
	echo.reset()
	arena=Node3D.new()
	add_child(arena)
	gate=art.build(arena,stage,sector)
	gate.hide()
	make_grid()
	for p in sector.panels:
		panels.append(art.terminal(arena,Vector3(p[0],0,p[1])))
	for p in sector.get("outlets",[[-10.8,0],[10.8,0]]):
		outlets.append(art.outlet(arena,Vector3(p[0],0,p[1])))
	setup_teleporter()
	player=body_at(SPAWN,0.34,1.91,2)
	rig=art.human(player)
	if stage==0: art.flashlight(rig.arms)
	camera=Camera3D.new()
	arena.add_child(camera)
	camera.current=true
	camera.near=0.055
	camera.far=90
	yaw=0.0
	pitch=-0.12
	shoulder=1
	health=100
	ammo=[12,5,6,30]
	weapon=mini(3,stage) if stage<=3 else 1
	timer=0.0
	kick=0.0
	hit=0.0
	hurt=0.0
	immune=0.0
	dash=0.0
	dash_wait=0.0
	cooldown=0.0
	reload=0.0
	aim=false
	targeted=false
	select_gun(weapon)
	add_wave(0)
	set_mode("play")
	update_camera(1.0)
	tell(sector.hint,6.5)

func setup_teleporter():
	tele=null
	dynamite=null
	has_dynamite=false
	barrels.clear()
	if not sector.has("teleporter"): return
	tele=preload("res://teleporter.gd").new()
	tele.setup(sector.kinds,9.0,3)
	tele_model=art.teleporter(arena,Vector3(sector.teleporter[0],0,sector.teleporter[1]))
	dynamite=art.dynamite(arena,Vector3(sector.dynamite[0],0,sector.dynamite[1]))
	for b in sector.barrels: barrels.append(art.barrel(arena,Vector3(b[0],0,b[1])))

# What the player must do about the teleporter now. Empty when there is nothing left to do.
func tele_task():
	if tele==null or tele.state=="destroyed": return ""
	if tele.state=="planted": return "run"
	return "plant" if has_dynamite else "find"

func update_teleporter(dt):
	if tele==null: return
	var living=enemies.filter(func(e): return e.from_teleporter).size()
	match tele.tick(dt,living):
		"spawn":
			var e=spawn(tele.next_kind(),tele_model.base.position)
			e.from_teleporter=true
			pulse(tele_model.base.position,1.6,0.4,"5CFF78")
			sfx.play("echo",-10)
		"explode":
			tele_model.live.hide()
			blast(tele_model.base.position)
			if state=="play": tell("Teleporter destroyed.   /   Finish the rest.",3.0)
			check_gate()

# Hurts everything in range that is not behind a wall, including the player.
func blast(pos):
	art.explosion(arena,pos)
	sfx.play("boom",0.0)
	kick=1.0
	for e in enemies.duplicate():
		if open_line(pos,e.b.position): strike(e,tele.blast_damage(pos.distance_to(e.b.position)))
	if open_line(pos,player.position):
		var power=tele.blast_damage(pos.distance_to(player.position))
		if power>0: damage(power)

func open_line(a,b):
	return ray(a+Vector3.UP*1.3,b+Vector3.UP*1.3,1).is_empty()

func body_at(pos,radius,height,layer):
	var b=CharacterBody3D.new()
	b.collision_layer=layer
	b.collision_mask=1|2|4
	b.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
	arena.add_child(b)
	b.position=pos
	var col=CollisionShape3D.new()
	col.shape=CylinderShape3D.new()
	col.shape.radius=radius
	col.shape.height=height
	col.position.y=height/2+0.035
	b.add_child(col)
	return b

func make_grid():
	grid=AStarGrid2D.new()
	grid.region=Rect2i(-11,-15,23,31)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for z in range(-15,16):
		for x in range(-11,12):
			for v in obstacles():
				if absf(x-v[0])<v[2]*0.5+0.97 and absf(z-v[1])<v[3]*0.5+0.97:
					grid.set_point_solid(Vector2i(x,z),true)
					break

# Everything enemies must walk around, as [center x, center z, width, depth].
func obstacles():
	var list=sector.cover+sector.get("walls",[])
	for c in sector.get("crates",[]): list.append([c[0],c[1],1.3,0.8])
	for b in sector.get("barrels",[]): list.append([b[0],b[1],0.56,0.56])
	return list

func grid_point(pos):
	var p=Vector2i(clampi(roundi(pos.x),-11,11),clampi(roundi(pos.z),-15,15))
	if not grid.is_point_solid(p): return p
	var best=p
	var dist=INF
	for i in range(-2,3):
		for j in range(-2,3):
			var q=p+Vector2i(i,j)
			if grid.is_in_boundsv(q) and not grid.is_point_solid(q):
				var d=Vector2(q).distance_to(Vector2(pos.x,pos.z))
				if d<dist:
					dist=d
					best=q
	return best

func add_wave(i):
	for entry in sector.waves[i]: spawn(entry[0],Vector3(entry[1],0,entry[2]))
	if i>0: tell("Signal received.   /   New contacts in the sector.",2.4)

func spawn(kind,pos):
	var stats=Data.SPECIES[kind]
	var scale_factor=stats[4]
	var b=body_at(pos,0.52*scale_factor,1.52*scale_factor,4)
	# Aliens pass through each other, so one standing still cannot plug a corridor.
	b.collision_mask=1|2
	var mount=art.point(b)
	mount.scale=Vector3.ONE*scale_factor
	var skin=art.alien(mount,kind)
	var e={"kind":kind,"b":b,"skin":skin,"hp":stats[1],"hp_max":stats[1],"cd":1.1,
		"lure":0.0,"bait":pos,"stun":0.0,"wind":0.0,"wake":0.40,
		"next":pos,"repath":0.0,"phase":false,"flash":0.0,"from_teleporter":false}
	enemies.append(e)
	b.set_meta("species",kind)
	return e

func objective():
	match tele_task():
		"find": return "Find the dynamite"
		"plant": return "Plant it on the teleporter"
		"run": return "Get clear!     %.1f" % tele.fuse
	if panel_no<panels.size(): return sector.verb+"   %d / %d" % [panel_no,panels.size()]
	if not enemies.is_empty(): return "Clear remaining contacts   /   %02d" % enemies.size()
	return "Return to the surface" if stage==5 else "Reach the north exit"

func target_pos():
	match tele_task():
		"find": return dynamite.position
		"plant","run": return tele_model.base.position
	if panel_no<panels.size(): return panels[panel_no].position
	if not enemies.is_empty():
		var nearest=enemies[0].b.position
		for e in enemies:
			if player.position.distance_to(e.b.position)<player.position.distance_to(nearest): nearest=e.b.position
		return nearest
	return EXIT

func can_use():
	if tele_task()=="run": return false
	if tele_task()!="": return player.position.distance_to(target_pos())<2.25
	return (panel_no<panels.size() or enemies.is_empty()) and player.position.distance_to(target_pos())<2.25

func use():
	if not can_use():
		tell("Follow the diamond. Approach within 2 m and press E.")
		return
	if tele_task()=="find":
		has_dynamite=true
		dynamite.hide()
		sfx.play("switch")
		tell("Dynamite found.   /   Get back to the teleporter.",3.0)
		return
	if tele_task()=="plant":
		tele.plant()
		var charge=art.dynamite(tele_model.live,Vector3(0,0.15,1.1))
		charge.scale=Vector3.ONE*1.3
		sfx.play("alarm")
		tell("Charge set.   /   RUN.",2.5)
		return
	if panel_no<panels.size():
		panels[panel_no].hide()
		panel_no+=1
		health=mini(100,health+25)
		sfx.play("switch")
		add_wave(panel_no)
		if stage==4: tell("Imran   /   %d of 12 aboard. Keep moving." % (panel_no*4))
		if stage==5 and panel_no==3: tell("Shield down. Destroy the Choir Well.")
		check_gate()
	else:
		markers.clear()
		if stage==5:
			completed=true
			set_mode("ending")
		else:
			selected=stage+1
			unlocked=maxi(unlocked,selected)
			set_mode("brief")
		save_progress()

func check_gate():
	if panel_no>=panels.size() and enemies.is_empty() and tele_task()=="":
		gate.show()
		for m in markers: m.obj.queue_free()
		markers.clear()
		sfx.play("switch")
		tell("Channel clear.   /   Use the north exit.")

func _process(_dt):
	hud.queue_redraw()

func _physics_process(dt):
	if state!="play": return
	step(dt)

func step(dt):
	timer+=dt
	hit=maxf(0,hit-dt)
	hurt=maxf(0,hurt-dt)
	kick=maxf(0,kick-5.5*dt)
	immune=maxf(0,immune-dt)
	cooldown=maxf(0,cooldown-dt)
	dash=maxf(0,dash-dt)
	dash_wait=maxf(0,dash_wait-dt)
	caption_left-=dt
	if reload>0:
		reload=maxf(0,reload-dt)
		if reload==0:
			ammo[weapon]=Data.GUNS[weapon][1]
			sfx.play("click")
	aim=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	move_player(dt)
	update_camera(dt)
	if echo.tick(dt): emit_echo()
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): fire()
	update_teleporter(dt)
	for e in enemies.duplicate():
		if state!="play": return
		think(e,dt)
	for m in markers.duplicate():
		m.left-=dt
		if m.attack:
			m.obj.visible=fmod(m.left,0.16)<0.126
		if m.left<=0:
			if m.attack and player.position.distance_to(m.obj.position)<m.radius: damage(m.power)
			m.obj.queue_free()
			markers.erase(m)

func input_direction():
	var v=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	return v.normalized().rotated(Vector3.UP,yaw)

func evade():
	if dash_wait>0: return
	dash_dir=input_direction()
	if dash_dir.length()<0.1: dash_dir=Vector3.BACK.rotated(Vector3.UP,yaw)
	dash=0.205
	dash_wait=1.2
	immune=maxf(immune,0.28)
	sfx.play("click")

func move_player(dt):
	var d=input_direction()
	var speed=2.75 if aim else (6.6 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.35)
	player.velocity=dash_dir*11.0 if dash>0 else d*speed
	player.move_and_slide()
	player.position.y=0
	player.rotation.y=yaw
	rig.arms.rotation.x=pitch
	rig.bend.pitch=pitch+kick*0.18-(0.58 if reload>0 else 0.0)
	animate_player()

# Pick the soldier's clip from how the player is moving relative to where they face.
func animate_player():
	var speed=player.velocity.length()
	var local=player.velocity.rotated(Vector3.UP,-yaw)
	var clip="Idle_Gun_Pointing"
	if speed>0.3:
		if absf(local.x)>absf(local.z): clip="Run_Right" if local.x>0 else "Run_Left"
		elif local.z>0: clip="Run_Back"
		else: clip="Run_Shoot"
	art.animate(rig.anim,art.SOLDIER+clip,clampf(speed/4.35,0.55,1.6) if speed>0.3 else 1.0)

func ray(a,b,mask):
	var query=PhysicsRayQueryParameters3D.create(a,b,mask)
	query.hit_from_inside=true
	return get_world_3d().direct_space_state.intersect_ray(query)

func update_camera(dt):
	var basis_view=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch+kick*0.031)
	var anchor=player.position+Vector3.UP*1.56
	var end=anchor+basis_view*Vector3(shoulder*(0.56 if aim else 0.70),0.16,1.64 if aim else 2.62)
	var block=ray(anchor,end,1)
	if not block.is_empty(): end=block.position+block.normal*0.19
	camera.position=end
	camera.basis=basis_view
	camera.fov=lerpf(camera.fov,44.0 if aim else 61.0,minf(1,dt*14.0))
	rig.model.visible=end.distance_to(anchor)>0.89
	var sight=ray(camera.position,camera.position-camera.basis.z*55,5)
	targeted=not sight.is_empty() and sight.collider.has_meta("species")

func select_gun(n):
	if n<0 or n>mini(stage,3): return
	if n!=weapon:
		reload=0.0
		cooldown=maxf(0.15,cooldown)
	weapon=n
	for i in range(rig.guns.size()): rig.guns[i].visible=i==n
	sfx.play("click")

func begin_reload():
	if reload==0 and ammo[weapon]<Data.GUNS[weapon][1]:
		reload=Data.GUNS[weapon][5]
		sfx.play("click")

func fire():
	if reload>0 or cooldown>0 or dash>0: return
	if ammo[weapon]<=0:
		begin_reload()
		return
	var stats=Data.GUNS[weapon]
	ammo[weapon]-=1
	cooldown=stats[2]
	var eye=camera.position
	var to=eye-camera.basis.z*60
	var pick=ray(eye,to,5)
	if not pick.is_empty(): to=pick.position
	var start=player.position+Vector3.UP*1.42
	var barrel=start+player.basis*Vector3(0.29,0,-0.64)
	var blocked=ray(start,barrel,5)
	var direct=start.direction_to(to)
	var result=blocked if not blocked.is_empty() else ray(start,start+direct*minf(stats[4],start.distance_to(to)+0.1),5)
	var impact=start+direct*minf(stats[4],start.distance_to(to))
	if not result.is_empty():
		impact=result.position
		if result.collider in barrels:
			barrels.erase(result.collider)
			var at=result.collider.position
			result.collider.free()
			blast(Vector3(at.x,0,at.z))
			result={"collider":null}
		for e in enemies:
			if e.b==result.collider:
				var distance=start.distance_to(impact)
				var power=stats[3]
				if weapon==1: power=int(power*clampf(1.3-distance*0.062,0.25,1.12))
				if weapon==3 and e.kind==2: power*=2
				strike(e,power)
				break
	trace_line(barrel if blocked.is_empty() else start,impact)
	sfx.play(SHOOT_SOUNDS[weapon],-10 if weapon==3 else -5)
	kick=[0.43,1.0,0.77,0.19][weapon]
	echo.arm(SHOOT_SOUNDS[weapon])

func strike(e,power):
	if e.kind==5 and panel_no<panels.size():
		tell("Shielded   /   Cut all three amber feeds.",1.2)
		return
	e.hp-=power
	hit=0.14
	e.flash=0.10
	if weapon==2 and e.kind<4: e.stun=0.75
	if e.hp<=0:
		pulse(e.b.position,1.3,0.23,art.GOLD)
		enemies.erase(e)
		e.b.queue_free()
		kills+=1
		sfx.play("break")
		check_gate()
	elif e.kind>=4 and e.hp<=e.hp_max/2 and not e.phase:
		e.phase=true
		spawn(0,Vector3(-9,0,10))
		spawn(0,Vector3(9,0,10))
		tell("More Crawlers behind you. Watch the flanks.",2.0)

func trace_line(a,b):
	if a.distance_to(b)<0.05: return
	var line=art.box(arena,0,0,0,0.019,0.019,a.distance_to(b),art.GOLD if weapon!=3 else art.ICE,true)
	line.position=(a+b)/2
	line.look_at(b,Vector3.RIGHT if absf(a.direction_to(b).y)>0.98 else Vector3.UP)
	markers.append({"obj":line,"left":0.055,"attack":false})

func pulse(pos,radius,duration,c,power=0):
	var obj=art.part(arena,pos+Vector3.UP*0.055,Vector3(radius*2,1,radius*2),c,"ring",true)
	markers.append({"obj":obj,"left":duration,"radius":radius,"power":power,"attack":power>0})

func knock():
	if echo.arm("knock"):
		sfx.play("knock")
		tell("Knock sent. Watch the blue outlet.",1.7)
	else: tell("A replay is already on its way.",0.9)

func emit_echo():
	var loc=outlets[echo.side].position
	pulse(loc,2.3,0.68,art.ICE)
	sfx.play(echo.sound,-12)
	sfx.play("echo",-6)
	for e in enemies:
		if e.kind==4:
			e.stun=1.15
			e.wind=0.0
			e.skin.warn.hide()
		if e.kind<3 and player.position.distance_to(e.b.position)>3.4:
			e.lure=1.75
			e.bait=loc
			e.repath=0.0
	echo.side=1-echo.side

func damage(power):
	if immune>0 or state!="play": return
	health=maxi(0,health-power)
	hurt=0.42
	immune=0.82
	sfx.play("hurt")
	if health==0: set_mode("dead")

# A sideways nudge away from aliens that are too close, so groups do not merge into one.
func push_apart(e):
	var push=Vector3.ZERO
	for other in enemies:
		var gap=e.b.position-other.b.position
		var distance=gap.length()
		if other!=e and distance<1.1 and distance>0.01: push+=gap/distance*(1.1-distance)*0.7
	return push

func think(e,dt):
	var b=e.b
	var kind=e.kind
	var info=Data.SPECIES[kind]
	var pos=b.position
	var distance=pos.distance_to(player.position)
	e.cd-=dt
	e.stun-=dt
	e.lure-=dt
	e.wake-=dt
	e.repath-=dt
	e.flash-=dt
	var skin=e.skin
	# Rear back while winding up an attack, flinch when hit.
	var lean=0.32 if e.wind>0 else (0.18 if e.flash>0 else 0.0)
	skin.model.rotation.x=lerpf(skin.model.rotation.x,lean,minf(1.0,dt*12))
	if e.wind<=0: art.animate(skin.anim,"Walk",0.2)
	if e.stun>0 or e.wake>0: return
	if e.wind>0:
		e.wind-=dt
		if e.wind<=0:
			skin.warn.hide()
			if distance<2.12*info[4] and ray(pos+Vector3.UP,player.position+Vector3.UP,1).is_empty(): damage(info[3])
			e.cd=1.1
		return
	var is_lured=e.lure>0 and distance>3.4
	var goal=e.bait if is_lured else player.position
	var visible=ray(pos+Vector3.UP,goal+Vector3.UP,1).is_empty()
	var ranged=kind in [1,3,5]
	if ranged and not is_lured and e.cd<=0 and (kind in [3,5] or (distance<15 and visible)):
		var r=2.45 if kind==5 else 1.76
		pulse(player.position,r,0.98 if kind==5 else 1.14,art.RED,info[3])
		sfx.play("alarm",-14)
		e.cd=(2.3 if not e.phase else 1.62) if kind==5 else 3.4
		return
	if kind in [3,5]: return
	if distance<1.68*info[4] and visible:
		if e.cd<=0:
			e.wind=0.49 if kind==0 else 0.72
			skin.warn.show()
			if skin.anim.has_animation("Attack"): art.animate(skin.anim,"Attack",1.0)
			sfx.play("alarm",-13)
		return
	if kind==1 and visible and not is_lured and distance<8.0: return
	if pos.distance_to(goal)<0.64: return
	if e.repath<=0 or pos.distance_to(e.next)<0.38:
		e.repath=0.24
		var path=grid.get_id_path(grid_point(pos),grid_point(goal))
		if (visible and pos.distance_to(goal)<3.5) or path.size()<2:
			e.next=goal
		else:
			e.next=Vector3(path[1].x,0,path[1].y)
	var dir=pos.direction_to(e.next)
	dir.y=0
	if dir.length_squared()<0.001: return
	b.rotation.y=lerp_angle(b.rotation.y,atan2(-dir.x,-dir.z),minf(1.0,dt*10))
	b.velocity=(dir.normalized()+push_apart(e)).limit_length(1.0)*info[2]*(1.58 if e.phase or is_lured else 1.0)
	b.move_and_slide()
	b.position.y=0
	art.animate(skin.anim,"Walk",b.velocity.length()*0.55/info[4])
