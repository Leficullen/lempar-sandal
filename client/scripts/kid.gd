class_name Kid
extends Node3D
## A child character facing +X: either the rigged model built by
## scripts/make_character.py, or a placeholder made from primitives.

const MODEL := preload("res://models/anak.glb")
const LOOPING := ["idle", "run", "hold", "build", "sit", "cheer"]
const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")
const OUTLINED := ["skin", "hair", "shirt", "shorts"]
const THROW_TIME := 0.62
const PICKUP_TIME := 0.5

const SKINS := [Color("b97f55"), Color("c99165"), Color("a56c46"), Color("d8a57a")]
const HAIR := Color("1d1512")
const SHIRTS := [Color("d8432f"), Color("2f6fd1")]
const SHORTS := [Color("5a2a22"), Color("22385f"), Color("3d3a36")]

var hips := Node3D.new()
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var t := 0.0
var throw_t := 0.0
var down_t := 0.0
var pickup_t := 0.0
var was_holding := false
var player: AnimationPlayer
var skeleton: Skeleton3D
var hand_bone := -1
var current := ""


func _setup_model(team: int) -> void:
	var model: Node3D = MODEL.instantiate()
	model.rotation.y = PI / 2  # the file faces +Z, a Kid faces +X
	add_child(model)
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	hand_bone = skeleton.find_bone("hand_r")
	for anim_name in LOOPING:
		player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i) as BaseMaterial3D
			mesh.set_surface_override_material(i, _cartoon(source, team))
	scale = Vector3.ONE * 1.12


## The cartoon version of an imported material, in the team colour for shirts.
func _cartoon(source: BaseMaterial3D, team: int) -> ShaderMaterial:
	var part := source.resource_name
	var cut := 0.0
	if source.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		cut = source.alpha_scissor_threshold
	var toon := ShaderMaterial.new()
	toon.shader = TOON
	toon.set_shader_parameter("albedo_tex", source.albedo_texture)
	toon.set_shader_parameter("tint", SHIRTS[team] if part == "shirt" else source.albedo_color)
	toon.set_shader_parameter("alpha_cut", cut)
	if part == "skin":
		toon.set_shader_parameter("softness", 0.5)  # a hard edge splits the face
	if part in OUTLINED:
		var line := ShaderMaterial.new()
		line.shader = OUTLINE
		line.set_shader_parameter("albedo_tex", source.albedo_texture)
		line.set_shader_parameter("alpha_cut", cut)
		toon.next_pass = line
	return toon


## Where a held sandal belongs (the palm), or null for the placeholder.
func hand_position():
	if hand_bone < 0:
		return null
	return skeleton.global_transform * (skeleton.get_bone_global_pose(hand_bone) * Vector3(0, 0.07, 0))


