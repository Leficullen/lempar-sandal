extends RefCounted
## Shapes a hand takes, worked out from how a hand is built: fingers bend about
## the line of the knuckles and close together as they do, and the thumb goes
## across them. A shape can be mixed with another, key by key.
##
##   index, middle, ring, pinky     how far each joint bends, in radians from flat
##   fan                            how far the fingers spread
##   thumb_1, thumb_2, thumb_3      which way each part of the thumb points:
##                                  X to the little finger, Y along the fingers, Z out of the palm

const FINGERS := ["index", "middle", "ring", "pinky"]
const FLAT := {"index": Vector3(0.02, 0.06, 0.04), "middle": Vector3(0.0, 0.04, 0.04), "ring": Vector3(0.02, 0.06, 0.04), "pinky": Vector3(0.04, 0.08, 0.06), "fan": 0.17,
	"thumb_1": Vector3(-0.80, 0.40, 0.42), "thumb_2": Vector3(-0.68, 0.72, 0.16), "thumb_3": Vector3(-0.52, 0.85, 0.04)}
## Hanging by the side, with nothing to do.
const LOOSE := {"index": Vector3(0.28, 0.42, 0.25), "middle": Vector3(0.40, 0.50, 0.30), "ring": Vector3(0.50, 0.55, 0.30), "pinky": Vector3(0.55, 0.60, 0.30), "fan": 0.05,
	"thumb_1": Vector3(-0.52, 0.50, 0.66), "thumb_2": Vector3(-0.30, 0.90, 0.32), "thumb_3": Vector3(-0.10, 0.97, 0.20)}
const FIST := {"index": Vector3(1.35, 1.75, 1.05), "middle": Vector3(1.42, 1.75, 1.05), "ring": Vector3(1.46, 1.75, 1.05), "pinky": Vector3(1.48, 1.75, 1.05), "fan": -0.02,
	"thumb_1": Vector3(-0.30, 0.42, 0.86), "thumb_2": Vector3(0.32, 0.62, 0.70), "thumb_3": Vector3(0.93, 0.24, 0.12)}
## Round the heel of a sandal: fingers under, thumb on top.
const GRIP := {"index": Vector3(0.62, 1.20, 0.75), "middle": Vector3(0.72, 1.22, 0.75), "ring": Vector3(0.80, 1.22, 0.75), "pinky": Vector3(0.86, 1.22, 0.75), "fan": 0.02,
	"thumb_1": Vector3(-0.34, 0.45, 0.82), "thumb_2": Vector3(-0.05, 0.75, 0.66), "thumb_3": Vector3(0.18, 0.95, 0.22)}
## Something flat by its end: fingers down one side of it, thumb against the other.
const PINCH := {"index": Vector3(0.40, 0.50, 0.15), "middle": Vector3(0.44, 0.50, 0.15), "ring": Vector3(0.50, 0.52, 0.15), "pinky": Vector3(0.58, 0.55, 0.18), "fan": 0.04,
	"thumb_1": Vector3(-0.30, 0.05, 0.95), "thumb_2": Vector3(0.10, -0.10, 0.99), "thumb_3": Vector3(0.10, 0.10, 0.99)}
## Stretched out for something, every finger on its own.
const REACH := {"index": Vector3(-0.05, 0.30, 0.25), "middle": Vector3(0.02, 0.34, 0.28), "ring": Vector3(0.10, 0.36, 0.28), "pinky": Vector3(0.02, 0.32, 0.25), "fan": 0.21,
	"thumb_1": Vector3(-0.76, 0.34, 0.55), "thumb_2": Vector3(-0.62, 0.66, 0.42), "thumb_3": Vector3(-0.36, 0.82, 0.45)}
## Palm to whatever is coming, fingers up and braced.
const STOP := {"index": Vector3(-0.12, 0.10, 0.10), "middle": Vector3(-0.10, 0.10, 0.10), "ring": Vector3(-0.08, 0.12, 0.10), "pinky": Vector3(-0.08, 0.16, 0.12), "fan": 0.19,
	"thumb_1": Vector3(-0.82, 0.34, 0.40), "thumb_2": Vector3(-0.80, 0.58, 0.12), "thumb_3": Vector3(-0.66, 0.74, 0.10)}
