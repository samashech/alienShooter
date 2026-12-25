extends Node3D

const Data=preload("res://campaign.gd")
const EXIT=Vector3(0,0,-15)
const SPAWN=Vector3(0,0,13)
const Teleporter=preload("res://teleporter.gd")
const Reload=preload("res://reload.gd")
const PISTOL=0
const FLAMETHROWER=2
const ROCKET=3
const BLASTER=4
const SHOOT_SOUNDS=["pistol","rifle","","rocket","blaster"]
const SHOOT_VOLUME=[-3,-5,0,-2,-4]
const RECOIL=[0.6,0.4,0.15,1.0,0.8]
var art=preload("res://art.gd").new()
var echo=preload("res://echo.gd").new()
var sfx=preload("res://effects.gd").new()
var hud=preload("res://hud.gd").new()
var menu=preload("res://menu.gd").new()
const Backdrop=preload("res://backdrop.gd")
var backdrop=null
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
# Things to walk over: {"kind": "medkit", "gun" or "ammo", "node", "number"}.
var items=[]
var rockets=[]
var flame_left=0.0
# Metres per second.
const AIM_SPEED=1.9
const RUN_SPEED=3.5
const SPRINT_SPEED=5.4
const ACCELERATION=26.0
var ready_left=0.0
var trigger=false      # a click waiting for the gun to come up
var button_free=true   # false until the click that left a menu is let go
var portal_hum
var stride=0.0
# Where the soldier's feet point, in the world. The chest follows the camera; the feet catch up in steps.
var feet=0.0
var stepping=false
var turned_ago=0.0
var step_left=0.0      # metres until the next footstep sound
var shake=0.0
var beat=0.0           # seconds until the next heartbeat at low health
var noise_wait=6.0     # seconds until something moves in the distance
var camera_offset=Vector3.ZERO
# Oldest first. Old ones are removed so a long fight cannot slow the game down.
var stains=[]
var bodies=[]
const MAX_STAINS=40
const MAX_BODIES=12
const MEDKIT_HEALTH=35
var panel_no=0
var health=100
var yaw=0.0
var pitch=-0.12
var shoulder=1
var weapon=0
# One entry per gun in campaign.gd.
var ammo=[]
var reserve=[]
var owned=[]
var reload=0.0         # seconds until the gun is ready again
var reload_total=1.0
var reload_empty=false
var reload_seen=0.0    # steps up to this moment have been carried out
var cooldown=0.0
var dash=0.0
var dash_wait=0.0
var dash_dir=Vector3.ZERO
var immune=0.0
var hurt=0.0
var hurt_from=Vector3.ZERO   # where the last damage came from
var hurt_shown=0.0
var kick=0.0
var hit=0.0
var killed=0.0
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
	menu.game=self
	overlay.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	button_free=false
	if state!="play": sfx.hold("flame",false,-5.0)
	if is_instance_valid(arena):
		arena.visible=state in ["play","pause","dead"]
		# Animations and effects must stop together with the game's own timers.
		arena.process_mode=Node.PROCESS_MODE_INHERIT if state=="play" else Node.PROCESS_MODE_DISABLED
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if state=="play" and not testing else Input.MOUSE_MODE_VISIBLE
	hud.queue_redraw()
	menu.open()
	if state in ["menu","brief","ending","credits"]:
		if is_instance_valid(arena):
			# Out of the tree at once: the menu corridor brings its own fog and light.
			remove_child(arena)
			arena.queue_free()
			arena=null
			enemies.clear()
			markers.clear()
		if not testing: preview(selected)

# Show a sector's corridor behind the menu.
func preview(index):
	if backdrop and backdrop.get_meta("sector")==index:
		backdrop.creature.visible=not state in ["ending","credits"]
		return
	drop_backdrop()
	backdrop=Backdrop.new()
	backdrop.set_meta("sector",index)
	add_child(backdrop)
	backdrop.setup(self,index)
	sfx.ambience(Data.SECTORS[index].beds)

func drop_backdrop():
	if backdrop: backdrop.free()
	backdrop=null

func change_sensitivity(direction):
	sensitivity=clampf(sensitivity+0.0003*direction,0.0008,0.006)
	save_progress()

func _notification(what):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and state=="play" and not testing: set_mode("pause")

