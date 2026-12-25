extends SceneTree

# Run from the project root with godot --headless --path Game --script res://tests/check.gd
var failures=0
var checks=0
var g


func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAILED: ",msg)

# Name every box in the arena that currently contains the camera.
func boxes_around_camera():
	var found=[]
	for mesh in g.arena.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh is BoxMesh or not mesh.is_visible_in_tree(): continue
		var local=mesh.global_transform.affine_inverse()*g.camera.global_position
		if absf(local.x)<0.5 and absf(local.y)<0.5 and absf(local.z)<0.5: found.append(mesh.global_position)
	return found

# Press the player against each wall, facing away from it, so the camera backs into the wall.
func check_camera_at_walls(sector_index):
	var spots=[]
	for x in [-9,-5,0,5,9]:
		spots.append([Vector3(x,0,16),0.0])
		spots.append([Vector3(x,0,-16),PI])
	for z in [-15,-10,-4,0,5,10,15]:
		spots.append([Vector3(12,0,z),PI/2])
		spots.append([Vector3(-12,0,z),-PI/2])
	for spot in spots:
		var start=Vector3(clampf(spot[0].x,-10,10),0,clampf(spot[0].z,-14,14))
		# Skip places that are inside an inner wall or a crate.
		if g.obstacles().any(func(v): return absf(start.x-v[0])<v[2]*0.5+0.4 and absf(start.z-v[1])<v[3]*0.5+0.4): continue
		# Walk outward from the room so that the wall's own collision decides where the player stops.
		g.player.position=start
		g.player.move_and_collide(spot[0]-g.player.position)
		g.yaw=spot[1]
		for pitch in [-1.02,-0.12,0.5]:
			g.pitch=pitch
			g.update_camera(1.0)
			var inside=boxes_around_camera()
			check(inside.is_empty(),"sector %d camera at %s is inside %s" % [sector_index+1,g.camera.position,inside])
	g.player.position=g.SPAWN
	g.yaw=0.0
	g.pitch=-0.12

# Shoot the barrel straight ahead of a player standing this far south of it.
func shoot_barrel(barrel,distance):
	g.player.position=Vector3(barrel.position.x-0.8,0,barrel.position.z+distance)
	await physics_frame
	await physics_frame
	g.yaw=0.0
	g.update_camera(1.0)
	g.camera.look_at(barrel.position,Vector3.UP)
	g.cooldown=0.0
	g.reload=0.0
	g.fire()

# Bugs found in Codex's review of the corridors.
func check_blast_side_effects():
	g.start_stage(0)
	await physics_frame
	for e in g.enemies: e.b.queue_free()
	g.enemies.clear()
	var barrel=g.barrels[0]
	var spot=Vector2i(roundi(barrel.position.x),roundi(barrel.position.z))
	check(g.grid.is_point_solid(spot),"a barrel is an obstacle")
	var far=g.spawn(0,Vector3(4.5,0,-1.5))
	g.hit=0.0
	g.immune=9.0
	await shoot_barrel(barrel,2.4)
	check(g.barrels.size()==3,"barrel shot")
	check(not g.grid.is_point_solid(spot),"a destroyed barrel is no longer an obstacle")
	check(g.hit==0.0 and far.flash<=0.0,"no hit marker outside the blast")
	# One explosion that kills the last alien announces the exit once.
	g.strike(far,9999)
	g.enemies.clear()
	var base=g.tele_model.base.position
	g.spawn(0,base+Vector3(1.5,0,0))
	g.player.position=g.SPAWN
	g.has_dynamite=true
	g.tele.plant()
	await physics_frame
	await physics_frame
	g.update_teleporter(5.0)
	g.tell("marker")
	g.check_gate()
	check(g.gate.visible and g.caption=="marker","exit is announced once")
	# Nothing else may happen in the frame that kills the player.
	g.start_stage(0)
	await physics_frame
	g.tele.plant()
	g.tele.fuse=0.001
	g.health=0
	g.set_mode("dead")
	g.after_shot(0.1)
	check(g.tele.state=="planted" and g.health==0,"teleporter and medkits stop at death")
	g.start_stage(0)
	await physics_frame