func setup(team: int, slot: int, use_model := false) -> void:
	if use_model:
		_setup_model(team)
		return
	var seed_i := team * 7 + slot
	var skin: Color = SKINS[seed_i % SKINS.size()]
	var shirt: Color = SHIRTS[team]
	var shorts: Color = SHORTS[seed_i % SHORTS.size()]
	add_child(hips)
	hips.position.y = 0.52
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0, 0, side * 0.11)
		hips.add_child(leg)
		Shapes.capsule(leg, 0.075, 0.5, Vector3(0, -0.24, 0), skin)
		Shapes.capsule(leg, 0.095, 0.24, Vector3(0, -0.08, 0), shorts)
		Shapes.box(leg, Vector3(0.24, 0.07, 0.13), Vector3(0.05, -0.49, 0), Color("e8c14a") if seed_i % 2 else Color("3aa17e"))
		legs.append(leg)
		var arm := Node3D.new()
		arm.position = Vector3(0, 0.45, side * 0.25)
		hips.add_child(arm)
		Shapes.capsule(arm, 0.065, 0.44, Vector3(0, -0.18, 0), skin)
		Shapes.capsule(arm, 0.08, 0.2, Vector3(0, -0.05, 0), shirt)
		arms.append(arm)
	Shapes.capsule(hips, 0.2, 0.58, Vector3(0, 0.25, 0), shirt)
	Shapes.ball(hips, 0.24, Vector3(0, 0.76, 0), skin)
	for side in [-1.0, 1.0]:
		Shapes.ball(hips, 0.035, Vector3(0.22, 0.78, side * 0.085), HAIR)
	match seed_i % 4:
		0:
			Shapes.ball(hips, 0.235, Vector3(-0.05, 0.85, 0), HAIR)
		1:  # black peci
			Shapes.ball(hips, 0.23, Vector3(-0.05, 0.83, 0), HAIR)
			Shapes.cylinder(hips, 0.15, 0.17, 0.14, Vector3(0, 1.0, 0), Color("141418"))
		2:  # ponytail
			Shapes.ball(hips, 0.25, Vector3(-0.06, 0.84, 0), HAIR)
			Shapes.ball(hips, 0.12, Vector3(-0.3, 0.74, 0), HAIR)
		3:  # spiky
			Shapes.ball(hips, 0.22, Vector3(-0.05, 0.86, 0), HAIR)
			for i in 3:
				Shapes.cylinder(hips, 0.0, 0.07, 0.16, Vector3(-0.1 + i * 0.09, 1.08, 0), HAIR)
	scale = Vector3.ONE * (1.05 + (seed_i % 3) * 0.05)


func throw_anim() -> void:
	throw_t = THROW_TIME if player else 0.3
	pickup_t = 0.0
	current = ""


func _animate_model(state: Dictionary, celebrate: bool) -> void:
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
	elif state.get("holding", false):
		next = "hold"
	# The run clip is slower than a child in this game, so it plays faster.
	player.speed_scale = (1.9 if state.dodging else 1.35) if next == "run" else 1.0
	if next != current:
		current = next
		player.play(next, 0.1)


func animate(delta: float, state: Dictionary, celebrate: bool) -> void:
	t += delta
	throw_t = maxf(0.0, throw_t - delta)
	down_t = down_t + delta if not state.alive else 0.0
	var holding: bool = state.get("holding", false)
	pickup_t = PICKUP_TIME if holding and not was_holding else maxf(0.0, pickup_t - delta)
	was_holding = holding
	if player:
		_animate_model(state, celebrate)
		return
	var swing := 0.0
	var height := 0.52
	var lean := 0.0
	var arm_l := 0.0
	var arm_r := 0.0
	if not state.alive:
		if down_t < 1.4:  # tumble, then go and sit at the side
			lean = minf(down_t * 6.0, 1.5)
			height = 0.3
			arm_l = 2.6
			arm_r = 2.6
		else:
			height = 0.2
			legs[0].rotation.z = 1.5
			legs[1].rotation.z = 1.5
			arm_l = 0.5
			arm_r = 0.5
	elif state.building:
		height = 0.32
		lean = -0.5
		arm_l = 1.1 + sin(t * 14.0) * 0.35
		arm_r = 1.1 - sin(t * 14.0) * 0.35
		swing = 0.9
	elif state.moving:
		swing = sin(t * (20.0 if state.dodging else 12.0)) * 0.9
		lean = -0.45 if state.dodging else -0.12
		height += absf(cos(t * 12.0)) * 0.05
		arm_l = -swing
		arm_r = swing
	else:
		height += sin(t * 2.5) * 0.012
	if state.get("holding", false):
		arm_r = 2.4
	if throw_t > 0.0:
		arm_r = lerpf(0.6, 3.0, throw_t / 0.3)
	if celebrate and state.alive:
		height += absf(sin(t * 7.0)) * 0.3
		arm_l = 2.9
		arm_r = 2.9
	hips.position.y = height
	hips.rotation.z = lean
	if state.alive or down_t < 1.4:
		legs[0].rotation.z = swing
		legs[1].rotation.z = -swing if not state.building else swing
	arms[0].rotation.z = arm_l
	arms[1].rotation.z = arm_r