func _input(event):
	if event is InputEventMouseMotion and state=="play":
		# Real mouse movement, so the speed is the same in a window and in full screen.
		var rate=sensitivity*(0.45 if aim else 0.7)
		yaw-=event.screen_relative.x*rate
		pitch=clampf(pitch-event.screen_relative.y*rate,-1.02,0.82)
	if event is InputEventMouseMotion and state!="play": menu.hover(event.position)
	if event is InputEventMouseButton and event.pressed:
		if state!="play" and event.button_index==MOUSE_BUTTON_LEFT:
			menu.click(event.position)
		elif state=="play" and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			next_gun(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
	if not event is InputEventKey or not event.pressed or event.echo: return
	var k=event.keycode
	if k==KEY_F11:
		var win=get_window()
		win.mode=Window.MODE_FULLSCREEN if win.mode==Window.MODE_WINDOWED else Window.MODE_WINDOWED
		return
	if state!="play":
		menu.key(k)
		return
	if k==KEY_ESCAPE:
		set_mode("pause")
		return
	match k:
		KEY_R: begin_reload()
		KEY_Q: shoulder=-shoulder
		KEY_G: knock()
		KEY_E: use()
		KEY_SPACE: evade()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5: select_gun(k-KEY_1)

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
	drop_backdrop()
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
	gate=art.build(arena,sector)
	gate.hide()
	for p in sector.panels:
		panels.append(art.terminal(arena,Vector3(p[0],0,p[1])))
	for p in sector.get("outlets",[[-10.8,0],[10.8,0]]):
		outlets.append(art.outlet(arena,Vector3(p[0],0,p[1])))
	setup_teleporter()
	make_grid()
	if tele: portal_hum=sfx.loop_at("portal",tele_model.live,Vector3.UP,-2.0)
	sfx.ambience(sector.beds)
	items.clear()
	rockets.clear()
	stains.clear()
	bodies.clear()
	for p in sector.get("medkits",[]): add_item("medkit",art.medkit(arena,Vector3(p[0],0,p[1])))
	for p in sector.get("guns",[]): add_item("gun",art.gun_item(arena,Vector3(p[1],0,p[2]),p[0]),p[0])
	for p in sector.get("ammo",[[-10,10],[10,-6]]): add_item("ammo",art.ammo_box(arena,Vector3(p[0],0,p[1])))
	player=body_at(SPAWN,0.34,1.91,2)
	rig=art.human(player)
	art.flashlight(rig.arms)
	camera=Camera3D.new()
	arena.add_child(camera)
	camera.current=true
	camera.near=0.055
	camera.far=90
	yaw=0.0
	feet=0.0
	stepping=false
	shake=0.0
	pitch=-0.12
	shoulder=1
	health=100
	ammo=Data.GUNS.map(func(gun): return gun[1])
	reserve=Data.GUNS.map(func(gun): return gun[6])
	# Sector 1 starts with the pistol. Later sectors start with everything found there.
	owned=Data.GUNS.map(func(gun): return stage>0 or gun[0]=="PISTOL")
	weapon=1 if stage>0 else PISTOL
	flame_left=0.0
	ready_left=0.0
	trigger=false
	camera_offset=CAMERA_WALK
	timer=0.0
	kick=0.0
	hit=0.0
	killed=0.0
	hurt=0.0
	hurt_shown=0.0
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
	art.warm_up(arena,camera.position-camera.basis.z*2.0)
	tell(sector.hint,6.5)

func setup_teleporter():
	tele=null
	dynamite=null
	has_dynamite=false
	barrels.clear()
	for b in sector.barrels: barrels.append(art.barrel(arena,Vector3(b[0],0,b[1])))
	if not sector.has("teleporter"): return
	tele=preload("res://teleporter.gd").new()
	tele.setup(sector.kinds,9.0,3)
	tele_model=art.teleporter(arena,Vector3(sector.teleporter[0],0,sector.teleporter[1]))
	dynamite=art.dynamite(arena,Vector3(sector.dynamite[0],0,sector.dynamite[1]))

func add_item(kind,node,number=0):
	items.append({"kind":kind,"node":node,"number":number})

# Walk over an item to take it. One that would be wasted stays for later.
func pick_up_items():
	for item in items.duplicate():
		if player.position.distance_to(item.node.position)<1.1 and take(item):
			items.erase(item)
			item.node.queue_free()
			sfx.play("pickup",-6.0)

func take(item):
	match item.kind:
		"medkit":
			if health>=100: return false
			var healing=mini(MEDKIT_HEALTH,100-health)
			health+=healing
			tell("Medkit: +%d" % healing,1.5)
			return true
		"gun":
			owned[item.number]=true
			select_gun(item.number)
			tell("%s: key %d" % [Data.GUNS[item.number][0].capitalize(),item.number+1])
			return true
		"ammo": return take_ammo()
	return false

# One box holds some rounds for every gun the player carries, up to twice the starting supply.
func take_ammo():
	var taken=false
	for n in range(Data.GUNS.size()):
		var limit=Data.GUNS[n][6]*2
		if owned[n] and reserve[n]>=0 and reserve[n]<limit:
			reserve[n]=mini(limit,reserve[n]+Data.GUNS[n][7])
			taken=true
	if taken: tell("Ammo: All guns",1.5)
	return taken

func add_stain(pos,width):
	stains.append(art.stain(arena,pos,width))
	if stains.size()>MAX_STAINS: stains.pop_front().queue_free()

# The body stays, but nothing can bump into it or hit it any more.
func leave_body(e,push):
	if e.fire: e.fire.emitting=false
	e.b.collision_layer=0
	e.b.collision_mask=0
	art.collapse(e.skin,e.kind,push)
	bodies.append(e.b)
	if bodies.size()>MAX_BODIES: bodies.pop_front().queue_free()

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
			sfx.play_at("spark",e.b.position+Vector3.UP,4.0)
			voice(e,"growl",2.0)
		"explode":
			tele_model.live.hide()
			portal_hum.queue_free()
			blast(tele_model.base.position+Vector3.UP)
			if state=="play": tell("Teleporter destroyed. Finish the rest.",3.0)
			check_gate()

# Hurts everything in range that is not behind a wall, including the player.
# "own" is for rockets and barrels: standing too close hurts, but one mistake does not kill.
const OWN_BLAST=0.5
func blast(center,own=false):
	art.explosion(arena,center)
	sfx.play_at("boom",center,8.0,0.03)
	kick=1.0
	shake=maxf(shake,clampf(1.4-center.distance_to(player.position)*0.07,0.2,1.0))
	for e in enemies.duplicate():
		strike(e,blast_power(center,e.b.position),center.direction_to(e.b.position+Vector3.UP))
	var power=blast_power(center,player.position)
	if own: power=roundi(power*OWN_BLAST)
	if power>0:
		damage(power,center)
		if own and state=="play": tell("Too close to your own explosion")

# Two things decide the damage: distance to the chest, and whether a wall is in between.
func blast_power(center,feet):
	var chest=feet+Vector3.UP
	if not ray(center,chest,1).is_empty(): return 0
	return Teleporter.blast_damage(center.distance_to(chest))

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
	var list=sector.walls.duplicate()
	for c in sector.get("crates",[]): list.append([c[0],c[1],1.3,0.8])
	for b in barrels: list.append([b.position.x,b.position.z,0.56,0.56])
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
	if i>0: tell("More of them. New contacts in the sector.",2.4)

func spawn(kind,pos):
	var stats=Data.SPECIES[kind]
	var scale_factor=stats[4]
	var b=body_at(pos,minf(0.85,0.52*scale_factor),maxf(1.52,art.ALIENS[kind][1])*scale_factor,4)
	# Aliens pass through each other, so one standing still cannot plug a corridor.
	b.collision_mask=1|2
	var mount=art.point(b)
	mount.scale=Vector3.ONE*scale_factor
	var skin=art.alien(mount,kind)
	var e={"kind":kind,"b":b,"skin":skin,"hp":stats[1],"hp_max":stats[1],"cd":1.1,
		"shove":Vector3.ZERO,"jerk":Vector3.ZERO,"pain":0.0,"tough":0.0,"cry":0.0,"murmur":randf_range(1.0,5.0),"step":0.0,
		"lure":0.0,"bait":pos,"stun":0.0,"wind":0.0,"wake":0.40,
		"next":pos,"repath":0.0,"phase":false,"flash":0.0,"from_teleporter":false,
		"spit":1.5,"recover":0.0,"stuck":0.0,"burn":0.0,"burn_tick":0.0,"fire":null,"walking":false}
	enemies.append(e)
	b.set_meta("species",kind)
	return e

func objective():
	match tele_task():
		"find": return "Find the dynamite"
		"plant": return "Plant it on the teleporter"
		"run": return "Get clear, %.1f" % tele.fuse
	if panel_no<panels.size(): return sector.verb+", %d of %d done" % [panel_no,panels.size()]
	if not enemies.is_empty(): return "Kill what is left, %d to go" % enemies.size()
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
	if tele_task()=="run": return
	if not can_use():
		tell("Follow the diamond. Approach within 2 m and press E.")
		return
	if tele_task()=="find":
		has_dynamite=true
		dynamite.hide()
		sfx.play("switch")
		tell("Dynamite found. Get back to the teleporter.",3.0)
		return
	if tele_task()=="plant":
		tele.plant()
		var charge=art.dynamite(tele_model.live,Vector3(0,0.15,1.1))
		charge.scale=Vector3.ONE*1.3
		sfx.play("switch",-2.0)
		tell("Charge set. RUN.",2.5)
		return
	if panel_no<panels.size():
		panels[panel_no].hide()
		panel_no+=1
		health=mini(100,health+25)
		sfx.play("switch")
		add_wave(panel_no)
		if stage==5 and panel_no==3: tell("Shield down. Kill it.")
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
	if gate.visible: return
	if panel_no>=panels.size() and enemies.is_empty() and tele_task()=="":
		gate.show()
		for m in markers:
			m.obj.queue_free()
			if m.attack: m.acid.queue_free()
		markers.clear()
		sfx.play("gate",-4.0)
		tell("Sector clear. Use the north exit.")

func _process(_dt):
	hud.queue_redraw()

func _physics_process(dt):
	if state!="play": return
	step(dt)

func step(dt):
	timer+=dt
	hit=maxf(0,hit-dt)
	killed=maxf(0,killed-dt)
	hurt=maxf(0,hurt-dt)
	hurt_shown=maxf(0,hurt_shown-dt)
	kick=maxf(0,kick-5.5*dt)
	immune=maxf(0,immune-dt)
	cooldown=maxf(0,cooldown-dt)
	dash=maxf(0,dash-dt)
	dash_wait=maxf(0,dash_wait-dt)
	caption_left-=dt
	if reload>0:
		reload=maxf(0,reload-dt)
		reload_events()
		if reload==0:
			fill_magazine()
	aim=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	move_player(dt)
	update_camera(dt)
	if echo.tick(dt): emit_echo()
	var pressed=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not pressed: button_free=true
	pull_trigger(pressed and button_free)
	after_shot(dt)
	unease(dt)
	for e in enemies.duplicate():
		if state!="play": return
		e.walking=false
		think(e,dt)
		if e.hp>0: recoil(e,dt)
		if e.hp>0 and not e.walking and e.wind<=0 and e.recover<=0: art.stand(e.skin.anim)
	for m in markers.duplicate():
		m.left-=dt
		if m.attack:
			m.obj.visible=fmod(m.left,0.16)<0.126
			# Killing the alien stops its attack in the air.
			if m.from.hp<=0: m.left=0.0
			else: fly_acid(m)
		if m.left<=0:
			if m.attack:
				if m.from.hp>0:
					art.splash(arena,m.obj.position)
					sfx.play_at("flesh",m.obj.position,-2.0)
					if player.position.distance_to(m.obj.position)<m.radius: damage(m.power,m.start)
				m.acid.queue_free()
			m.obj.queue_free()
			markers.erase(m)

# World events that follow the player's own action in the same frame.
func after_shot(dt):
	if state!="play": return
	pick_up_items()
	update_rockets(dt)
	if state!="play": return
	update_teleporter(dt)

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
	sfx.play("step",-2.0)

func move_player(dt):
	var d=input_direction()
	var sprinting=Input.is_physical_key_pressed(KEY_SHIFT) and not aim
	var speed=AIM_SPEED if aim else (SPRINT_SPEED if sprinting else RUN_SPEED)
	if dash>0: player.velocity=dash_dir*11.0
	else: player.velocity=player.velocity.move_toward(d*speed,ACCELERATION*dt)
	player.move_and_slide()
	player.position.y=0
	player.rotation.y=yaw
	rig.arms.rotation.x=pitch
	# The gun comes up to aim or fire, and stays up for a moment after a shot.
	ready_left-=dt
	var up=(aim or ready_left>0) and reload<=0
	rig.hold.raised=move_toward(rig.hold.raised,1.0 if up else 0.0,dt*(9.0 if up else 4.0))
	rig.hold.pitch=pitch+kick*0.2
	rig.hold.reload_at=reload_total-reload if reload>0 else -1.0
	rig.hold.reload_time=reload_total
	rig.hold.empty=reload_empty
	rig.hold.loaded=ammo[weapon]>0
	animate_player(dt)

# How fast the feet really move in each clip, in metres per second. Playing a clip at
# (speed of the player / speed of the feet) keeps the feet from sliding.
const FOOT_SPEED={"Walk":1.32,"Run":2.53,"Run_Back":2.9,"Run_Left":2.53,"Run_Right":2.53}

func animate_player(dt):
	var speed=player.velocity.length()
	var local=player.velocity.rotated(Vector3.UP,-yaw)
	# 0 is forward, positive is to the right, PI is backward.
	var angle=atan2(local.x,-local.z)
	var clip="Idle_Gun"
	var turn=0.0
	if speed>0.3:
		if absf(angle)<1.2:
			# Diagonals: the legs turn toward the movement while the chest keeps aiming.
			clip="Run" if speed>2.4 else "Walk"
			turn=-angle
		elif absf(angle)>1.95:
			clip="Run_Back"
			turn=-wrapf(angle-PI,-PI,PI)
		else: clip="Run_Right" if angle>0 else "Run_Left"
	move_feet(turn,clip,speed,dt)

# The feet stay planted while the player looks around, and catch up in small steps once the
# chest has turned too far for them. A walking soldier's feet follow the movement right away.
func move_feet(turn,clip,speed,dt):
	turned_ago+=dt
	if speed>0.3:
		stepping=false
		feet=lerp_angle(feet,yaw+turn,minf(1.0,dt*11.0))
		art.animate(rig.anim,art.SOLDIER+clip,minf(2.3,speed/FOOT_SPEED[clip]),0.22)
		footsteps(speed*dt,speed)
	else:
		# Hips follow the side-on stance of a long gun, so the waist is never wrung.
		var stance=yaw-rig.hold.info.side_on*0.75
		var behind=angle_difference(feet,stance)
		if absf(behind)>0.45: stepping=true
		if absf(behind)<0.04: stepping=false
		# After a while a small twist is stepped out too.
		if absf(behind)<0.12: turned_ago=0.0
		elif turned_ago>0.5: stepping=true
		if stepping:
			feet+=signf(behind)*minf(absf(behind),dt*maxf(3.2,absf(behind)*7.0))
			art.animate(rig.anim,art.SOLDIER+"Walk",1.5,0.12)
			footsteps(dt*2.2,1.0)
		else: art.animate(rig.anim,art.SOLDIER+"Idle_Gun",1.0,0.2)
		# A very fast turn drags the feet along.
		behind=angle_difference(feet,stance)
		if absf(behind)>1.0: feet+=behind-signf(behind)*1.0
	rig.model.rotation.y=wrapf(feet-yaw,-PI,PI)

# One sound per step: longer strides and louder steps at a run.
func footsteps(distance,speed):
	step_left-=distance
	if step_left>0: return
	step_left=clampf(0.45+speed*0.19,0.7,1.45)
	var loudness=lerpf(-15.0,-5.0,clampf(speed/SPRINT_SPEED,0,1))
	sfx.play("step",loudness)
	if sector.floor in ["metal_grate_rusty","metal_plate"]: sfx.play("step_metal",loudness-7.0)

func ray(a,b,mask,exclude=[]):
	var query=PhysicsRayQueryParameters3D.create(a,b,mask)
	query.hit_from_inside=true
	query.exclude=exclude
	return get_world_3d().direct_space_state.intersect_ray(query)

# Offsets from the soldier's neck: to the side, up, and back.
const CAMERA_WALK=Vector3(0.5,0.1,1.55)
const CAMERA_SPRINT=Vector3(0.42,0.06,1.85)
const CAMERA_AIM=Vector3(0.44,0.09,0.88)

func update_camera(dt):
	var basis_view=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch+kick*0.031)
	var wanted=CAMERA_AIM if aim else CAMERA_WALK.lerp(CAMERA_SPRINT,clampf((player.velocity.length()-RUN_SPEED)/(SPRINT_SPEED-RUN_SPEED),0,1))
	wanted.x*=shoulder
	camera_offset=camera_offset.lerp(wanted,minf(1.0,dt*9.0))
	# A small sway in step with the feet, almost gone while aiming.
	stride+=player.velocity.length()*dt*2.6
	var sway=clampf(player.velocity.length()/SPRINT_SPEED,0,1)*(0.25 if aim else 1.0)
	var bob=Vector3(cos(stride*0.5)*0.014,sin(stride)*0.011,0)*sway
	var anchor=player.position+Vector3.UP*1.5
	var end=anchor+basis_view*(camera_offset+bob)
	var block=ray(anchor,end,1)
	if not block.is_empty(): end=block.position+block.normal*0.19
	camera.position=end
	var jolt=shake*shake*0.05
	camera.basis=basis_view*Basis.from_euler(Vector3(randf_range(-jolt,jolt),randf_range(-jolt,jolt),randf_range(-jolt,jolt)))
	camera.fov=lerpf(camera.fov,40.0 if aim else 56.0,minf(1,dt*11.0))
	rig.model.visible=end.distance_to(anchor)>0.45
	var sight=ray(camera.position,camera.position-camera.basis.z*55,5)
	targeted=not sight.is_empty() and sight.collider.has_meta("species")