# An empty Sector 1 with the player standing somewhere, aiming straight ahead.
func empty_range(at):
	g.start_stage(0)
	await physics_frame
	for e in g.enemies: e.b.queue_free()
	g.enemies.clear()
	g.tele.state="destroyed"
	g.player.position=at
	g.yaw=0.0
	g.pitch=0.0

func aim_at(point):
	await physics_frame
	await physics_frame
	g.update_camera(1.0)
	g.camera.look_at(point,Vector3.UP)
	g.cooldown=0.0

func check_weapons():
	await empty_range(Vector3(4.6,0,6.5))
	check(g.owned==[true,false,false,false,false],"start with the pistol")
	g.select_gun(3)
	check(g.weapon==0,"cannot use a gun before finding it")
	var guns=g.items.filter(func(item): return item.kind=="gun")
	var boxes=g.items.filter(func(item): return item.kind=="ammo")
	check(not g.take(boxes[0]),"ammo stays while only the pistol is carried")
	for item in guns: g.take(item)
	check(g.owned==[true,true,true,true,true],"every gun can be found in sector 1")
	g.reserve[1]=10
	g.ammo[1]=0
	g.select_gun(1)
	g.begin_reload()
	g.reload=0.01
	g.step(0.02)
	check(g.ammo[1]==10 and g.reserve[1]==0,"reload uses spare rounds")
	g.ammo[1]=0
	g.cooldown=0.0
	g.fire()
	check(g.weapon==0,"an empty gun switches to the pistol")
	check(g.take(boxes[0]) and g.reserve[1]==40 and g.reserve[3]==7,"ammo box fills every gun")
	# Blaster: one bolt, two aliens in line.
	var first=g.spawn(2,Vector3(4.6,0,3.0))
	var second=g.spawn(2,Vector3(4.6,0,0.5))
	g.select_gun(4)
	await aim_at(Vector3(4.6,0.95,0.5))
	g.fire()
	check(first.hp<first.hp_max and second.hp<second.hp_max,"a bolt passes through the first alien")
	# Flamethrower: burns, keeps burning, and stops at its range and at walls.
	first.hp=first.hp_max
	var away=g.spawn(2,Vector3(4.6,0,-3.0))
	var walled=g.spawn(0,Vector3(0.6,0,4.5))
	g.select_gun(2)
	await aim_at(Vector3(4.6,0.95,3.0))
	g.fire()
	check(first.hp<first.hp_max and first.burn>0,"flames hurt and ignite")
	check(away.hp==away.hp_max and walled.hp==walled.hp_max,"flames stop at range and walls")
	var after=first.hp
	g.keep_burning(first,0.3)
	check(first.hp<after,"fire keeps hurting")
	# Rocket: flies, then explodes on what it meets.
	for e in g.enemies.duplicate(): g.strike(e,9999)
	var target=g.spawn(2,Vector3(4.6,0,-1.5))
	g.select_gun(3)
	await aim_at(Vector3(4.6,0.95,-1.5))
	g.fire()
	check(target.hp==target.hp_max and g.rockets.size()==1,"a rocket takes time to arrive")
	for tick in range(40): g.update_rockets(1.0/60.0)
	check(target.hp<target.hp_max and g.rockets.is_empty(),"rocket blast")

# Bugs found in Codex's review of the weapons.
func check_weapon_edges():
	# A rocket into the ceiling must explode up there, not at the player's feet.
	await empty_range(Vector3(5,0,4))
	g.owned[3]=true
	g.select_gun(3)
	g.immune=0.0
	await aim_at(Vector3(5,4.1,2.6))
	g.fire()
	for tick in range(40): g.update_rockets(1.0/60.0)
	check(g.rockets.is_empty() and g.health>=40,"ceiling blast is weaker on the floor, health %d" % g.health)
	# A rocket into a barrel is one explosion.
	await empty_range(Vector3(5.4,0,7))
	var barrel=g.barrels[0]
	barrel.position=Vector3(4.6,0.44,0.5)
	var brute=g.spawn(2,Vector3(5.7,0,0.5))
	g.owned[3]=true
	g.select_gun(3)
	await aim_at(barrel.position)
	g.fire()
	for tick in range(40): g.update_rockets(1.0/60.0)
	check(not barrel in g.barrels and g.enemies.has(brute) and brute.hp<brute.hp_max,"rocket and barrel make one blast")
	# The message tells the healing that was given.
	g.health=90
	g.take({"kind":"medkit"})
	check(g.health==100 and g.caption.contains("+10"),"medkit message is true")
	# Fire must not wait on a shielded boss until the shield drops.
	g.start_stage(5)
	await physics_frame
	var boss=g.enemies.filter(func(e): return e.kind==5)[0]
	g.player.position=boss.b.position+Vector3(0,0,4)
	g.select_gun(2)
	await aim_at(boss.b.position+Vector3.UP)
	g.fire()
	check(boss.burn<=0.0,"a shielded boss does not catch fire")

