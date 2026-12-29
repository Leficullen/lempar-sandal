extends SkeletonModifier3D
## Poses a child on top of one of the model's own movements. Places are in the
## model's space: Z ahead, X to the child's left, Y up, before scaling. Anything
## a pose leaves out stays as the movement has it.
##
##   pelvis, tilt, spine, head      a place, then turns (X nods, Y looks left)
##   hand_, elbow_, foot_, knee_    where the wrist and ankle go; which way it bends
##   fingers_, palm_, curl_         which way a hand points and faces; 1 for a fist
##   shape_                         one of the shapes in hand.gd, instead of curl_
##   toe_                           how a foot is turned
##
##   firm                           true to start from standing straight, not the movement
##
## Hands stay out of the head and the body and wrists bend no further than a
## wrist does, whatever the pose asks; "touch" lets a hand lie against them.

const Hand := preload("hand.gd")

const HEAD := Vector3(0, 1.20, 0.0)  # the middle of the skull, at rest
const NAPE := Vector3(0, 1.15, -0.05)  # where long hair hangs from
const WRIST := 1.05  # radians

static var tick := 1.0 / 60.0  # seconds between pictures

var pose := {}
var hair := -1  # the bone long hair swings on, if there is any
var _hang := Vector3.DOWN
var _swing := Vector3.ZERO
var _was := Vector3.INF
var _went := Vector3.ZERO
var weight := 1.0  # 0 for the movement alone


func _process_modification() -> void:
	var s := get_skeleton()
	if weight > 0.0 and not pose.is_empty():
		_strike(s)
	if hair >= 0:
		_hair(s)


func _strike(s: Skeleton3D) -> void:
	var before: Array[Transform3D] = []
	if weight < 1.0:
		for b in s.get_bone_count():
			before.append(s.get_bone_pose(b))
	if pose.get("firm", false):  # none of the movement's own lean
		for bone in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "clavicle_r"]:
			var b := s.find_bone(bone)
			if b >= 0:
				s.set_bone_pose_rotation(b, s.get_bone_rest(b).basis.get_rotation_quaternion())
	if pose.has("pelvis"):
		var b := s.find_bone("pelvis")
		var g := s.get_bone_global_pose(b)
		s.set_bone_global_pose(b, Transform3D(Basis.from_euler(pose.get("tilt", Vector3.ZERO)) * g.basis, pose.pelvis))
	for bone in ["spine_01", "spine_02", "spine_03"]:
		_turn(s, bone, pose.get("spine", Vector3.ZERO) / 3.0)
	var head: Vector3 = pose.get("head", Vector3.ZERO)
	_turn(s, "neck_01", head * 0.4)
	_turn(s, "head", head * 0.6)
	for side in ["l", "r"]:
		var out := 1.0 if side == "l" else -1.0
		if pose.has("hand_" + side):
			_limb(s, "upperarm_" + side, "lowerarm_" + side, "hand_" + side, _clear(s, side),
				pose.get("elbow_" + side, Vector3(out * 0.8, -0.5, -0.4)))
		_hand(s, side)
		if pose.has("foot_" + side):
			_limb(s, "thigh_" + side, "calf_" + side, "foot_" + side, pose["foot_" + side],
				pose.get("knee_" + side, Vector3(out * 0.25, 0.1, 1.0)))
			var f := s.find_bone("foot_" + side)
			var g := s.get_bone_global_pose(f)
			g.basis = Basis.from_euler(pose.get("toe_" + side, Vector3(0, out * 0.25, 0))) * s.get_bone_global_rest(f).basis
			s.set_bone_global_pose(f, g)
	if weight < 1.0:
		for b in s.get_bone_count():
			s.set_bone_pose(b, before[b].interpolate_with(s.get_bone_pose(b), weight))


## Where a hand may go: what the pose asks, pushed out of the head and body.
func _clear(s: Skeleton3D, side: String) -> Vector3:
	var to: Vector3 = pose["hand_" + side]
	if pose.get("touch", false):
		return to
	var ahead: Vector3 = (pose.get("fingers_" + side, Vector3.ZERO) as Vector3).limit_length(1.0) * 0.08
	var h := s.find_bone("head")
	var skull := s.get_bone_global_pose(h) * (s.get_bone_global_rest(h).affine_inverse() * HEAD)
	var hip := s.get_bone_global_pose(s.find_bone("pelvis")).origin
	var neck := s.get_bone_global_pose(s.find_bone("neck_01")).origin
	for part in [Vector3.ZERO, ahead]:
		var off: Vector3 = to + part - skull
		if off.length() < 0.20:
			to = skull + off.normalized() * 0.20 - part
		var on := Geometry3D.get_closest_point_to_segment(to + part, hip, neck)
		off = to + part - on
		if off.length() < 0.135:
			to = on + off.normalized() * 0.135 - part
	return to