func next_gun(direction):
	var n=posmod(weapon+direction,owned.size())
	while not owned[n]: n=posmod(n+direction,owned.size())
	select_gun(n)

func select_gun(n):
	if n<0 or n>=owned.size() or not owned[n]: return
	if n!=weapon:
		reload=0.0
		cooldown=maxf(0.15,cooldown)
	weapon=n
	for i in range(rig.guns.size()): rig.guns[i].visible=i==n
	rig.hold.gun=rig.guns[n]
	rig.hold.info=art.GUN_MODELS[n]
	rig.hold.weapon=n
	rig.hold.loaded=ammo[n]>0
	if reload<=0: rig.hold.reload_at=-1.0
	for item in rig.hold.magazines: item.hide()
	sfx.play("click")

func fill_magazine():
	var missing=Data.GUNS[weapon][1]-ammo[weapon]
	if reserve[weapon]>=0:
		missing=mini(missing,reserve[weapon])
		reserve[weapon]-=missing
	ammo[weapon]+=missing

func begin_reload():
	if reload==0 and ammo[weapon]<Data.GUNS[weapon][1] and reserve[weapon]!=0:
		reload_empty=ammo[weapon]==0
		reload_total=Data.GUNS[weapon][5]+(Reload.PLANS[weapon].extra if reload_empty else 0.0)
		reload=reload_total
		reload_seen=0.0

