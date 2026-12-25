extends SkeletonModifier3D

# Runs after every animation frame. The clip moves the legs. This script then
# 1. turns the chest toward the aim, 2. places the gun in front of the right shoulder,
# 3. bends both arms so that each hand lands on the gun.
var facing:Node3D     # The player's body. Its -Z is where the player looks.
var pitch=0.0         # Camera pitch plus recoil.
var raised=0.0        # 0 is gun lowered, 1 is gun at eye level.
var gun:Node3D        # The model in hand.
var info={}           # Its row in GUN_MODELS.
const Reload=preload("res://reload.gd")
var weapon=0
var magazines=[]      # One per gun. Placed by hand below, in the world.
var reload_at=-1.0    # Seconds since the reload began, or -1.
var reload_time=1.0   # How long this reload takes in total.
var empty=false       # This reload began with an empty gun.
var loaded=true       # There is a round in the gun.

var slide_home=Vector3.ZERO
var bones={}
var held={}
var chest_turn:Basis
var hand_turn:Basis
# Metres between each hand and its place on the gun. The skeleton forgets modified poses
# after drawing, so the tests read this instead.
var miss={"R":0.0,"L":0.0}

# Copy what we need from the aiming stance. Call while the skeleton is in it.
func remember(skeleton,body):
	facing=body
	for bone_name in ["Torso","Chest","Neck","Head","UpperArm.R","LowerArm.R","Wrist.R","UpperArm.L","LowerArm.L","Wrist.L"]:
		bones[bone_name]=skeleton.find_bone(bone_name)
	for i in range(skeleton.get_bone_count()):
		var bone_name=skeleton.get_bone_name(i)
		var finger=bone_name.ends_with(".R") and bone_name.left(5) in ["Index","Middl","Ring1","Ring2","Ring3","Ring4","Pinky","Thumb"]
		if finger:
			# The left hand closes the same way, mirrored.
			var turn=skeleton.get_bone_pose_rotation(i)
			held[skeleton.find_bone(bone_name.trim_suffix(".R")+".L")]=Quaternion(turn.x,-turn.y,-turn.z,turn.w)
		if finger or bone_name in ["Chest","Neck","Head"]: held[i]=skeleton.get_bone_pose_rotation(i)
	var to_facing=facing.global_basis.inverse()
	chest_turn=to_facing*world_of(skeleton,"Torso").basis.orthonormalized()
	hand_turn=to_facing*world_of(skeleton,"Wrist.R").basis.orthonormalized()

func world_of(skeleton,bone_name):
	return skeleton.global_transform*skeleton.get_bone_global_pose(bones[bone_name])

# Turn a bone to a direction given in the world, without moving where it starts.
func turn_bone(skeleton,bone_name,world_basis):
	var pose=skeleton.get_bone_global_pose(bones[bone_name])
	pose.basis=skeleton.global_basis.orthonormalized().inverse()*world_basis
	skeleton.set_bone_global_pose(bones[bone_name],pose)

func _process_modification_with_delta(_delta):
	if gun==null: return
	var skeleton=get_skeleton()
	var body=facing.global_basis
	# Lowered guns point at the floor ahead. Raised guns follow the camera exactly.
	var aim=body*Basis(Vector3.RIGHT,lerpf(pitch*0.4-0.55,pitch,raised))
	# Long guns are held side-on, with the left shoulder forward.
	var plan=Reload.PLANS[weapon]
	var work=0.0
	if reload_at>=0: work=smoothstep(0.0,0.2,reload_at)*smoothstep(reload_time,reload_time-0.25,reload_at)
	# Reloading turns the right side out, so the camera behind the shoulder can see the hands.
	var side_on=lerpf(info.side_on,0.75,work)
	var chest=body*Basis(Vector3.UP,-side_on)*Basis(Vector3.RIGHT,pitch*lerpf(0.3,0.8,raised))*chest_turn
	var from_clip=world_of(skeleton,"Torso").basis.orthonormalized()
	turn_bone(skeleton,"Torso",from_clip.slerp(chest,lerpf(0.75,1.0,raised)))
	for i in held: skeleton.set_bone_pose_rotation(i,held[i])
	# The head looks where the camera looks, whatever the chest does.
	var head=world_of(skeleton,"Head").basis.orthonormalized()
	turn_bone(skeleton,"Head",Basis(body.y.normalized(),side_on*0.9)*head)

	var shoulder=world_of(skeleton,"UpperArm.R").origin
	var grip=shoulder+aim*info.lowered.lerp(info.raised,raised)
	# While reloading, the gun is brought up in front of the chest and turned so that the
	# magazine faces the left hand.
	if work>0:
		aim=aim.slerp(body*Basis(Vector3.RIGHT,pitch*0.3)*Basis.from_euler(plan.tilt),work)
		grip=grip.lerp(shoulder+body*plan.hold,work)
	var gun_basis=aim*Basis(Vector3.UP,info.turn)*Basis.from_scale(Vector3.ONE*info.scale)
	gun.global_transform=Transform3D(gun_basis,grip-gun_basis*info.grip)

	miss["R"]=reach(skeleton,"R",grip,body*Vector3(0.5,-1,0.2),aim*hand_turn)
	var left=left_target(aim)
	if reload_at>=0:
		var now=Reload.hand(weapon,empty,reload_at)
		left=place(now[0],aim).lerp(place(now[1],aim),now[2])
	miss["L"]=reach(skeleton,"L",left,body*Vector3(-0.7,-1,0.1),aim*left_hand())
	move_magazine(plan,aim,left)
	move_bolt(plan)

