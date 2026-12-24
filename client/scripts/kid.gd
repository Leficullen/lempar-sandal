class_name Kid
extends Node3D
## A child character facing +X, drawn from the model built by
## scripts/make_character.py. All children share one body and one set of
## animations; hair, face and colours make them different.

const MODEL := preload("res://models/anak.glb")
const FACES := {
	"boy": preload("res://models/face_boy.png"),
	"girl": preload("res://models/face_girl.png"),
}
const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")
const LOOPING := ["idle", "run", "hold", "build", "sit", "cheer"]
const OUTLINED := ["skin", "face", "hair", "peci", "shirt", "shorts"]
const THROW_TIME := 0.62
const PICKUP_TIME := 0.5

const SHIRTS := [Color("d8432f"), Color("2f6fd1")]
# One look for each place in a team; the second team starts further down the
# list so that the two teams do not mirror each other.
const LOOKS := [
	{"hair": "crop", "face": "boy", "skin": 1.00, "shorts": Color("fff5de"), "size": 1.00},
	{"hair": "pony", "face": "girl", "skin": 1.07, "shorts": Color("3c5488"), "size": 0.98},
	{"hair": "spike", "face": "boy", "skin": 0.88, "shorts": Color("8a6a46"), "size": 1.04},
	{"hair": "bob", "face": "girl", "skin": 1.02, "shorts": Color("a8434a"), "size": 0.96},
	{"hair": "peci", "face": "boy", "skin": 0.94, "shorts": Color("4a4a52"), "size": 1.02},
	{"hair": "twin", "face": "girl", "skin": 0.92, "shorts": Color("e8d9b0"), "size": 0.95},
	{"hair": "side", "face": "boy", "skin": 1.10, "shorts": Color("4f7a5c"), "size": 1.01},
]

var down_t := 0.0
var throw_t := 0.0
var pickup_t := 0.0
var was_holding := false
var player: AnimationPlayer
var skeleton: Skeleton3D
var hand_bone := -1
var current := ""


func setup(team: int, slot: int) -> void:
	var look: Dictionary = LOOKS[(slot + team * 3) % LOOKS.size()]
	var model: Node3D = MODEL.instantiate()
	model.rotation.y = PI / 2  # the file faces +Z, a Kid faces +X
	add_child(model)
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	hand_bone = skeleton.find_bone("hand_r")
	for anim_name in LOOPING:
		player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.name.begins_with("Hair_"):
			if mesh.name != "Hair_" + look.hair:
				mesh.free()  # the other styles
				continue
		if mesh.name in ["Print", "Ears"]:  # too small for a shadow worth drawing
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i) as BaseMaterial3D
			mesh.set_surface_override_material(i, _cartoon(source, team, look))
	scale = Vector3.ONE * 1.12 * look.size


## The cartoon version of an imported material, coloured for this child.
func _cartoon(source: BaseMaterial3D, team: int, look: Dictionary) -> ShaderMaterial:
	var part := source.resource_name
	var cut := 0.0
	if source.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		cut = source.alpha_scissor_threshold
	var tint := source.albedo_color
	match part:
		"shirt":
			tint = SHIRTS[team]
		"shorts":
			tint = look.shorts
		"skin", "skin_dark", "face":
			tint = Color(tint.r * look.skin, tint.g * look.skin, tint.b * look.skin)
	var toon := ShaderMaterial.new()
	toon.shader = TOON
	toon.set_shader_parameter("albedo_tex", source.albedo_texture)
	toon.set_shader_parameter("tint", tint)
	toon.set_shader_parameter("alpha_cut", cut)
	if part in ["skin", "skin_dark", "face"]:
		toon.set_shader_parameter("softness", 0.6)  # a hard edge splits the face
		toon.set_shader_parameter("fill", 0.45)
	if part in ["skin", "shirt"]:
		toon.set_shader_parameter("cast_shadows", 0.4)  # a soft shadow under the chin
	if part == "face":
		toon.set_shader_parameter("overlay", FACES[look.face])
		toon.set_shader_parameter("cast_shadows", 0.25)  # keep the face readable
	if part in OUTLINED:
		var line := ShaderMaterial.new()
		line.shader = OUTLINE
		line.set_shader_parameter("albedo_tex", source.albedo_texture)
		line.set_shader_parameter("alpha_cut", cut)
		toon.next_pass = line
	return toon


## Where a held sandal belongs: the palm.
func hand_position() -> Vector3:
	return skeleton.global_transform * (skeleton.get_bone_global_pose(hand_bone) * Vector3(0, 0.07, 0))


## The palm and the way it is turned: Y runs along the fingers, Z out of the
## palm.
func hand_transform() -> Transform3D:
	var bone := skeleton.global_transform * skeleton.get_bone_global_pose(hand_bone)
	return Transform3D(bone.basis.orthonormalized(), bone * Vector3(0, 0.07, 0))


func throw_anim() -> void:
	throw_t = THROW_TIME
	pickup_t = 0.0
	current = ""


func animate(delta: float, state: Dictionary, celebrate: bool) -> void:
	throw_t = maxf(0.0, throw_t - delta)
	down_t = down_t + delta if not state.alive else 0.0
	var holding: bool = state.get("holding", false)
	pickup_t = PICKUP_TIME if holding and not was_holding else maxf(0.0, pickup_t - delta)
	was_holding = holding

	var next := "idle"
	if not state.alive:
		next = "hit" if down_t < 1.4 else "sit"
	elif celebrate:
		next = "cheer"
	elif state.building:
		next = "build"
	elif throw_t > 0.0 and not (state.moving and throw_t < THROW_TIME - 0.3):
		next = "throw"  # running cuts the follow-through short
	elif state.moving:
		next = "run"
	elif pickup_t > 0.0:
		next = "pickup"
	elif holding:
		next = "hold"
	# Leaning into a run, and hard into a dodge.
	var lean := 0.0
	if next == "run":
		lean = -0.3 if state.dodging else -0.06
	rotation.z = lerp_angle(rotation.z, lean, 1.0 - exp(-20.0 * delta))
	# The run clip is slower than a child in this game, so it plays faster.
	player.speed_scale = (1.9 if state.dodging else 1.35) if next == "run" else 1.0
	if next != current:
		current = next
		player.play(next, 0.1)