# Carry out the steps of the reload plan whose time has come: clicks, and magazines that fall.
func reload_events():
	var at=reload_total-reload
	for step in Reload.steps(weapon,reload_empty):
		if step[0]<=reload_seen or step[0]>at: continue
		match step[2]:
			"out","eject": sfx.play("reload_out",-6.0,weapon)
			"in": sfx.play("reload_in",-4.0,weapon)
			"bolt": sfx.play("reload_bolt",-5.0,weapon)
		if step[2] in ["let_go","eject"]:
			art.drop_magazine(arena,weapon,rig.hold.magazines[weapon].global_transform)
			sfx.play_later("metal_hit",0.5,-24.0)
	reload_seen=at

# The gun must be up before it fires. A quick click is remembered until then.
func pull_trigger(held):
	if held: trigger=true
	if not trigger: return
	ready_left=maxf(ready_left,0.2)
	if rig.hold.raised<1.0 and reload<=0: return
	trigger=false
	fire()

func fire():
	if reload>0 or cooldown>0 or dash>0: return
	if ammo[weapon]<=0:
		if reserve[weapon]==0:
			sfx.play("dry",-4.0)
			tell("%s is empty" % Data.GUNS[weapon][0].capitalize(),1.5)
			select_gun(PISTOL)
		else: begin_reload()
		return
	var stats=Data.GUNS[weapon]
	ammo[weapon]-=1
	cooldown=stats[2]
	# The camera decides what is aimed at. The shot itself starts at the soldier's shoulder.
	var eye=camera.position
	var to=eye-camera.basis.z*60
	var pick=ray(eye,to,5)
	if not pick.is_empty(): to=pick.position
	var start=player.position+Vector3.UP*1.42
	var direct=start.direction_to(to)
	var reach=minf(stats[4],start.distance_to(to)+0.1)
	var muzzle=rig.muzzles[weapon].global_position
	if weapon!=FLAMETHROWER: sfx.play(SHOOT_SOUNDS[weapon],SHOOT_VOLUME[weapon])
	# Brass on concrete. One case in three is enough for the machine gun.
	if weapon==PISTOL or (weapon==1 and randf()<0.33): sfx.play_later("shell",0.45,-20.0)
	kick=RECOIL[weapon]
	ready_left=0.7
	match weapon:
		FLAMETHROWER: spray_fire(start,direct,muzzle)
		ROCKET: rockets.append({"node":art.rocket(arena,start+direct*0.4,direct),"direction":direct,"left":3.0})
		BLASTER: fire_bolt(start,direct,muzzle)
		_: fire_bullet(start,direct,reach,muzzle)
	if weapon!=FLAMETHROWER and state=="play":
		var color="B080FF" if weapon==BLASTER else "FFC060"
		markers.append({"obj":art.muzzle_flash(arena,muzzle,color),"left":0.05,"attack":false})