# Bugs found in Codex's review of the rebuilt sectors.
func check_animation_states():
	await empty_range(Vector3(-4,0,4.5))
	var chaser=g.spawn(1,Vector3(-9.8,0,4.5))
	for i in range(90):
		g.immune=9.0
		g.step(1.0/60.0)
		await physics_frame
	check(chaser.skin.anim.current_animation=="Walk" and chaser.skin.anim.current_animation_position>0.15,"the walk clip keeps playing")
	g.set_mode("pause")
	check(not chaser.skin.anim.can_process(),"animations stop while paused")
	g.set_mode("play")
	check(chaser.skin.anim.can_process(),"animations continue after a pause")
	# A quick click with the gun lowered: raise first, then fire exactly once.
	g.select_gun(0)
	g.cooldown=0.0
	g.ready_left=0.0
	g.rig.hold.raised=0.0
	var rounds=g.ammo[0]
	g.pull_trigger(true)
	check(g.ammo[0]==rounds,"no shot from a lowered gun")
	for i in range(30):
		g.move_player(1.0/60.0)
		g.pull_trigger(false)
	check(g.ammo[0]==rounds-1,"a quick click still fires one shot")

# Player feedback: turning on the spot, and hits that can be felt.
func check_threats():
	g.start_stage(0)
	for e in g.enemies: e.b.queue_free()
	g.enemies.clear()
	g.tele=null
	g.player.position=Vector3(4.7,0,8)
	await physics_frame
	var e=g.spawn(1,Vector3(4.7,0,-1))
	g.immune=0.0
	g.pulse(g.player.position,1.7,0.5,"FF0000",14,e)
	check(g.in_danger(),"acid on its way is announced")
	for f in range(35):
		e.spit=9.0
		g.step(1.0/60.0)
	check(g.health==86 and g.hurt_shown>0 and g.hurt_from.z<0,"acid hurts and shows where it came from")
	g.health=100
	g.immune=0.0
	g.pulse(g.player.position,1.7,0.5,"FF0000",14,e)
	g.strike(e,9999)
	for f in range(35): g.step(1.0/60.0)
	check(g.health==100,"killing the alien stops its acid")
	e=g.spawn(1,Vector3(4.7,0,-1))
	g.pulse(g.player.position,1.7,5.0,"FF0000",14,e)
	var acid=g.markers[-1].acid
	g.enemies.clear()
	g.gate.hide()
	g.check_gate()
	check(g.markers.is_empty() and acid.is_queued_for_deletion(),"clearing the sector removes acid in the air")
	g.blast(g.player.position+Vector3.UP,true)
	check(g.health==25,"one explosion of your own does not kill from full health")

func check_reloads():
	for n in range(5):
		for empty in [false,true]:
			g.start_stage(4)
			for e in g.enemies: e.b.queue_free()
			g.enemies.clear()
			g.select_gun(n)
			g.reserve[n]=-1 if n==0 else 99
			g.ammo[n]=0 if empty or n==3 else 1
			g.begin_reload()
			var held=false
			var worst=0.0
			while g.reload>0:
				g.step(1.0/60.0)
				await process_frame
				held=held or g.rig.hold.magazines[n].visible and g.Reload.magazine(n,g.reload_empty,g.rig.hold.reload_at)=="hand"
				worst=maxf(worst,maxf(g.rig.hold.miss["L"],g.rig.hold.miss["R"]))
			check(held,"gun %d: a new magazine is in the hand" % n)
			check(worst<0.06,"gun %d: hands follow the reload (%.2f m off)" % [n,worst])
			check(g.ammo[n]==g.Data.GUNS[n][1],"gun %d is full again" % n)
			check(g.Reload.magazine(n,g.reload_empty,g.reload_total)=="gun","gun %d: the magazine ends in the gun" % n)
	g.select_gun(1)
	g.ammo[1]=0
	g.begin_reload()
	for f in range(35): g.step(1.0/60.0)
	g.select_gun(0)
	check(g.rig.hold.reload_at<0,"switching guns ends the reload pose at once")
	g.select_gun(1)
	for f in range(3):
		g.step(1.0/60.0)
		await process_frame
	check(not g.rig.hold.magazines[1].visible,"switching guns puts the magazine away")

