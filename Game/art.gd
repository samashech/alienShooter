extends RefCounted

# Reuse geometry and materials across the kit. Local forward is -Z.
const INK="152132"
const DARK="212E3C"
const PLATE="384A56"
const STEEL="607783"
const BONE="DBD7BF"
const ORANGE="FF6A2F"
const GOLD="FFBB4E"
const ICE="68F7F1"
const RED="FF4D44"
var soft:GradientTexture2D
var materials={}
var meshes={}
func material(c, lit=false):
	var key=str(c)+str(lit)
	if key not in materials:
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(c)
		mat.roughness=0.76
		if lit:
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[key]=mat
	return materials[key]

func point(parent,p=Vector3.ZERO):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=p
	return n

func part(parent,p,size,c,kind="box",lit=false):
	if kind not in meshes:
		var mesh
		if kind=="box":
			mesh=BoxMesh.new()
		elif kind=="round":
			mesh=SphereMesh.new()
			mesh.radial_segments=10
			mesh.rings=5
		elif kind=="ring":
			mesh=TorusMesh.new()
			mesh.inner_radius=0.46
			mesh.outer_radius=0.5
			mesh.rings=32
			mesh.ring_segments=5
		else:
			mesh=CylinderMesh.new()
			mesh.height=1.0
			mesh.radial_segments=10
			if kind=="spike":
				mesh.top_radius=0.025
		meshes[kind]=mesh
	var m=MeshInstance3D.new()
	m.mesh=meshes[kind]
	m.material_override=material(c,lit)
	m.scale=size
	m.position=p
	if lit: m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func box(parent,x,y,z,w,h,d,c,lit=false):
	return part(parent,Vector3(x,y,z),Vector3(w,h,d),c,"box",lit)

func sign_text(parent,txt,p,sz,c):
	var s=Label3D.new()
	s.position=p
	s.text=txt
	s.font_size=64
	s.pixel_size=sz/64.0
	s.modulate=Color(c)
	s.outline_size=0
	s.font=preload("res://assets/fonts/StardosStencil-Bold.ttf")
	parent.add_child(s)
	return s

# Collision without a mesh. Stops the player, bullets and the camera.
func blocker(parent,at,size):
	var wall=StaticBody3D.new()
	parent.add_child(wall)
	wall.position=at
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	wall.add_child(shape)
	return wall

func solid(parent,at,size,color,surface):
	var wall=blocker(parent,at,size)
	part(wall,Vector3.ZERO,size,color).material_override=textured(surface,color)
	return wall

# A photographed surface, tinted by the sector color and projected from world space.
func textured(surface,color):
	var key=surface+color
	if key not in materials:
		var file="res://assets/textures/"+surface
		var mat=StandardMaterial3D.new()
		mat.albedo_texture=load(file+"_Diffuse.jpg")
		mat.albedo_color=Color(color).lerp(Color.WHITE,0.8)
		mat.normal_enabled=true
		mat.normal_texture=load(file+"_nor_gl.jpg")
		# One packed image: red is ambient occlusion, green roughness, blue metal.
		var packed=load(file+"_arm.jpg")
		mat.ao_enabled=true
		mat.ao_texture=packed
		mat.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.roughness_texture=packed
		mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.metallic=1.0
		mat.metallic_texture=packed
		mat.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		mat.uv1_triplanar=true
		mat.uv1_world_triplanar=true
		mat.uv1_scale=Vector3.ONE*0.4
		materials[key]=mat
	return materials[key]