func fire_bullet(start,direct,reach,muzzle):
	var result=ray(start,start+direct*reach,5)
	var impact=start+direct*reach if result.is_empty() else result.position
	trace_line(muzzle,impact,art.GOLD)
	if not result.is_empty(): hit_target(result.collider,impact,Data.GUNS[weapon][3],direct)

# The bolt passes through every alien in line and stops at the first solid thing.
func fire_bolt(start,direct,muzzle):
	var end=start+direct*Data.GUNS[BLASTER][4]
	var passed=[]
	while true:
		var result=ray(start,end,5,passed)
		if result.is_empty(): break
		passed.append(result.rid)
		var solid=not result.collider.has_meta("species")
		if solid: end=result.position
		hit_target(result.collider,result.position,Data.GUNS[BLASTER][3],direct)
		if solid: break
	trace_line(muzzle,end,"B080FF")

# Burns everything in a short cone, and leaves it burning.
func spray_fire(start,direct,muzzle):
	flame_left=0.12
	rig.flame.global_transform=Transform3D(Basis.looking_at(direct,Vector3.RIGHT if absf(direct.y)>0.98 else Vector3.UP),muzzle)
	for e in enemies.duplicate():
		if in_flames(start,direct,e.b.position+Vector3.UP*0.8):
			if not shielded(e): e.burn=2.5
			strike(e,Data.GUNS[FLAMETHROWER][3],direct)
	for body in barrels.duplicate():
		if body in barrels and in_flames(start,direct,body.position): blow_barrel(body)