func check_menus():
	for i in range(g.Data.SECTORS.size()):
		g.preview(i)
		check(g.backdrop.camera.current and not g.backdrop.skin.is_empty(),"menu corridor %d" % (i+1))
	g.drop_backdrop()
	g.unlocked=1
	g.set_mode("menu")
	g.menu.act("sectors")
	check(g.backdrop.get_meta("sector")==g.selected,"the corridor matches the chosen sector")
	g.menu.chosen=5
	g.menu.key(KEY_ENTER)
	check(g.state=="menu","a locked sector does not open")
	g.menu.chosen=1
	g.menu.key(KEY_ENTER)
	check(g.state=="brief" and g.selected==1,"an open sector opens its briefing")
	g.menu.key(KEY_ENTER)
	check(g.state=="play" and g.stage==1,"the briefing starts the sector")
	g.sfx.hold("flame",true,-60.0)
	g.killed=0.2
	g.set_mode("pause")
	check(not g.sfx.held.flame.playing,"pausing silences the flamethrower")
	g.menu.act("controls")
	g.menu.key(KEY_ESCAPE)
	check(g.state=="pause","escape leaves the controls page first")
	g.menu.key(KEY_ESCAPE)
	check(g.state=="play","escape resumes")
	g.start_stage(1)
	check(g.killed==0.0,"a restart clears the kill mark")
	check(not g.button_free,"the click that left the menu does not fire")
	g.set_mode("menu")
	check(g.enemies.is_empty() and g.arena==null and g.find_children("*","WorldEnvironment",true,false).is_empty(),"the menu leaves no fight behind it")

func check_footwork_and_hits():
	await empty_range(Vector3(-4,0,4.5))
	g.player.velocity=Vector3.ZERO
	for i in range(90): g.move_player(1.0/60.0)
	var planted=g.feet
	g.yaw+=0.25
	g.move_player(1.0/60.0)
	check(is_equal_approx(g.feet,planted),"feet stay planted for a small look around")
	g.yaw+=1.2
	var stepped=false
	for i in range(90):
		g.move_player(1.0/60.0)
		stepped=stepped or (g.stepping and g.rig.anim.current_animation.ends_with("Walk"))
	check(stepped,"a big turn is made with steps")
	check(absf(angle_difference(g.feet,g.yaw-g.rig.hold.info.side_on*0.75))<0.15,"the feet end up under the chest")
	var alien=g.spawn(1,Vector3(-7,0,4.5))
	await physics_frame
	alien.wake=0.0
	alien.wind=0.4
	var before=alien.b.position
	for n in range(2): g.hit_target(alien.b,before+Vector3.UP,17,Vector3.LEFT)
	check(alien.wind<=0 and alien.recover>0,"enough damage breaks an attack")
	for i in range(12):
		g.recoil(alien,1.0/60.0)
		await physics_frame
	check(alien.b.position.x<before.x-0.05,"a hit shoves the alien away from the shot")
	check(alien.skin.model.rotation.length()>0.03,"a hit makes the body jerk")
	for key in g.sfx.TAKES: check(g.sfx.sounds[key].all(func(s): return s!=null),"sound "+key)
	for info in g.Data.SPECIES:
		for what in ["growl","attack","pain","die"]: check(info[5]+what in g.sfx.TAKES,"%s has %s" % [info[0],what])

