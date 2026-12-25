extends SkeletonModifier3D
## Turns a child's neck and head toward something, and can send both arms out to
## meet it, on top of whatever animation is playing.

var target: Node3D  # what to look at
var reach_for: Node3D  # what the arms go out to

var _yaw := 0.0
var _pitch := 0.0
var _reach := 0.0


func _process_modification() -> void:
	var skel := get_skeleton()
	var delta := get_process_delta_time()
	var to_model := skel.global_transform.affine_inverse()
	var head := skel.find_bone("head")
	var yaw := 0.0
	var pitch := 0.0
	if target != null and is_instance_valid(target):
		var from := to_model * target.global_position - skel.get_bone_global_pose(head).origin
		var aside := atan2(from.x, from.z)
		if absf(aside) < deg_to_rad(125):  # nobody looks straight behind
			yaw = clampf(aside, deg_to_rad(-70), deg_to_rad(70))
			pitch = clampf(atan2(from.y, Vector2(from.x, from.z).length()), deg_to_rad(-18), deg_to_rad(28))
	var k := 1.0 - exp(-12.0 * delta)
	_yaw = lerpf(_yaw, yaw, k)
	_pitch = lerpf(_pitch, pitch, k)
	for pair in [[skel.find_bone("neck_01"), 0.4], [head, 0.6]]:
		var pose := skel.get_bone_global_pose(pair[0])
		var turn := Basis(Vector3.UP, _yaw * pair[1])
		var nod := Basis(turn * Vector3.RIGHT, -_pitch * pair[1])
		skel.set_bone_global_pose(pair[0], Transform3D(nod * turn * pose.basis, pose.origin))

	var reaching := reach_for != null and is_instance_valid(reach_for)
	_reach = lerpf(_reach, 1.0 if reaching else 0.0, 1.0 - exp(-18.0 * delta))
	if not reaching or _reach < 0.02:
		return
	var goal := to_model * reach_for.global_position
	for side in ["l", "r"]:
		for part in ["upperarm_", "lowerarm_"]:
			var bone := skel.find_bone(part + side)
			var pose := skel.get_bone_global_pose(bone)
			var want := goal - pose.origin
			want.z = maxf(want.z, 0.15)  # arms reach forward, never through the chest
			var turn := Quaternion(pose.basis.y.normalized(), want.normalized())
			var basis := Basis(Quaternion().slerp(turn, _reach * 0.85)) * pose.basis
			skel.set_bone_global_pose(bone, Transform3D(basis, pose.origin))