func in_flames(start,direct,target):
	var distance=start.distance_to(target)
	if distance>Data.GUNS[FLAMETHROWER][4]: return false
	# Wider up close, where a target fills more of the view.
	var width=0.75 if distance<2.0 else 0.24
	if direct.angle_to(target-start)>width: return false
	var wall=ray(start,target,1)
	return wall.is_empty() or wall.position.distance_to(target)<0.5

func update_rockets(dt):
	flame_left-=dt
	rig.flame.emitting=flame_left>0
	sfx.hold("flame",flame_left>0,-5.0)
	for shell in rockets.duplicate():
		var from=shell.node.position
		var to=from+shell.direction*24.0*dt
		var result=ray(from,to,5)
		shell.node.position=to
		shell.left-=dt
		if result.is_empty() and shell.left>0: continue
		rockets.erase(shell)
		shell.node.queue_free()
		if result.is_empty(): continue
		# Step back from the wall, so the blast is on the open side of it.
		if result.collider in barrels: blow_barrel(result.collider)
		else: blast(result.position-shell.direction*0.4,true)
		if state!="play": return

func hit_target(body,impact,power,direction=Vector3.FORWARD):
	if body in barrels: blow_barrel(body)
	elif not body.has_meta("species"): sfx.play_at("metal_hit",impact,-14.0)
	for e in enemies:
		if e.b==body:
			if not shielded(e):
				art.bleed(arena,impact,direction,clampf(power/20.0,1.0,2.0))
				splash_wall(impact,direction)
				add_stain(e.b.position,randf_range(0.6,1.1))
				sfx.play_at("flesh",impact,1.0)
			strike(e,power,direction)
			return

func blow_barrel(body):
	barrels.erase(body)
	var at=body.position
	body.free()
	make_grid()
	blast(Vector3(at.x,1.0,at.z),true)

func shielded(e):
	return e.kind==5 and panel_no<panels.size()

# Blood that flew through the alien lands on the wall behind it.
func splash_wall(from,direction):
	var wall=ray(from,from+direction*2.5,1)
	if wall.is_empty() or absf(wall.normal.y)>0.5: return
	stains.append(art.stain(arena,wall.position,randf_range(0.5,1.0),wall.normal))
	if stains.size()>MAX_STAINS: stains.pop_front().queue_free()

func voice(e,what,volume=0.0):
	sfx.play_at(Data.SPECIES[e.kind][5]+what,e.b.position+Vector3.UP*1.4,volume)

