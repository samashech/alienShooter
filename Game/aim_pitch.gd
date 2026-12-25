extends SkeletonModifier3D

# Bends the soldier's upper body toward the aim after each animation frame.
var pitch=0.0
var bone=-1

func _process_modification_with_delta(_delta):
	var skeleton=get_skeleton()
	if bone<0: bone=skeleton.find_bone("Torso")
	var pose=skeleton.get_bone_global_pose(bone)
	# The skeleton may be rotated inside the model, so express "right" in its own space.
	var facing_right=get_parent().get_meta("facing").global_basis.x
	var axis=(skeleton.global_basis.inverse()*facing_right).normalized()
	pose.basis=Basis(axis,pitch)*pose.basis
	skeleton.set_bone_global_pose(bone,pose)
