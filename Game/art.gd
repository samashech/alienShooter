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

func build(parent,level,info):
	var hue=info.accent
	var outside=level in [0,2,4]
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("E7C09C") if outside else Color("253C4F")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("D2E4F5")
	env.ambient_light_energy=0.58 if outside else 0.44
	env.fog_enabled=true
	env.fog_light_color=Color("E8CDA9") if outside else Color("50778A")
	env.fog_density=0.008 if outside else 0.011
	world.environment=env
	parent.add_child(world)
	var sun=DirectionalLight3D.new()
	parent.add_child(sun)
	sun.rotation_degrees=Vector3(-49,-37,0)
	sun.light_color=Color("FFE0B1") if outside else Color("C7EBF7")
	sun.light_energy=1.06 if outside else 0.82
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=52
	if level==0: night(parent,env,sun)
	solid(parent,Vector3(0,-0.2,0),Vector3(26,0.4,34),"716D66" if outside else "3F5360","concrete_floor_worn_001")
	# Deck expansion joints, running lights and lane paint.
	for z in range(-16,17,4):
		box(parent,0,0.005,z,25,0.01,0.04,DARK)
	for x in range(-12,13,4):
		box(parent,x,0.007,0,0.035,0.01,33,DARK)
	var corridors=info.has("walls")
	for side in [-1,1]:
		if not corridors:
			box(parent,side*2.4,0.013,0,0.105,0.012,32,hue)
			for z in range(-15,16,3):
				box(parent,side*2.68,0.013,z,0.25,0.01,0.93,BONE)
		solid(parent,Vector3(side*13,3,0),Vector3(1,6,34),DARK,"concrete_wall_006")
		solid(parent,Vector3(0,3,side*17),Vector3(26,6,1),PLATE,"concrete_wall_006")
		# Pillars and doors stick out from the walls, so collision starts at their front face.
		blocker(parent,Vector3(side*12.6,3,0),Vector3(1.8,6,34))
		blocker(parent,Vector3(0,3,side*16.65),Vector3(26,6,1.7))
		for y in [1.0,4.7]:
			box(parent,side*12.41,y,0,0.2,0.34,33,hue if y<2 else INK)
		for z in range(-15,16,5):
			box(parent,side*12.21,2.9,z,0.6,5.8,0.55,STEEL)
			box(parent,side*11.86,3.35,z,0.12,0.86,0.16,ICE if z==0 else "FFF0BD",true)
		for y in [4.2,4.7,5.3]:
			part(parent,Vector3(11.55*side,y,0),Vector3(0.36,33,0.36),hue if y==4.7 else STEEL,"rod").rotation.x=PI/2
		for z in [-12,-4,4,12]:
			box(parent,side*10.9,4.0,z,3.4,0.18,0.27,INK)
			box(parent,side*10.7,3.86,z,1.85,0.11,0.14,"FFF1C7",true)
		for i in range(7):
			box(parent,-12+i*4,3,side*16.39,0.12,6,0.2,DARK)
		box(parent,0,4.74,side*16.34,25,0.14,0.12,hue)
		for z in [-1,1]:
			box(parent,side*2.3,2.06,16.1*z,0.36,4.1,0.6,INK)
		box(parent,0,2.0,16.3*side,4.35,4.0,0.32,INK)
		for j in range(10):
			box(parent,0,0.21+j*0.38,16.08*side,4.10,0.31,0.10,STEEL)
	# Added structural depth over the walls, with distinctive landmarks.
	if corridors: interior(parent,info)
	elif outside:
		for k in range(13):
			var h=3+(k*17+level*3)%9
			box(parent,-24+4*k,h*0.5,-20-(k%3),3.5,h,3.8,"795F56")
		for k in [-1,1]:
			for j in range(3):
				part(parent,Vector3(k*(8+j),6,-19),Vector3(0.85,13+(j%2)*3,0.85),DARK,"rod")
			box(parent,k*9,9,-18,4.3,0.6,0.5,hue)
	else:
		box(parent,0,7.6,0,26,0.4,34,INK)
		for z in range(-15,16,5):
			box(parent,0,6.2,z,25,0.42,0.45,STEEL)
			box(parent,0,5.96,z,10,0.09,0.18,hue,true)
	for side in [-1,1]:
		if level in [1,5]:
			for z in [-9,9]:
				var pipe=part(parent,Vector3(side*11.95,3.0,z),Vector3(3.5,0.52,3.5),INK,"rod")
				pipe.rotation.z=PI/2
				part(parent,Vector3(side*11.63,3.0,z),Vector3(2.9,1,2.9),hue,"ring",true).rotation.z=PI/2
		if level==4:
			box(parent,side*12,2.41,0,0.32,2.3,31,"BE6A3F")
			for z in range(-14,15,3):
				box(parent,side*11.81,2.6,z,0.12,0.91,2.48,"FFD080",true)
		if level==3:
			for z in range(-12,13,3):
				for j in range(3):
					box(parent,side*12.1,1.8+0.68*j,z,0.42,0.55,2.7,"8A94AA")
	if level==2:
		box(parent,0,8,-6,25,0.73,1.8,hue)
		for i in [-1,1]:
			box(parent,i*1.45,6.4,-6,0.13,3.0,0.13,INK)
		box(parent,0,4.91,-6,3.8,0.38,0.65,GOLD)
	if not corridors: sign_text(parent,"0%d   /   %s" % [level+1,info.title.to_upper()],Vector3(0,5.3,-16.05),0.72,"F4E1B6")
	for v in info.cover:
		var w=v[2]
		var d=v[3]
		var block=solid(parent,Vector3(v[0],1.11,v[1]),Vector3(w,2.22,d),PLATE,"metal_plate")
		for side in [-1,1]:
			box(block,0,0.3,side*d*0.5,w,0.27,0.04,hue)
			box(block,w*0.5*side,0.3,0,0.04,0.27,d,hue)
			for dir in [-1,1]:
				box(block,(w-0.16)*side/2,0,(d-0.16)*dir/2,0.22,2.29,0.22,INK)
		for i in range(1,w*2):
			for side in [-1,1]:
				box(block,-w*0.5+i*0.5,-0.37,side*d*0.5,0.12,1.0,0.10,DARK)
		box(block,0,1.14,0,w,0.08,d,STEEL)
	var gate=point(parent,Vector3(0,0,-15.9))
	box(gate,0,4.18,0,5.0,0.2,0.15,ICE,true)
	for i in [-1,1]: box(gate,2.2*i,2.1,0,0.12,4.2,0.16,ICE,true)
	sign_text(gate,"EXIT",Vector3(0,2.1,0.06),0.57,ICE)
	return gate

