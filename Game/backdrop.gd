extends Node3D

# What stands behind the menus: a real corridor from the chosen sector, drawn live.
# Its light keeps failing. Every time it comes back, the creature is closer.
# Per sector: camera (x, z), species, and where the creature starts and ends (x, z).
const VIEWS=[
	[Vector2(4.7,8.2),1,Vector2(4.7,-1.5),Vector2(4.7,5.0)],
	[Vector2(-9.0,11.0),6,Vector2(-9.0,2.0),Vector2(-9.0,8.0)],
	[Vector2(1.0,-1.6),4,Vector2(1.0,-12.0),Vector2(1.0,-6.4)],
	[Vector2(0.0,-1.4),7,Vector2(0.0,-11.0),Vector2(0.0,-4.6)],
	[Vector2(-5.7,12.0),8,Vector2(-5.7,1.0),Vector2(-5.7,7.0)],
	[Vector2(0.0,6.6),9,Vector2(0.0,-7.0),Vector2(0.0,0.4)]
]
const STEPS=4
var game
var view
var camera:Camera3D
var creature:Node3D
var skin={}
var behind:OmniLight3D
var front:SpotLight3D
var closer=0
var left=5.0          # seconds until the light fails, or returns
var dark=false
var time=0.0

func setup(main,index):
	game=main
	view=VIEWS[index]
	var sector=game.Data.SECTORS[index]
	game.art.build(self,sector).hide()
	# The wall signs would show through the menu text.
	for sign_text in find_children("*","Label3D",true,false): sign_text.hide()
	camera=Camera3D.new()
	add_child(camera)
	camera.fov=48
	camera.current=true
	creature=game.art.point(self)
	var stats=game.Data.SPECIES[view[1]]
	creature.scale=Vector3.ONE*stats[4]
	skin=game.art.alien(creature,view[1])
	creature.rotation.y=PI
	# At the end the corridor is empty.
	creature.visible=not game.state in ["ending","credits"]
	if view[1]==4: skin.anim.seek(0.0)   # Both feet on the floor.
	behind=game.art.glow_light(self,Vector3.ZERO,sector.mood.lamp,5.0,11.0)
	behind.light_volumetric_fog_energy=1.6
	front=SpotLight3D.new()
	add_child(front)
	front.light_color=Color(sector.mood.lamp)
	front.spot_range=16.0
	front.spot_angle=34.0
	front.spot_attenuation=0.5
	front.shadow_enabled=true
	place()
	_process(0.0)

func place():
	var at=view[2].lerp(view[3],closer/float(STEPS-1))
	creature.position=Vector3(at.x,0,at.y)
	behind.position=Vector3(at.x+0.6,2.6,at.y-2.6)

func _process(dt):
	time+=dt
	left-=dt
	if left<=0:
		dark=not dark
		if dark:
			left=0.7
			game.sfx.play("spark",-16.0)
		else:
			left=randf_range(4.0,7.0)
			closer=(closer+1)%STEPS
			place()
			if closer==STEPS-1 and creature.visible: game.sfx.play(game.Data.SPECIES[view[1]][5]+"growl",-9.0)
	# Before it fails the light stutters.
	var power=0.0 if dark else 1.0
	if not dark and left<0.5: power=0.25 if fmod(left,0.17)<0.08 else 0.9
	behind.light_energy=2.6*power
	front.light_energy=0.45*power
	# A slow sway, as if someone is standing there. Turned left, so the creature is on the
	# right and the words have the dark half of the picture.
	camera.position=Vector3(view[0].x+sin(time*0.31)*0.05,1.5+sin(time*0.47)*0.03,view[0].y)
	camera.rotation=Vector3(0.02,0.27+sin(time*0.23)*0.012,0)
	front.position=camera.position+Vector3(0.9,0.7,0)
	front.look_at(creature.position+Vector3.UP*1.2)