func build(parent,info):
	var hue=info.accent
	atmosphere(parent,info.mood)
	# Painting this takes over half a second. Do it while loading, not at the first kill.
	blood_texture()
	solid(parent,Vector3(0,-0.2,0),Vector3(26,0.4,34),"3F5360",info.floor)
	for side in [-1,1]:
		solid(parent,Vector3(side*13,3,0),Vector3(1,6,34),DARK,"concrete_wall_006")
		solid(parent,Vector3(0,3,side*17),Vector3(26,6,1),PLATE,"concrete_wall_006")
		# Pillars and doors stick out from the walls, so collision starts at their front face.
		blocker(parent,Vector3(side*12.6,3,0),Vector3(1.8,6,34))
		blocker(parent,Vector3(0,3,side*16.65),Vector3(26,6,1.7))
		box(parent,side*12.41,1.0,0,0.2,0.34,33,hue)
		for z in range(-15,16,5):
			box(parent,side*12.21,2.9,z,0.6,5.8,0.55,STEEL)
			box(parent,side*11.86,3.35,z,0.12,0.86,0.16,ICE if z==0 else "FFF0BD",true)
		for z in [-12,-4,4,12]:
			box(parent,side*10.9,4.0,z,3.4,0.18,0.27,INK)
			box(parent,side*10.7,3.86,z,1.85,0.11,0.14,"FFF1C7",true)
		for i in range(7):
			box(parent,-12+i*4,3,side*16.39,0.12,6,0.2,DARK)
		for x in [-2.3,2.3]:
			box(parent,x,2.06,16.1*side,0.36,4.1,0.6,INK)
		box(parent,0,2.0,16.3*side,4.35,4.0,0.32,INK)
		for j in range(10):
			box(parent,0,0.21+j*0.38,16.08*side,4.10,0.31,0.10,STEEL)
	interior(parent,info)
	var gate=point(parent,Vector3(0,0,-15.9))
	box(gate,0,3.98,0,5.0,0.2,0.15,ICE,true)
	for i in [-1,1]: box(gate,2.2*i,2.1,0,0.12,4.2,0.16,ICE,true)
	sign_text(gate,"EXIT",Vector3(0,2.1,0.06),0.57,ICE)
	return gate

# A dark interior: weak fill light and drifting haze, in the sector's own colors.
func atmosphere(parent,mood):
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(mood.air).darkened(0.3)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(mood.ambient)
	env.ambient_light_energy=0.9
	env.fog_enabled=true
	env.fog_light_color=Color(mood.air)
	env.fog_density=0.012
	env.volumetric_fog_enabled=true
	env.volumetric_fog_density=0.016
	env.volumetric_fog_albedo=Color("C4CCD6")
	env.volumetric_fog_length=45.0
	env.sdfgi_enabled=true
	env.sdfgi_use_occlusion=true
	env.ssao_enabled=true
	env.glow_enabled=true
	env.glow_hdr_threshold=0.85
	env.glow_intensity=0.5
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	world.environment=env
	parent.add_child(world)

const CEILING=4.1

func prop(parent,file,at,scale_by=1.0):
	var scene=load("res://assets/props/%s/%s.gltf" % [file,file]).instantiate()
	parent.add_child(scene)
	scene.position=at
	scene.scale=Vector3.ONE*scale_by
	return scene

# Walls, ceiling, clutter and lamps for a sector made of corridors.
func interior(parent,info):
	solid(parent,Vector3(0,CEILING+0.2,0),Vector3(26,0.4,34),DARK,"concrete_wall_006")
	for w in info.walls:
		solid(parent,Vector3(w[0],CEILING/2,w[1]),Vector3(w[2],CEILING,w[3]),STEEL,w[4])
		box(parent,w[0],0.09,w[1],w[2]+0.06,0.18,w[3]+0.06,INK)
	for c in info.crates:
		blocker(parent,Vector3(c[0],0.6,c[1]),Vector3(1.3,1.2,0.8))
		for layer in range(3):
			# The file holds an open and a closed crate side by side. Keep the closed one.
			var crate=prop(parent,"old_military_crate",Vector3(c[0]+0.75,layer*0.4,c[1]),1.5)
			for piece in crate.find_children("*_b","MeshInstance3D",true,false): piece.hide()
	for i in range(info.lamps.size()):
		var at=info.lamps[i]
		prop(parent,"hanging_industrial_lamp",Vector3(at[0],CEILING,at[1]))
		var lamp=SpotLight3D.new()
		parent.add_child(lamp)
		lamp.position=Vector3(at[0],CEILING-1.4,at[1])
		lamp.rotation_degrees.x=-90
		lamp.light_color=Color(info.mood.lamp)
		lamp.light_energy=10.0
		lamp.spot_range=6.0
		lamp.spot_angle=66.0
		lamp.shadow_enabled=true
		if i%3==1: flicker(lamp)
	for s in info.signs:
		sign_text(parent,s[0],Vector3(s[1],2.5,s[2]),0.4,RED).rotation_degrees.y=s[3]