# Bugs from the player's second playthrough.
func check_pursuit():
	# Every kind that walks must reach and hit a player who stands still:
	# first through the corridors, then with a barrel directly in the way.
	for kind in [0,1,2,6,7,8,9]:
		for course in [[Vector3(-4,0,4.5),Vector3(-9.8,0,-6)],[Vector3(-3,0,12.6),Vector3(-3,0,9.6)]]:
			await empty_range(course[0])
			g.barrels[0].position=Vector3(-3,0.44,11.1)
			g.make_grid()
			var alien=g.spawn(kind,course[1])
			for i in range(60*16):
				g.step(1.0/60.0)
				await physics_frame
				if g.health<100 and g.player.position.distance_to(alien.b.position)<maxf(2.5,1.75*g.Data.SPECIES[kind][4]): break
				g.health=100
			check(g.health<100,"kind %d reaches the player from %s, stopped at %s" % [kind,course[1],alien.b.position])
		check(g.enemies[0].skin.anim.has_animation("Attack"),"kind %d has an attack" % kind)
	# With every gun, in every running direction, both hands stay on the gun and it points ahead.
	await empty_range(Vector3(0,0,12))
	g.owned=[true,true,true,true,true]
	var hold=g.rig.hold
	for n in range(5):
		g.select_gun(n)
		for clip in ["Idle_Gun","Walk","Run","Run_Back","Run_Left","Run_Right"]:
			g.art.animate(g.rig.anim,g.art.SOLDIER+clip,1.0)
			for up in [0.0,1.0]:
				hold.raised=up
				hold.pitch=0.0
				for i in range(8): await process_frame
				var label="gun %d %s raised %d" % [n+1,clip,up]
				var grip=hold.gun.global_transform*hold.info.grip
				check(hold.miss.R<0.03,"right hand misses by %.2f, %s" % [hold.miss.R,label])
				check(hold.miss.L<0.05,"left hand misses by %.2f, %s" % [hold.miss.L,label])
				if up==1.0: check(grip.direction_to(g.rig.muzzles[n].global_position).z<-0.8,"points ahead: "+label)

# Medkits heal once and wait for a hurt player. Bodies stay but never block or stop bullets.
func check_medkits_and_bodies():
	var kits=g.items.filter(func(item): return item.kind=="medkit")
	g.player.position=kits[0].node.position
	g.health=100
	g.pick_up_items()
	check(kits[0] in g.items,"full health leaves the medkit")
	g.health=80
	g.pick_up_items()
	check(g.health==100 and not kits[0] in g.items,"medkit heals up to the limit")
	g.health=20
	g.pick_up_items()
	check(g.health==20,"a medkit works once")
	g.health=100
	g.player.position=g.SPAWN
	var alien=g.spawn(0,Vector3(3,0,12))
	g.strike(alien,9999)
	await physics_frame
	await physics_frame
	check(is_instance_valid(alien.b) and alien.b in g.bodies,"body stays")
	check(g.ray(Vector3(3,0.5,14),Vector3(3,0.5,10),7).is_empty(),"bullets pass over a body")
	for n in range(30): g.strike(g.spawn(0,Vector3(3,0,12)),9999)
	for n in range(50): g.add_stain(Vector3(3,0,12),1.0)
	check(g.bodies.size()==g.MAX_BODIES and g.stains.size()==g.MAX_STAINS,"old bodies and stains are removed")

# Play the whole teleporter objective: find, plant, survive the blast, unlock the exit.
func check_teleporter():
	var base=g.tele_model.base.position
	var start=g.grid_point(g.SPAWN)
	for place in [g.dynamite.position,base,g.EXIT]:
		check(not g.grid.get_id_path(start,g.grid_point(place)).is_empty(),"path to %s" % place)
	g.player.position=base+Vector3(0,0,1.5)
	g.use()
	check(g.tele.state=="active","cannot plant without dynamite")
	# Aliens arrive on a timer and stop at the limit.
	g.player.position=g.SPAWN
	for e in g.enemies: e.b.position=Vector3(-9.5,0,-8)
	var before=g.enemies.size()
	for n in range(6):
		g.immune=100.0
		g.update_teleporter(9.0)
	check(g.enemies.size()==before+3,"three aliens at most from the teleporter")
	for e in g.enemies.duplicate(): g.strike(e,9999)
	check(g.enemies.is_empty() and not g.gate.visible,"exit stays shut while the teleporter runs")
	g.immune=0.0
	g.player.position=g.dynamite.position
	g.use()
	check(g.has_dynamite,"dynamite picked up")
	g.player.position=base+Vector3(0,0,1.5)
	g.use()
	check(g.tele.state=="planted","dynamite planted")
	var near=g.spawn(0,base+Vector3(1.5,0,0))
	var walled=g.spawn(0,Vector3(-2,0,-1.9))
	g.player.position=g.SPAWN
	await physics_frame
	await physics_frame
	g.update_teleporter(5.0)
	check(g.tele.state=="destroyed" and not g.tele_model.live.visible,"teleporter destroyed")
	check(not g.enemies.has(near),"blast kills a close alien")
	check(g.enemies.has(walled) and walled.hp==walled.hp_max,"walls stop the blast")
	check(g.health==100,"distant player is safe")
	# A shot barrel explodes and hurts a player who stands next to it.
	var barrel=g.barrels[0]
	g.player.position=barrel.position+Vector3(-0.8,-barrel.position.y,2.6)
	await physics_frame
	await physics_frame
	g.yaw=0.0
	g.update_camera(1.0)
	g.camera.look_at(barrel.position,Vector3.UP)
	g.cooldown=0.0
	g.fire()
	check(g.barrels.size()==3 and g.health<100 and g.state=="play","barrel blast hurts a close player")
	g.health=100
	g.player.position=g.SPAWN