# A place from the reload plan, in the world.
func place(where,aim):
	var plan=Reload.PLANS[weapon]
	match where:
		"belt": return facing.global_position+facing.global_basis*Vector3(-0.2,1.0,-0.1)
		"grab": return gun.global_transform*plan.home+aim*plan.grab
		"away": return gun.global_transform*plan.home+aim*plan.away
		"bolt": return gun.global_transform*plan.bolt+aim*Vector3(-0.05,0.0,0.07)
		"bolt_back": return gun.global_transform*plan.bolt+aim*Vector3(-0.05,0.0,0.07+plan.back*info.scale)
	return left_target(aim)

func move_magazine(plan,aim,hand):
	var where="gun" if reload_at<0 else Reload.magazine(weapon,empty,reload_at)
	# The launcher holds one rocket, which left with the last shot.
	if weapon==3 and where=="gun" and not loaded and (reload_at<0 or reload_at<0.45): where="nowhere"
	var item=magazines[weapon]
	item.visible=where!="nowhere"
	if weapon==3:
		item.visible=where=="hand"
		gun.find_child("Rocket",true,false).visible=where=="gun"
	var at=hand-aim*plan.grab if where=="hand" else gun.global_transform*plan.home
	item.global_transform=Transform3D(aim.orthonormalized(),at)
	# The rifle model has a magazine of its own, on a bone.
	if weapon==1:
		item.visible=where=="hand"
		var bones_of=gun.find_children("*","Skeleton3D",true,false)[0]
		bones_of.set_bone_pose_scale(bones_of.find_bone("Magazine"),Vector3.ONE*(1.0 if where=="gun" else 0.001))

# An empty pistol keeps its slide back until it is released. The rifle's handle follows the hand.
func move_bolt(plan):
	var back=0.0
	if weapon==0 and not loaded: back=1.0
	if reload_at>=0 and empty and plan.back>0:
		var pull=plan.empty_steps[0][0]
		var snap=plan.empty_steps[1][0]
		if weapon==1: back=smoothstep(pull,snap,reload_at) if reload_at<snap else 0.0
		elif reload_at>=snap: back=0.0
	if weapon==0: gun.find_child("Slide",true,false).position=slide_home-Vector3(plan.back*back,0,0)
	if weapon==1:
		var rig=gun.find_children("*","Skeleton3D",true,false)[0]
		var bone=rig.find_bone("Charging Handle")
		var rest=rig.global_transform*rig.get_bone_global_rest(bone)
		rest.origin+=gun.global_basis.z.normalized()*plan.back*back*info.scale
		rig.set_bone_global_pose(bone,rig.global_transform.affine_inverse()*rest)

func left_target(aim):
	return gun.global_transform*info.support+aim*info.support_offset

# Palm up under a long gun. Wrapped around the other hand on a pistol.
func left_hand():
	var fingers=(Vector3(0.6,0.15,-0.8) if info.side_on>0.3 else Vector3(0.5,0.1,-0.85)).normalized()
	var back=Vector3.DOWN if info.side_on>0.3 else Vector3.LEFT
	back=(back-fingers*back.dot(fingers)).normalized()
	return Basis(fingers.cross(back),fingers,back)

# Bend one arm so the wrist reaches a point. The elbow goes toward "elbow_side".
# Returns how far the wrist still is from the point.
func reach(skeleton,side,target,elbow_side,hand):
	var start=world_of(skeleton,"UpperArm."+side).origin
	var upper=start.distance_to(world_of(skeleton,"LowerArm."+side).origin)
	var lower=world_of(skeleton,"LowerArm."+side).origin.distance_to(world_of(skeleton,"Wrist."+side).origin)
	var direction=start.direction_to(target)
	# An arm cannot stretch: stop just short of fully straight.
	var distance=clampf(start.distance_to(target),absf(upper-lower)+0.01,upper+lower-0.004)
	# Law of cosines: how far along, and how far out, the elbow sits.
	var along=(upper*upper+distance*distance-lower*lower)/(2.0*distance)
	var out=sqrt(maxf(0.0,upper*upper-along*along))
	var outward=(elbow_side-direction*elbow_side.dot(direction)).normalized()
	var elbow=start+direction*along+outward*out
	point_bone(skeleton,"UpperArm."+side,elbow-start)
	point_bone(skeleton,"LowerArm."+side,start+direction*distance-elbow)
	turn_bone(skeleton,"Wrist."+side,hand)
	return world_of(skeleton,"Wrist."+side).origin.distance_to(target)

# Bones run along their own Y axis. Swing one by the shortest way to a new direction.
func point_bone(skeleton,bone_name,direction):
	var now=world_of(skeleton,bone_name).basis.orthonormalized()
	turn_bone(skeleton,bone_name,Basis(Quaternion(now.y,direction.normalized()))*now)