## Long hair hangs down, whichever way the head leans, and trails behind it.
func _hair(s: Skeleton3D) -> void:
	var h := s.find_bone("head")
	var turn := s.get_bone_global_pose(h) * s.get_bone_global_rest(h).affine_inverse()
	var world := s.global_transform
	var at := world * (turn * NAPE)
	var stiff := (world.basis * turn.basis).orthonormalized()
	var speed := Vector3.ZERO if _was == Vector3.INF else (at - _was) / tick
	var push := ((speed - _went) / tick).limit_length(45.0)
	_was = at
	_went = speed
	var rest := (stiff.y * -0.55 + Vector3.DOWN * 0.45 - speed.limit_length(6.0) * 0.10).normalized()
	for i in 4:
		var dt := tick / 4.0
		_swing += ((rest - _hang) * 110.0 - _swing * 11.0 - push * 1.3) * dt
		_hang = (_hang + _swing * dt).normalized()
	var way := stiff.inverse() * _hang
	way.z = clampf(way.z, -0.75, 0.10)  # behind her, never through her neck
	way.x = clampf(way.x, -0.40, 0.40)
	way.y = minf(way.y, -0.25)
	s.set_bone_global_pose(hair, Transform3D(turn.basis * Basis(Quaternion(Vector3.DOWN, way.normalized())), turn * NAPE))


func _hand(s: Skeleton3D, side: String) -> void:
	var h := s.find_bone("hand_" + side)
	var l := s.find_bone("lowerarm_" + side)
	var g := s.get_bone_global_pose(h)
	var fingers: Vector3 = pose.get("fingers_" + side, Vector3.ZERO)
	var palm: Vector3 = pose.get("palm_" + side, Vector3.ZERO)
	var sure := minf(1.0, minf(fingers.length(), palm.length()))
	var arm := s.get_bone_global_pose(l)
	var straight := arm.basis * (s.get_bone_global_rest(l).basis.inverse() * s.get_bone_global_rest(h).basis)
	if pose.has("hand_" + side) and sure < 0.99:  # told nothing, it carries on from the arm
		g.basis = Basis(g.basis.get_rotation_quaternion().slerp(straight.get_rotation_quaternion(), 0.85))
		s.set_bone_global_pose(h, g)
	if sure > 0.01:
		var own := Hand.palm(s, side)
		var to := Hand.frame(fingers, palm) * Hand.frame(own[1], own[2]).inverse()
		g.basis = Basis(g.basis.get_rotation_quaternion().slerp(to.get_rotation_quaternion(), sure))
		var on := (g.origin - arm.origin).normalized()
		var ahead := (g.basis * own[1]).normalized()
		var bent := on.angle_to(ahead)
		if bent > WRIST:
			g.basis = Basis(Quaternion(ahead, on.slerp(ahead, WRIST / bent))) * g.basis
		s.set_bone_global_pose(h, g)
	_twist(s, side, straight)
	if pose.has("shape_" + side):
		Hand.shape(s, side, g, pose["shape_" + side])
	elif pose.has("curl_" + side):
		Hand.shape(s, side, g, Hand.closed(pose["curl_" + side]))


## A turned hand turns the forearm with it, or the wrist is wrung thin.
func _twist(s: Skeleton3D, side: String, straight: Basis) -> void:
	var h := s.find_bone("hand_" + side)
	var l := s.find_bone("lowerarm_" + side)
	var hand := s.get_bone_global_pose(h)
	var arm := s.get_bone_global_pose(l)
	var along := (hand.origin - arm.origin).normalized()
	var turn := (hand.basis.orthonormalized() * straight.orthonormalized().inverse()).get_rotation_quaternion()
	var by := 2.0 * atan2(Vector3(turn.x, turn.y, turn.z).dot(along), turn.w)
	by = wrapf(by, -PI, PI)
	arm.basis = Basis(along, by * 0.62) * arm.basis
	s.set_bone_global_pose(l, arm)
	s.set_bone_global_pose(h, hand)


func _turn(s: Skeleton3D, bone: String, by: Vector3) -> void:
	var b := s.find_bone(bone)
	var g := s.get_bone_global_pose(b)
	g.basis = Basis.from_euler(by) * g.basis
	s.set_bone_global_pose(b, g)


func _aim(s: Skeleton3D, b: int, to: Vector3) -> void:
	var g := s.get_bone_global_pose(b)
	g.basis = Basis(Quaternion(g.basis.y.normalized(), (to - g.origin).normalized())) * g.basis
	s.set_bone_global_pose(b, g)


func _limb(s: Skeleton3D, top: String, mid: String, end: String, to: Vector3, pole: Vector3) -> void:
	var a := s.find_bone(top)
	var b := s.find_bone(mid)
	var c := s.find_bone(end)
	var from := s.get_bone_global_pose(a).origin
	var l1 := s.get_bone_global_rest(a).origin.distance_to(s.get_bone_global_rest(b).origin)
	var l2 := s.get_bone_global_rest(b).origin.distance_to(s.get_bone_global_rest(c).origin)
	var way := to - from
	var d := clampf(way.length(), 0.05, (l1 + l2) * 0.995)
	way = way.normalized()
	var along := (d * d + l1 * l1 - l2 * l2) / (2.0 * d)
	var off := sqrt(maxf(0.0, l1 * l1 - along * along))
	var side := (pole - way * pole.dot(way)).normalized()
	_aim(s, a, from + way * along + side * off)
	_aim(s, b, from + way * d)