# Sector 1 after dark: weak ambient light and drifting haze.
func night(parent,env,sun):
	env.background_color=Color("0D1420")
	env.ambient_light_color=Color("6E87A8")
	env.ambient_light_energy=0.9
	env.fog_light_color=Color("131C2A")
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
	sun.light_color=Color("8FA9D6")
	sun.light_energy=0.16
	sun.light_volumetric_fog_energy=0.4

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
		lamp.light_color=Color("FFC98A")
		lamp.light_energy=10.0
		lamp.spot_range=6.0
		lamp.spot_angle=66.0
		lamp.shadow_enabled=true
		if i%3==1: flicker(lamp)
	sign_text(parent,"<   STORES",Vector3(-6,2.5,-9.97),0.4,RED)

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
	glow_light(live,Vector3(0,1.4,0),"4CFF6A",5.0,7.0)
	return {"base":base,"live":live}

func dynamite(parent,at):
	var bundle=point(parent,at)
	for x in [-0.09,0.0,0.09]:
		part(bundle,Vector3(x,0.2 if x==0.0 else 0.1,0),Vector3(0.09,0.42,0.09),"D8261C","rod").rotation.x=PI/2
	box(bundle,0,0.13,0,0.32,0.2,0.05,INK)
	glow_light(bundle,Vector3(0,0.7,0),"FF5040",1.6,2.5)
	return bundle