func _initialize():
	call_deferred("run")

func run():
	g=preload("res://main.gd").new()
	g.testing=true
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	check(g.state=="menu","boot")
	check_menus()
	g.selected=0
	g.unlocked=0
	g.confirm()
	check(g.state=="brief","mission briefing")
	await process_frame
	g.confirm()
	await physics_frame
	await process_frame
	for i in range(6): g.step(1.0/60.0)
	g.knock()
	check(not g.echo.arm("boom"),"a burst cannot replace a pending knock")
	check(not g.echo.tick(1.99),"no early echo")
	g.set_mode("pause")
	var prev=g.echo.remaining
	g._physics_process(0.1)
	check(g.echo.remaining==prev,"pause freezes the timer")
	g.set_mode("play")
	g.step(0.02)
	check(g.echo.side==0 and g.enemies[0].lure>0,"echo attracts a hunter")
	check(not g.echo.tick(5.0) and not g.echo.arm("shot",true),"replays do not propagate")
	g.damage(200)
	await process_frame
	check(g.state=="dead","death")
	g.confirm()
	await physics_frame
	check(g.health==100 and g.echo.remaining==0.0,"retry restores vitals")
	g.step(0.02)
	await physics_frame
	await physics_frame
	var victim=g.enemies[0]
	# Fire down the center of the camera at a close target, without manual damage.
	g.camera.look_at(victim.b.position+Vector3.UP*0.8,Vector3.UP)
	g.fire()
	check(victim.hp<victim.hp_max,"camera and muzzle traces hit the target")
	check(g.ammo[0]==11,"pistol subtracts one round")
	g.begin_reload()
	for i in range(68): g.step(1.0/60.0)
	check(g.ammo[0]==12,"reload refills magazine")
	# Cover must block a real shot, even if the character and target are aligned.
	g.player.position=Vector3(-6,0,9)
	victim.b.position=Vector3(-6,0,1)
	await physics_frame
	await physics_frame
	g.update_camera(1.0)
	g.camera.look_at(victim.b.position+Vector3.UP*0.8,Vector3.UP)
	var before=victim.hp
	g.fire()
	check(victim.hp==before,"solid cover intercepts bullets")
	g.start_stage(1)
	await physics_frame
	g.ammo[1]=1
	g.begin_reload()
	g.select_gun(0)
	check(g.reload==0 and g.ammo[1]==1,"switching cancels reload")
	for i in range(300):
		g.step(1.0/60.0)
		if i%30==0: await physics_frame
	check(g.enemies[0].b.position.z>7,"hunter navigates toward player")
	check(g.health<100,"hunter strikes after telegraph")
	g.start_stage(0)
	await physics_frame
	for e in g.enemies: e.b.queue_free()
	g.enemies.clear()
	g.tele.state="destroyed"
	var plug=g.spawn(1,Vector3(5,0,8))
	plug.stun=99.0
	var runner=g.spawn(0,Vector3(5,0,4))
	for i in range(420):
		g.immune=9.0
		g.step(1.0/60.0)
		if i%4==0: await physics_frame
	check(runner.b.position.distance_to(g.SPAWN)<3.0,"a still alien does not plug the corridor")
	g.start_stage(0)
	await physics_frame
	g.save_path="user://salt_test_%d.cfg" % Time.get_ticks_usec()
	for i in range(6):
		if i>0: g.confirm()
		await physics_frame
		await process_frame
		check(g.stage==i and g.state=="play","start sector %d" % i)
		check_camera_at_walls(i)
		var start=g.grid_point(g.player.position)
		if i==0:
			await check_blast_side_effects()
			await check_weapons()
			await check_weapon_edges()
			g.start_stage(0)
			await physics_frame
			await check_pursuit()
			await check_animation_states()
			await check_footwork_and_hits()
			await check_threats()
			await check_reloads()
			g.start_stage(0)
			await physics_frame
			await check_medkits_and_bodies()
			await check_teleporter()
		for obj in g.panels+[g.gate]:
			var loc=obj.position if obj!=g.gate else g.EXIT
			check(not g.grid.get_id_path(start,g.grid_point(loc)).is_empty(),"connected objective %d" % i)
		if i==5:
			var core=g.enemies[0]
			g.strike(core,2000)
			check(core.hp==core.hp_max,"final shield rejects damage")
		if i in [1,2,3]:
			for step in range(2):
				g.player.position=g.target_pos()
				g.use()
			g.player.position=g.SPAWN
			for tick in range(60*12):
				if g.tele_task()=="": break
				g.immune=9.0
				g.step(1.0/60.0)
			check(g.tele_task()=="","dynamite destroys the teleporter in %d" % i)
		for p in g.panels:
			g.player.position=p.position
			g.use()
			await physics_frame
			await process_frame
		check(g.panel_no==g.panels.size(),"panels in %d" % i)
		g.player.position=g.EXIT
		g.use()
		check(g.state=="play","cannot leave with active enemies")
		g.player.position=g.SPAWN
		g.step(0.016)
		if i==5:
			g.enemies[0].spit=0
			g.enemies[0].wake=0
			g.step(0.016)
			check(g.markers.any(func(m): return m.attack),"boss area warning")
		# Aim each weapon via the camera at close range. Keep the rest of the
		# progression test independent of damage tuning and visual assets.
		if i in [2,3,5]:
			var target=g.enemies[0]
			for e in g.enemies:
				if e.kind in g.Data.BOSSES: target=e
			for e in g.enemies:
				if e!=target: e.b.position=Vector3(-9,0,13)
			g.player.position=target.b.position+Vector3(0,0,2.8 if i==3 else 5.0)
			await physics_frame
			await physics_frame
			g.update_camera(1.0)
			g.camera.look_at(target.b.position+Vector3.UP,Vector3.UP)
			if i==3:
				# Let the same stationary target absorb all four calibration shots.
				target.hp=400
			g.immune=100.0
			for n in range(5):
				g.select_gun(n)
				g.cooldown=0
				var initial=target.hp
				g.fire()
				for tick in range(40): g.update_rockets(1.0/60.0)
				check(target.hp<initial,"weapon %d hit in sector %d" % [n+1,i+1])
				if target.hp<=0: break
			if i in [2,5]:
				var rounds=0
				while g.enemies.has(target) and rounds<120:
					g.cooldown=0
					if g.ammo[g.weapon]==0:
						g.begin_reload()
						g.reload=0.01
						g.step(0.02)
					g.fire()
					rounds+=1
				check(target.phase and not g.enemies.has(target),"boss threshold and defeat through gunfire")
		var guard=25
		while not g.enemies.is_empty() and guard>0:
			guard-=1
			var e=g.enemies[0]
			g.strike(e,roundi(e.hp_max*0.6))
			if g.enemies.has(e): g.strike(e,9999)
		check(g.enemies.is_empty() and g.gate.visible,"all waves and exit %d" % i)
		g.player.position=g.EXIT
		g.use()
		await process_frame
		print("Sector ",i+1," cleared: ",g.kills," hostiles")
		if i<5: check(g.state=="brief" and g.unlocked==i+1,"next chapter saved")
	check(g.state=="ending" and g.completed,"ending")
	g.confirm()
	await process_frame
	check(g.state=="credits","credits")
	g.confirm()
	g.unlocked=0
	g.completed=false
	g.read_progress()
	check(g.unlocked==5 and g.completed and g.state=="menu","save readback and replay")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	await create_timer(0.85).timeout
	print("Salt Relay / ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
