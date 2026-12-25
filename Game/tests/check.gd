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
		if i==0: await check_teleporter()
		for obj in g.panels+[g.gate]:
			var loc=obj.position if obj!=g.gate else g.EXIT
			check(not g.grid.get_id_path(start,g.grid_point(loc)).is_empty(),"connected objective %d" % i)
		if i==5:
			var core=g.enemies[0]
			g.strike(core,2000)
			check(core.hp==core.hp_max,"final shield rejects damage")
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
		for e in g.enemies:
			for v in g.obstacles():
				var pos=e.b.position
				check(absf(pos.x-v[0])>=v[2]*0.5+0.4 or absf(pos.z-v[1])>=v[3]*0.5+0.4,"spawn overlaps cover sector %d at %s" % [i,pos])
		g.step(0.016)
		if i==5:
			g.enemies[0].cd=0
			g.enemies[0].wake=0
			g.step(0.016)
			check(g.markers.any(func(m): return m.attack),"boss area warning")
		# Aim each weapon via the camera at close range. Keep the rest of the
		# progression test independent of damage tuning and visual assets.
		if i in [2,3,5]:
			var target=g.enemies[0]
			for e in g.enemies:
				if e.kind>=4: target=e
			g.player.position=target.b.position+Vector3(0,0,2.8 if i==3 else 5.0)
			await physics_frame
			await physics_frame
			g.update_camera(1.0)
			g.camera.look_at(target.b.position+Vector3.UP,Vector3.UP)
			if i==3:
				# Let the same stationary target absorb all four calibration shots.
				target.hp=400
			for n in range(mini(4,i+1)):
				g.select_gun(n)
				g.cooldown=0
				var initial=target.hp
				g.fire()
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