# Makes a hit visible: the body is shoved back, jerks away from the shot and cries out.
# A lot of damage in a short time staggers it, which also cancels an attack it was winding up.
func react(e,power,direction):
	var stats=Data.SPECIES[e.kind]
	var push=Vector3(direction.x,0,direction.z).normalized()
	if stats[2]>0: e.shove+=push*minf(power,60)*0.1/sqrt(stats[1]/54.0)
	var seen=e.b.global_basis.inverse()*push
	var strength=clampf(power/float(e.hp_max)*2.6,0.16/stats[4],0.45)
	e.jerk=Vector3(seen.z,[-1.2,1.2].pick_random(),-seen.x)*strength
	if e.cry<=0:
		e.cry=0.55
		voice(e,"pain")
	e.pain+=power
	if e.pain>=e.hp_max*0.3 and e.tough<=0:
		e.pain=0.0
		e.tough=2.2
		e.wind=0.0
		e.skin.warn.hide()
		e.recover=0.55
		e.jerk*=1.4
		if e.skin.anim.has_animation("Hurt"): art.play_once(e.skin.anim,"Hurt",1.8)
		else: e.skin.anim.speed_scale=0.1

# Every frame: carry out the shove, and let the body swing back to normal.
func recoil(e,dt):
	e.cry-=dt
	e.tough-=dt
	e.pain=maxf(0.0,e.pain-e.hp_max*0.35*dt)
	e.jerk=e.jerk.lerp(Vector3.ZERO,minf(1.0,dt*6.0))
	e.skin.model.rotation=e.skin.model.rotation.lerp(e.jerk,minf(1.0,dt*30.0))
	if e.shove.length()>0.1:
		e.b.velocity=e.shove
		e.b.move_and_slide()
		e.b.position.y=0
		e.shove=e.shove.lerp(Vector3.ZERO,minf(1.0,dt*9.0))
	# Growls give away where they are. Heavy ones shake the floor with every step.
	e.murmur-=dt
	if e.murmur<=0:
		e.murmur=randf_range(3.5,9.0)
		voice(e,"growl",-3.0)
	if e.walking and Data.SPECIES[e.kind][4]>=1.5:
		e.step-=e.b.velocity.length()*dt
		if e.step<=0:
			e.step=1.5
			sfx.play_at("stomp",e.b.position,5.0)
			shake=maxf(shake,clampf(0.42-e.b.position.distance_to(player.position)*0.035,0.0,0.4))

# Sounds that keep the player nervous: something far away, dripping water, their own heart.
func unease(dt):
	shake=maxf(0.0,shake-dt*2.2)
	noise_wait-=dt
	if noise_wait<=0:
		noise_wait=randf_range(7.0,18.0)
		var at=player.position+Vector3(randf_range(-1,1),0.3,randf_range(-1,1)).normalized()*randf_range(9,16)
		sfx.play_at("distant" if randf()<0.6 else "drip",at,-4.0,0.2)
	beat-=dt
	if health<36 and beat<=0:
		beat=lerpf(0.55,0.95,health/36.0)
		sfx.play("heart",-5.0)

func strike(e,power,direction=Vector3.BACK):
	if power<=0: return
	if shielded(e):
		tell("Shielded: Cut all three generators.",1.2)
		return
	e.hp-=power
	hit=0.14
	e.flash=0.10
	if e.hp>0: react(e,power,direction)
	if e.hp<=0:
		enemies.erase(e)
		add_stain(e.b.position,2.4*Data.SPECIES[e.kind][4])
		leave_body(e,e.b.global_basis.inverse()*direction)
		kills+=1
		killed=0.25
		voice(e,"die",3.0)
		sfx.play_at("gore",e.b.position+Vector3.UP,2.0)
		sfx.play_later("fall",0.42,-8.0)
		check_gate()
	elif e.kind in Data.BOSSES and e.hp<=e.hp_max/2 and not e.phase:
		e.phase=true
		spawn(0,Vector3(-9,0,10))
		spawn(0,Vector3(9,0,10))
		tell("More Crawlers behind you. Watch the flanks.",2.0)

func trace_line(a,b,color):
	if a.distance_to(b)<0.05: return
	var line=art.box(arena,0,0,0,0.019,0.019,a.distance_to(b),color,true)
	line.position=(a+b)/2
	line.look_at(b,Vector3.RIGHT if absf(a.direction_to(b).y)>0.98 else Vector3.UP)
	markers.append({"obj":line,"left":0.055,"attack":false})

# An acid ball on its way from the alien's mouth to the ring on the floor.
func fly_acid(m):
	var part=clampf(1.0-m.left/m.time,0,1)
	m.acid.position=m.start.lerp(m.obj.position,part)+Vector3.UP*sin(part*PI)*2.0

# With "from", the ring is an attack by that alien: its acid lands when the time is up.
func pulse(pos,radius,duration,c,power=0,from=null):
	var obj=art.part(arena,pos+Vector3.UP*0.055,Vector3(radius*2,1,radius*2),c,"ring",true)
	var mark={"obj":obj,"left":duration,"radius":radius,"power":power,"attack":from!=null}
	if from!=null:
		mark.merge({"from":from,"time":duration,"start":from.b.position+Vector3.UP*1.6*Data.SPECIES[from.kind][4],"acid":art.acid_ball(arena)})
		fly_acid(mark)
	markers.append(mark)