func barrel(parent,at):
	var body=blocker(parent,at+Vector3.UP*0.44,Vector3(0.56,0.88,0.56))
	body.set_meta("barrel",true)
	prop(body,"Barrel_01",Vector3.DOWN*0.44)
	return body

func glow_light(parent,at,color,energy,reach):
	var light=OmniLight3D.new()
	parent.add_child(light)
	light.position=at
	light.light_color=Color(color)
	light.light_energy=energy
	light.omni_range=reach
	return light

# A see-through, self-lit shape for energy and fire.
func energy(parent,at,size,color,kind,alpha):
	var mesh=part(parent,at,size,color,kind,true)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color=Color(Color(color),alpha)
	mesh.material_override=mat
	return mesh

# The metal base stays after the blast. Everything under "live" disappears.
func teleporter(parent,at):
	var base=point(parent,at)
	part(base,Vector3(0,0.06,0),Vector3(2.6,0.12,2.6),INK,"rod")
	part(base,Vector3(0,0.13,0),Vector3(2.7,1.6,2.7),STEEL,"ring")
	for i in range(6):
		var arm=point(base)
		arm.rotation.y=i*PI/3
		box(arm,0,0.16,1.15,0.24,0.32,0.34,STEEL)
	var live=point(base)
	energy(live,Vector3(0,1.5,0),Vector3(1.7,2.8,1.7),"3CFF5A","rod",0.16)
	energy(live,Vector3(0,1.6,0),Vector3(0.9,3.0,0.9),"9CFFB0","rod",0.22)
	part(live,Vector3(0,0.15,0),Vector3(2.1,1,2.1),"5CFF78","ring",true)
	# With shadows, the glow stays in its room.
	glow_light(live,Vector3(0,1.4,0),"4CFF6A",2.6,7.0).shadow_enabled=true
	return {"base":base,"live":live}

func dynamite(parent,at):
	var bundle=point(parent,at)
	for x in [-0.09,0.0,0.09]:
		part(bundle,Vector3(x,0.2 if x==0.0 else 0.1,0),Vector3(0.09,0.42,0.09),"D8261C","rod").rotation.x=PI/2
	box(bundle,0,0.13,0,0.32,0.2,0.05,INK)
	glow_light(bundle,Vector3(0,0.7,0),"FF5040",1.6,2.5)
	return bundle

func medkit(parent,at):
	var kit=point(parent,at)
	box(kit,0,0.16,0,0.46,0.3,0.32,"E8E6DC")
	box(kit,0,0.33,0,0.16,0.03,0.05,INK)
	for side in [-1,1]:
		box(kit,0,0.16,0.162*side,0.2,0.07,0.01,"E02A20",true)
		box(kit,0,0.16,0.162*side,0.07,0.2,0.01,"E02A20",true)
	glow_light(kit,Vector3(0,0.6,0),"FFFFFF",0.8,1.8)
	return kit

# One splatter image, drawn once: a ragged pool with drops thrown around it.
var blood_image
func blood_texture():
	if blood_image: return blood_image
	var size=256
	var rng=RandomNumberGenerator.new()
	rng.seed=41
	var drops=[]
	for i in range(16): drops.append([Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0,42),rng.randf_range(16,34)])
	for i in range(46): drops.append([Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(55,118),rng.randf_range(1.5,7)])
	var image=Image.create(size,size,true,Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var here=Vector2(x,y)-Vector2.ONE*size/2.0
			var cover=0.0
			for d in drops: cover=maxf(cover,clampf((d[1]-here.distance_to(d[0]))/2.0,0,1))
			image.set_pixel(x,y,Color(0.32,0.012,0.008,cover*0.93))
	image.generate_mipmaps()
	blood_image=ImageTexture.create_from_image(image)
	return blood_image

# Paint blood on whatever floor is within a few centimetres of this point.
# Turn the decal with "up" to put it on a wall.
func stain(parent,at,width,up=Vector3.UP):
	var decal=Decal.new()
	parent.add_child(decal)
	decal.texture_albedo=blood_texture()
	decal.size=Vector3(width,0.3,width)
	decal.position=at if up!=Vector3.UP else Vector3(at.x,0.05,at.z)
	decal.basis=Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,randf()*TAU)
	return decal