func explosion(parent,at):
	var root=point(parent,at+Vector3.UP*0.8)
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
	part(parent,Vector3(at.x,0.012,at.z),Vector3(4.2,0.01,4.2),"0A0A0A","rod")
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
	rim.light_energy=0.7
	rim.omni_range=2.4
	rim.light_volumetric_fog_energy=0.0
	var torch=SpotLight3D.new()
	parent.add_child(torch)
	# Ahead of the gun barrel, so the weapon does not shadow the beam.
	torch.position=Vector3(0.2,0.12,-1.5)
	torch.light_color=Color("FFF3DC")
	torch.light_energy=9.0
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

# Scale, turn and grip point bring each downloaded gun to real size, pointing along -Z.
const GUN_MODELS=[
	{"file":"pistol","scale":0.155,"turn":PI/2,"grip":Vector3(-0.1,-0.1,0)},
	{"file":"shotgun","scale":1.35,"turn":0.0,"grip":Vector3(0,-0.02,0.1)},
	{"file":"rifle","scale":1.15,"turn":0.0,"grip":Vector3(0,-0.06,0.08)},
	{"file":"launcher","scale":0.45,"turn":PI/2,"grip":Vector3(-0.45,0.0,0)}
]

func model(parent,file):
	var scene=load("res://assets/models/%s.glb" % file).instantiate()
	parent.add_child(scene)
	return scene

func player_of(scene):
	return scene.find_children("*","AnimationPlayer",true,false)[0]

# Play a looping clip, or keep it running if it is already playing.
func animate(anim,clip,speed):
	anim.speed_scale=speed
	if anim.current_animation==clip: return
	anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	anim.play(clip,0.15)

func human(body):
	var n=point(body)
	var soldier=model(n,"soldier")
	soldier.rotation.y=PI
	var anim=player_of(soldier)
	var skeleton=soldier.find_children("*","Skeleton3D",true,false)[0]
	# Pose the aiming stance once, so each gun can be lined up with the hand that holds it.
	anim.play(SOLDIER+"Idle_Gun_Pointing")
	anim.seek(0.0,true)
	var hand=BoneAttachment3D.new()
	skeleton.add_child(hand)
	hand.bone_name="Wrist.R"
	var hand_pose=skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("Wrist.R"))
	var guns=[]
	for info in GUN_MODELS:
		var gun=model(hand,info.file)
		var wanted=Transform3D(body.global_basis*Basis(Vector3.UP,info.turn),hand_pose.origin).scaled_local(Vector3.ONE*info.scale)
		gun.transform=hand_pose.affine_inverse()*wanted*Transform3D(Basis(),-info.grip)
		guns.append(gun)
	skeleton.set_meta("facing",body)
	var bend=preload("res://aim_pitch.gd").new()
	skeleton.add_child(bend)
	var arms=point(body,Vector3(0,1.4,0))
	return {"model":n,"anim":anim,"arms":arms,"guns":guns,"bend":bend}

const SOLDIER="CharacterArmature|"
# Per species: model file, height in metres before the species scale, and skin tint.
const ALIENS=[
	["brute",1.15,"FFFFFF"],["stalker",1.75,"FFFFFF"],["brute",1.45,"C8C0A0"],
	["stalker",1.75,"FF9A80"],["brute",1.55,"B8B8C8"],["brute",1.6,"D07868"]
]
# Model height, how far its origin sits above its feet, and the turn that makes it face -Z.
const ALIEN_SHAPES={"brute":[10.0,4.8,PI],"stalker":[6.15,2.3,0.0]}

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
	animate(anim,"Walk",0.2)
	# Start each alien at a different point, so a group does not move in step.
	anim.seek(randf()*anim.current_animation_length)
	var warn=part(body,Vector3(0,0.046,0),Vector3(2.6,1,2.6),RED,"ring",true)
	warn.hide()
	return {"model":n,"anim":anim,"warn":warn}