# True while acid is about to land where the player stands.
func in_danger():
	return markers.any(func(m): return m.attack and player.position.distance_to(m.obj.position)<m.radius)

func knock():
	if echo.arm("knock"):
		sfx.play("knock",-4.0)
		tell("Knock sent. Watch the blue outlet.",1.7)
	else: tell("A replay is already on its way.",0.9)

func emit_echo():
	var loc=outlets[echo.side].position
	pulse(loc,2.3,0.68,art.ICE)
	sfx.play_at("knock",loc+Vector3.UP,3.0)
	for e in enemies:
		if e.kind==4:
			e.stun=1.15
			e.wind=0.0
			e.skin.warn.hide()
		if Data.SPECIES[e.kind][2]>0 and not e.kind in Data.BOSSES and player.position.distance_to(e.b.position)>3.4:
			e.lure=1.75
			e.bait=loc
			e.repath=0.0
	echo.side=1-echo.side

func damage(power,source=null):
	if immune>0 or state!="play": return
	health=maxi(0,health-power)
	hurt=0.42
	if source!=null:
		hurt_from=source
		hurt_shown=1.3
	shake=maxf(shake,0.5)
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

func face(e,target,dt):
	var dir=e.b.position.direction_to(target)
	e.b.rotation.y=lerp_angle(e.b.rotation.y,atan2(-dir.x,-dir.z),minf(1.0,dt*10))

# Checks both edges of the body near the floor, where barrels and crates are.
func clear_walk(from,to,radius):
	var side=from.direction_to(to).cross(Vector3.UP)*radius
	for edge in [side,-side]:
		if not ray(from+edge+Vector3.UP*0.4,to+edge+Vector3.UP*0.4,1).is_empty(): return false
	return true

# Fire keeps hurting for a while. Returns false if it kills the alien.
func keep_burning(e,dt):
	e.burn-=dt
	e.burn_tick-=dt
	if e.burn>0 and e.fire==null: e.fire=art.body_fire(e.b,1.6*Data.SPECIES[e.kind][4])
	if e.fire: e.fire.emitting=e.burn>0
	if e.burn>0 and e.burn_tick<=0:
		e.burn_tick=0.25
		strike(e,4)
	return enemies.has(e)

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
	if not keep_burning(e,dt): return
	e.spit-=dt
	e.recover-=dt
	if e.wind>0 or e.recover>0: face(e,player.position,dt)
	if e.stun>0 or e.wake>0: return
	if e.wind>0:
		e.wind-=dt
		if e.wind<=0:
			skin.warn.hide()
			if distance<2.12*info[4] and ray(pos+Vector3.UP,player.position+Vector3.UP,1).is_empty(): damage(info[3],pos)
			e.cd=1.1
			e.recover=0.35
		return
	if e.recover>0: return
	var is_lured=e.lure>0 and distance>3.4
	var goal=e.bait if is_lured else player.position
	var visible=ray(pos+Vector3.UP,goal+Vector3.UP,1).is_empty()
	var ranged=kind in [1,3,5]
	if ranged and not is_lured and e.spit<=0 and (kind in [3,5] or (distance>4.5 and distance<15 and visible)):
		var r=2.45 if kind==5 else 1.76
		pulse(player.position,r,0.98 if kind==5 else 1.14,art.RED,info[3],e)
		voice(e,"attack",3.0)
		e.spit=(2.3 if not e.phase else 1.62) if kind==5 else 3.4
		e.recover=0.7
		art.play_once(skin.anim,"Attack",1.0)
		return
	if kind in [3,5]: return
	if distance<1.68*info[4] and visible:
		if e.cd<=0:
			e.wind=0.49 if kind in [0,6] else (0.85 if info[4]>=1.5 else 0.72)
			skin.warn.show()
			# The bite lands half a second into the clip. Match that to the end of the wind-up.
			art.play_once(skin.anim,"Attack",0.5/e.wind)
			voice(e,"attack",3.0)
		return
	if pos.distance_to(goal)<0.64: return
	if e.repath<=0 or pos.distance_to(e.next)<0.38:
		e.repath=0.24
		var path=grid.get_id_path(grid_point(pos),grid_point(goal))
		if path.size()<2 or (pos.distance_to(goal)<3.5 and clear_walk(pos,goal,0.5*info[4])):
			e.next=goal
		else:
			e.next=Vector3(path[1].x,0,path[1].y)
	var dir=pos.direction_to(e.next)
	dir.y=0
	if dir.length_squared()<0.001: return
	face(e,pos+dir,dt)
	b.velocity=(dir.normalized()+push_apart(e)).limit_length(1.0)*info[2]*(1.58 if e.phase or is_lured else 1.0)
	b.move_and_slide()
	b.position.y=0
	# Caught on a corner: go back to the middle of the current grid cell, then plan again.
	e.stuck=e.stuck+dt if b.position.distance_to(pos)<b.velocity.length()*dt*0.25 else 0.0
	if e.stuck>0.4:
		var cell=grid_point(b.position)
		e.next=Vector3(cell.x,0,cell.y)
		e.repath=0.4
		e.stuck=0.0
	e.walking=true
	art.walk(skin.anim,kind,b.velocity.length(),info[4])