# A stream of burning gas, switched on and off with "emitting".
func fire(parent,amount,lifetime,size):
	var flames=CPUParticles3D.new()
	parent.add_child(flames)
	var ball=SphereMesh.new()
	ball.radius=0.17*size
	ball.height=0.34*size
	ball.radial_segments=8
	ball.rings=4
	flames.mesh=ball
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo=true
	flames.material_override=mat
	var colors=Gradient.new()
	colors.set_color(0,Color(1.0,0.75,0.3,0.55))
	colors.set_color(1,Color(0.7,0.08,0.0,0.0))
	flames.color_ramp=colors
	var growth=Curve.new()
	growth.max_value=3.0
	growth.add_point(Vector2(0,0.35))
	growth.add_point(Vector2(1,2.6))
	flames.scale_amount_curve=growth
	flames.amount=amount
	flames.lifetime=lifetime
	flames.gravity=Vector3.UP*1.5
	flames.local_coords=false
	flames.emitting=false
	return flames

# Flames rising from a burning alien.
func body_fire(parent,height):
	var flames=fire(parent,18,0.6,0.8)
	flames.position.y=height*0.5
	flames.direction=Vector3.UP
	flames.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius=0.35
	flames.initial_velocity_min=0.8
	flames.initial_velocity_max=1.8
	return flames

func muzzle_flash(parent,at,color):
	var flash=point(parent,at)
	puff(flash,Vector3.ZERO,0.5,Color(color),true)
	puff(flash,Vector3.ZERO,0.16,Color.WHITE,true)
	# Kept dim on purpose: the machine gun repeats this eleven times a second.
	glow_light(flash,Vector3.ZERO,color,0.7,3.5)
	return flash

func rocket(parent,at,direction):
	var shell=point(parent,at)
	shell.look_at(at+direction,Vector3.RIGHT if absf(direction.y)>0.98 else Vector3.UP)
	part(shell,Vector3.ZERO,Vector3(0.11,0.5,0.11),PLATE,"rod").rotation.x=PI/2
	energy(shell,Vector3(0,0,0.34),Vector3(0.16,0.16,0.5),"FF9030","round",0.9)
	glow_light(shell,Vector3(0,0,0.4),"FF9030",3.0,5.0)
	return shell

# A gun on the floor, turning slowly so it catches the eye.
func gun_item(parent,at,number):
	var item=point(parent,at)
	var gun=model(point(item,Vector3(0,0.55,0)),GUN_MODELS[number].file)
	gun.scale=Vector3.ONE*GUN_MODELS[number].scale*1.2
	glow_light(item,Vector3(0,0.9,0),"FFD080",1.4,2.4)
	part(item,Vector3(0,0.03,0),Vector3(1.0,1,1.0),GOLD,"ring",true)
	item.create_tween().set_loops().tween_property(item,"rotation:y",TAU,4.0).from(0.0)
	return item

func ammo_box(parent,at):
	var item=point(parent,at)
	var crate=prop(item,"old_military_crate",Vector3(0.35,0,0),0.7)
	for piece in crate.find_children("*_b","MeshInstance3D",true,false): piece.hide()
	glow_light(item,Vector3(0,0.6,0),"A0FF90",1.0,1.8)
	return item

# Most of it leaves on the far side, in the direction of the shot.
# A soft round cloud that always faces the camera, for blood mist and muzzle flashes.
func puff(parent,at,width,color,glows):
	if soft==null:
		soft=GradientTexture2D.new()
		soft.gradient=Gradient.new()
		soft.gradient.set_color(0,Color.WHITE)
		soft.gradient.set_color(1,Color(1,1,1,0))
		soft.fill=GradientTexture2D.FILL_RADIAL
		soft.fill_from=Vector2(0.5,0.5)
		soft.fill_to=Vector2(1.0,0.5)
	var cloud=Sprite3D.new()
	parent.add_child(cloud)
	cloud.position=at
	cloud.texture=soft
	cloud.pixel_size=width/soft.width
	cloud.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	cloud.modulate=color
	cloud.shaded=not glows
	return cloud