const POINT := {"index": Vector3(0.05, 0.08, 0.05), "middle": Vector3(1.42, 1.75, 1.05), "ring": Vector3(1.46, 1.75, 1.05), "pinky": Vector3(1.48, 1.75, 1.05), "fan": 0.0,
	"thumb_1": Vector3(-0.30, 0.42, 0.86), "thumb_2": Vector3(0.32, 0.62, 0.70), "thumb_3": Vector3(0.93, 0.24, 0.12)}


## From flat at 0 through loose to a fist at 1.
static func closed(curl: float) -> Dictionary:
	return blend(FLAT, LOOSE, curl / 0.4) if curl < 0.4 else blend(LOOSE, FIST, (curl - 0.4) / 0.55)


static func blend(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var u := clampf(share, 0.0, 1.0)
	var out := {}
	for key in a:
		out[key] = lerp(a[key], b[key], u)
	return out


## A hand's own directions, before it is posed: across the knuckles to the
## little finger, along the fingers, and out of the palm.
static func palm(s: Skeleton3D, side: String) -> Array[Vector3]:
	var home := s.get_bone_global_rest(s.find_bone("hand_" + side)).affine_inverse()
	var at := func(bone: String) -> Vector3: return home * s.get_bone_global_rest(s.find_bone(bone + "_" + side)).origin
	var index: Vector3 = at.call("index_01")
	var over: Vector3 = ((at.call("pinky_01") as Vector3) - index).normalized()
	var mid: Vector3 = ((at.call("middle_01") as Vector3) + (at.call("ring_01") as Vector3)) * 0.5
	var along := (mid - over * mid.dot(over)).normalized()
	var out := over.cross(along)
	if out.dot((at.call("thumb_02") as Vector3) - index * 0.5) < 0.0:
		out = -out
	return [over, along, out]


## Sets the fingers of the hand on `side`, whose bone is now at `hand`.
static func shape(s: Skeleton3D, side: String, hand: Transform3D, how: Dictionary) -> void:
	var home := s.get_bone_global_rest(s.find_bone("hand_" + side)).affine_inverse()
	var own := palm(s, side)
	var over := own[0]
	var along := own[1]
	var out := own[2]
	var hinge := along.cross(out)  # makes a proper frame with them, on either hand
	for i in 4:
		var bends: Vector3 = how[FINGERS[i]]
		var total := 0.0
		var up := hand
		var up_rest := Transform3D.IDENTITY
		for j in 3:
			total += bends[j]
			var bone := s.find_bone("%s_0%d_%s" % [FINGERS[i], j + 1, side])
			var rest := home * s.get_bone_global_rest(bone)
			var fan: float = (i - 1.25) * how.fan * clampf(1.0 - total * 0.5, 0.0, 1.0)
			var ahead := (along * cos(fan) + over * sin(fan))
			var way := ahead * cos(total) + out * sin(total)
			var face := out * cos(total) - ahead * sin(total)
			_place(s, bone, hand, rest, frame(way, face), frame(rest.basis.y, out - hinge * out.dot(hinge)), up, up_rest)
			up = s.get_bone_global_pose(bone)
			up_rest = rest
	var up := hand
	var up_rest := Transform3D.IDENTITY
	for j in 3:
		var bone := s.find_bone("thumb_0%d_%s" % [j + 1, side])
		var rest := home * s.get_bone_global_rest(bone)
		var to: Vector3 = how["thumb_%d" % (j + 1)]
		var way := (over * to.x + along * to.y + out * to.z).normalized()
		var turn := Basis(Quaternion(rest.basis.y.normalized(), way))
		_place(s, bone, hand, rest, turn, Basis.IDENTITY, up, up_rest)
		up = s.get_bone_global_pose(bone)
		up_rest = rest


static func frame(way: Vector3, face: Vector3) -> Basis:
	var y := way.normalized()
	var z := (face - y * face.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


static func _place(s: Skeleton3D, bone: int, hand: Transform3D, rest: Transform3D, now: Basis, was: Basis, up: Transform3D, up_rest: Transform3D) -> void:
	var at: Vector3 = up * (up_rest.affine_inverse() * rest.origin)
	s.set_bone_global_pose(bone, Transform3D(hand.basis * now * was.inverse() * rest.basis, at))