# The graphics card prepares an effect the first time it is drawn, which froze the game at the
# first hit. So draw everything once, almost invisible, while the sector loads.
func warm_up(parent,at):
	for glows in [false,true]:
		var cloud=puff(parent,at,0.05,Color(1,1,1,0.01),glows)
		cloud.create_tween().tween_callback(cloud.queue_free).set_delay(0.5)
	blood_spray(parent,at+Vector3.DOWN*3.0,Vector3.DOWN,1)

# Blood flies on with the bullet, and some comes back towards the shooter. The second part
# is what the player sees, because the body hides the first.
func bleed(parent,at,direction,width):
	blood_spray(parent,at,direction)
	blood_spray(parent,at-direction*0.15,-direction,18)
	var mist=puff(parent,at-direction*0.25,0.5*width,Color(0.55,0.03,0.02,0.85),false)
	var fade=mist.create_tween().set_parallel()
	fade.tween_property(mist,"scale",Vector3.ONE*2.2,0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	fade.tween_property(mist,"modulate:a",0.0,0.28)
	fade.chain().tween_callback(mist.queue_free)

func blood_spray(parent,at,direction,amount=26):
	var spray=CPUParticles3D.new()
	parent.add_child(spray)
	spray.position=at
	spray.mesh=meshes["box"]
	spray.material_override=material("9A0D0A")
	spray.amount=amount
	spray.direction=(direction+Vector3.UP*0.35).normalized()
	spray.lifetime=0.5
	spray.one_shot=true
	spray.explosiveness=1.0
	spray.spread=38.0
	spray.initial_velocity_min=1.5
	spray.initial_velocity_max=6.5
	spray.scale_amount_min=0.02
	spray.scale_amount_max=0.06
	spray.finished.connect(spray.queue_free)
	spray.emitting=true

# Drop a dead alien away from the shot. "push" is the shot direction as the alien sees it.
func collapse(skin,kind,push=Vector3.BACK):
	skin.warn.hide()
	if skin.anim.has_animation("Death"):
		play_once(skin.anim,"Death",1.4)
		return
	skin.anim.pause()
	var tall=ALIENS[kind][0] in UPRIGHT
	var side=1.0 if push.x<0 else -1.0
	var axis=Vector3(push.z,0,-push.x).normalized() if tall and Vector2(push.x,push.z).length()>0.1 else (Vector3.RIGHT if tall else Vector3.BACK*side)
	var fall=skin.model.create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_property(skin.model,"quaternion",Quaternion(axis,PI/2),0.45)
	# Lift by half the body's thickness, so it lies on the floor and not in it.
	fall.tween_property(skin.model,"position:y",ALIENS[kind][1]*(0.13 if tall else 0.42),0.45)

func acid_ball(parent):
	var ball=point(parent)
	part(ball,Vector3.ZERO,Vector3(0.2,0.2,0.2),"B8E04A","round",true)
	puff(ball,Vector3.ZERO,0.9,Color(0.6,0.85,0.15,0.55),true)
	glow_light(ball,Vector3.ZERO,"A8E030",2.0,4.5)
	return ball

func splash(parent,at):
	var cloud=puff(parent,at+Vector3.UP*0.4,1.6,Color(0.6,0.85,0.15,0.6),true)
	var fade=cloud.create_tween().set_parallel()
	fade.tween_property(cloud,"scale",Vector3.ONE*1.8,0.35)
	fade.tween_property(cloud,"modulate:a",0.0,0.35)
	fade.chain().tween_callback(cloud.queue_free)

func explosion(parent,at):
	var root=point(parent,at)
	var light=glow_light(root,Vector3.ZERO,"FFA040",26.0,13.0)
	var ball=energy(root,Vector3.ZERO,Vector3.ONE,"FF9030","round",0.9)
	var sparks=CPUParticles3D.new()
	root.add_child(sparks)
	sparks.mesh=meshes["box"]
	sparks.material_override=material("FFC060",true)
	sparks.amount=60
	sparks.lifetime=0.9
	sparks.one_shot=true
	sparks.explosiveness=1.0
	sparks.spread=180.0
	sparks.initial_velocity_min=4.0
	sparks.initial_velocity_max=12.0
	sparks.scale_amount_min=0.03
	sparks.scale_amount_max=0.1
	sparks.emitting=true
	# Scorch the floor, unless the blast was high on a wall or the ceiling.
	if at.y<1.8: part(parent,Vector3(at.x,0.012,at.z),Vector3(4.2,0.01,4.2),"0A0A0A","rod")
	var tween=root.create_tween().set_parallel()
	tween.tween_property(ball,"scale",Vector3.ONE*5.5,0.35).set_ease(Tween.EASE_OUT)
	tween.tween_property(ball.material_override,"albedo_color:a",0.0,0.4)
	tween.tween_property(light,"light_energy",0.0,0.7)
	tween.chain().tween_interval(0.6)
	tween.chain().tween_callback(root.queue_free)

# A failing lamp: two quick drops, then steady for a while.
func flicker(lamp):
	var tween=lamp.create_tween().set_loops()
	for step in [[0.7,0.07],[10.0,0.09],[1.4,0.12],[10.0,2.6]]:
		tween.tween_property(lamp,"light_energy",step[0],0.03)
		tween.tween_interval(step[1])

func flashlight(parent):
	# A faint light behind the shoulder keeps the soldier from becoming a black cut-out.
	var rim=OmniLight3D.new()
	parent.add_child(rim)
	rim.position=Vector3(-0.7,0.9,1.0)
	rim.light_color=Color("9DB8E8")
	rim.light_energy=1.6
	rim.omni_range=2.4
	rim.light_volumetric_fog_energy=0.0
	var torch=SpotLight3D.new()
	parent.add_child(torch)
	# Ahead of the gun barrel, so the weapon does not shadow the beam.
	torch.position=Vector3(0.2,0.12,-1.5)
	torch.light_color=Color("FFF3DC")
	torch.light_energy=4.5
	# Slow falloff: near walls do not burn out and far ones still show.
	torch.spot_attenuation=0.45
	torch.light_volumetric_fog_energy=1.2
	torch.spot_range=26.0
	torch.spot_angle=25.0
	torch.spot_angle_attenuation=0.7
	# Fade slowly with distance: far walls stay visible without bleaching close aliens.
	torch.spot_attenuation=0.45
	torch.shadow_enabled=true

func terminal(parent,at):
	var panel=point(parent,at)
	box(panel,0,0.62,0,0.72,1.24,0.55,DARK)
	box(panel,0,1.13,0,0.9,0.66,0.68,GOLD)
	box(panel,0,1.2,0,0.93,0.21,0.70,"FFE5A5",true)
	part(panel,Vector3(0,0.06,0),Vector3(3.15,1,3.15),GOLD,"ring",true)
	return panel

func outlet(parent,at):
	var o=point(parent,at)
	part(o,Vector3(0,1,0),Vector3(0.49,2,0.49),DARK,"rod")
	for h in [0.4,1.4,1.85]:
		part(o,Vector3(0,h,0),Vector3(0.54,0.14,0.54),ICE,"rod",true)
	return o

# One row per gun in campaign.gd.
# scale, turn: bring the model to real size, pointing along -Z.
# grip, support: where the right and left hand hold it, in the model's own space.
# raised, lowered: where the right hand is, measured from the right shoulder.
# side_on: how far the chest turns away from the target, in radians.
const GUN_MODELS=[
	{"file":"pistol","scale":0.155,"turn":PI/2,"grip":Vector3(-0.1,-0.1,0),"support":Vector3(-0.1,-0.25,0),
		"support_offset":Vector3(-0.035,-0.01,0.0),"raised":Vector3(-0.15,-0.02,-0.36),"lowered":Vector3(-0.13,-0.24,-0.27),"side_on":0.0},
	{"file":"rifle","scale":1.15,"turn":0.0,"grip":Vector3(0,-0.06,0.08),"support":Vector3(0,-0.02,-0.1),
		"support_offset":Vector3(-0.03,-0.05,0.04),"raised":Vector3(-0.07,-0.07,-0.27),"lowered":Vector3(-0.1,-0.2,-0.22),"side_on":0.65},
	{"file":"launcher","scale":0.45,"turn":PI/2,"grip":Vector3(-0.45,0.0,0),"support":Vector3(-0.13,-0.05,0),
		"support_offset":Vector3(-0.03,-0.05,0.04),"raised":Vector3(-0.07,-0.13,-0.25),"lowered":Vector3(-0.1,-0.24,-0.2),"side_on":0.65},
	{"file":"rocket","scale":0.36,"turn":0.0,"grip":Vector3(0,-0.2,-0.2),"support":Vector3(0,-0.1,-0.75),
		"support_offset":Vector3(-0.03,-0.05,0.04),"raised":Vector3(-0.02,0.02,-0.22),"lowered":Vector3(-0.05,-0.1,-0.22),"side_on":0.55},
	{"file":"blaster","scale":0.42,"turn":PI/2,"grip":Vector3(-0.08,-0.08,0),"support":Vector3(-0.08,-0.14,0),
		"support_offset":Vector3(-0.035,-0.01,0.0),"raised":Vector3(-0.15,-0.03,-0.34),"lowered":Vector3(-0.13,-0.24,-0.27),"side_on":0.0}
]

# The front end of a gun model, in its own space.
func muzzle_of(gun,turn):
	var bounds=null
	for mesh in gun.find_children("*","MeshInstance3D",true,false):
		var box_here=gun.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
		bounds=box_here if bounds==null else bounds.merge(box_here)
	var tip=bounds.get_center()
	if turn==0.0: tip.z=bounds.position.z
	else: tip.x=bounds.end.x
	return tip

func model(parent,file):
	var scene=load("res://assets/models/%s.glb" % file).instantiate()
	parent.add_child(scene)
	return scene

func player_of(scene):
	return scene.find_children("*","AnimationPlayer",true,false)[0]

# Play a looping clip, or keep it running if it is already playing.
func animate(anim,clip,speed,blend=0.15):
	anim.speed_scale=speed
	if anim.current_animation==clip: return
	anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	anim.play(clip,blend)

# An alien that is not walking. The crawling model has no clip for standing.
func stand(anim):
	if anim.has_animation("Idle"): animate(anim,"Idle",1.0,0.3)
	else: animate(anim,"Walk",0.2)

# How far a planted foot travels per second in the Walk clip, per metre of height.
const ALIEN_STEP={"brute":0.82,"stalker":0.83,"runner":0.75,"hazmat":0.26,"hulk":1.83,"colossus":0.24}

# Match the clip to the ground speed, so the feet grip the floor.
func walk(anim,kind,speed,size):
	var info=ALIENS[kind]
	animate(anim,"Walk",clampf(speed/(ALIEN_STEP[info[0]]*info[1]*size),0.4,3.0))

# Play a clip once from the start, such as an attack.
func play_once(anim,clip,speed):
	anim.stop()
	anim.speed_scale=speed
	anim.play(clip,0.08)

# What the left hand carries in a reload, in real size and pointing along -Z.
func magazine(parent,weapon):
	var item=point(parent)
	match weapon:
		0: box(item,0,0,0,0.024,0.11,0.036,"2A2B2E")
		1:
			box(item,0,-0.02,0,0.024,0.17,0.058,"26282A")
			box(item,0,0.07,-0.004,0.016,0.014,0.044,"C79A3A")
		2:
			for piece in [[0.0,0.2,0.1,"8E1C14"],[-0.115,0.03,0.07,"3A3B3D"],[0.115,0.03,0.05,"B0A890"]]:
				part(item,Vector3(0,0,piece[0]),Vector3(piece[2],piece[1],piece[2]),piece[3],"rod").rotation.x=PI/2
		3:
			# The rocket is a loose piece of the launcher model.
			var launcher=model(item,"rocket")
			for piece in launcher.find_children("*","MeshInstance3D",true,false): piece.visible=piece.name=="Rocket"
			launcher.scale=Vector3.ONE*GUN_MODELS[3].scale
			launcher.position=-preload("res://reload.gd").PLANS[3].home*GUN_MODELS[3].scale
		4:
			box(item,0,0,0,0.04,0.05,0.09,"33343A")
			box(item,0,0,0,0.044,0.022,0.07,"B080FF",true)
	item.top_level=true
	item.hide()
	return item

# An empty magazine falls to the floor, turns over and stays for a while.
func drop_magazine(parent,weapon,from):
	var item=magazine(parent,weapon)
	item.show()
	item.global_transform=from
	var fall=item.create_tween().set_parallel()
	fall.tween_property(item,"global_position:y",0.03,sqrt(maxf(0.05,from.origin.y)/4.9)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_property(item,"rotation",Vector3(0,randf()*TAU,PI/2),sqrt(maxf(0.05,from.origin.y)/4.9))
	fall.chain().tween_interval(8.0)
	fall.chain().tween_callback(item.queue_free)

func human(body):
	var n=point(body)
	var soldier=model(n,"soldier")
	soldier.rotation.y=PI
	var anim=player_of(soldier)
	var skeleton=soldier.find_children("*","Skeleton3D",true,false)[0]
	# Pose the aiming stance once, so the arms know how a hand sits on a grip.
	anim.play(SOLDIER+"Idle_Gun_Pointing")
	anim.seek(0.0,true)
	var guns=[]
	var muzzles=[]
	for info in GUN_MODELS:
		var gun=model(n,info.file)
		gun.top_level=true
		guns.append(gun)
		muzzles.append(point(gun,muzzle_of(gun,info.turn)))
	var hold=preload("res://upper_body.gd").new()
	hold.remember(skeleton,body)
	for i in range(GUN_MODELS.size()): hold.magazines.append(magazine(n,i))
	hold.slide_home=guns[0].find_child("Slide",true,false).position
	skeleton.add_child(hold)
	# Flames live in the world, not on the hand, so they trail behind a moving soldier.
	var flame=fire(body,46,0.42,1.0)
	flame.top_level=true
	flame.direction=Vector3.FORWARD
	flame.spread=9.0
	flame.initial_velocity_min=13.0
	flame.initial_velocity_max=17.0
	var arms=point(body,Vector3(0,1.4,0))
	return {"model":n,"anim":anim,"arms":arms,"guns":guns,"muzzles":muzzles,"hold":hold,"flame":flame}

const SOLDIER="CharacterArmature|"
# Per species: model file, height in metres before the species scale, and skin tint.
const ALIENS=[
	["brute",1.15,"FFFFFF"],["stalker",1.95,"FFFFFF"],["brute",1.45,"C8C0A0"],
	["stalker",1.95,"FF9A80"],["brute",1.55,"B8B8C8"],["stalker",1.7,"E08070"],
	["runner",1.85,"FFFFFF"],["hazmat",1.85,"FFFFFF"],["hulk",1.71,"FFFFFF"],["colossus",1.9,"FFFFFF"]
]
# Model height, how far its origin sits above its feet, and the turn that makes it face -Z.
const ALIEN_SHAPES={"brute":[10.0,4.8,PI],"stalker":[2.42,0.0,PI],
	"runner":[1.87,0.0,PI],"hazmat":[1.92,0.0,PI],"hulk":[5.3,1.72,PI],"colossus":[24.0,0.15,PI]}
# These stand straight, so they fall over like a person. The others roll on their side.
const UPRIGHT=["stalker","runner","hazmat"]

func alien(body,kind):
	var info=ALIENS[kind]
	var shape=ALIEN_SHAPES[info[0]]
	var n=point(body)
	var creature=model(n,info[0])
	var size=info[1]/shape[0]
	creature.scale=Vector3.ONE*size
	creature.position.y=shape[1]*size
	creature.rotation.y=shape[2]
	if info[2]!="FFFFFF":
		for mesh in creature.find_children("*","MeshInstance3D",true,false):
			var tinted=mesh.get_active_material(0).duplicate()
			tinted.albedo_color=Color(info[2])
			mesh.material_override=tinted
	var anim=player_of(creature)
	stand(anim)
	# Start each alien at a different point, so a group does not move in step.
	anim.seek(randf()*anim.current_animation_length)
	var warn=part(body,Vector3(0,0.046,0),Vector3(2.6,1,2.6),RED,"ring",true)
	warn.hide()
	return {"model":n,"anim":anim,"warn":warn}
