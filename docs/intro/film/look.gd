extends "set.gd"
## Stills of shots that are not animated yet, to judge the look. Run from the
## repository root:
##
##   godot --path client -s ../docs/intro/film/look.gd --rendering-method forward_plus \
##       --resolution 64x64 -- <folder> [shot] [width]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	await process_frame  # until then nothing has a place in the world
	_build(int(args[2]) if args.size() > 2 else 1920)
	RenderingServer.render_loop_enabled = false  # drawn by hand, as in film.gd
	for shot in ["they_arrive", "the_leap"]:
		if args.size() > 1 and args[1] not in ["all", shot]:
			continue
		stage = Node3D.new()
		view.add_child(stage)
		call(shot)
		_film(stage)
		for i in 24:  # let the haze and the shadows settle
			await process_frame
			RenderingServer.force_draw(false, 1.0 / 24.0)
		view.get_texture().get_image().save_png(args[0].path_join(shot + ".png"))
		stage.queue_free()
		await process_frame
	quit()


## Puts a child on the stage, facing `yaw` degrees round from +X.
func _kid(who: String, at: Vector3, yaw: float, clip: String, when: float, mood: String, pose := {}) -> Actor:
	var kid := Actor.new()
	stage.add_child(kid)
	kid.cast(who, at, yaw)
	kid.play(clip, when)
	kid.face(mood)
	kid.puppet.pose = pose
	return kid


## A sandal in a child's right hand, as the game holds it.
func _in_hand(kid: Kid, size := 0.62) -> void:
	var holder := Node3D.new()
	stage.add_child(holder)
	Looks.make_sandal(holder, 1)
	kid.skeleton.skeleton_updated.connect(func() -> void:
		if is_instance_valid(holder) and holder.is_inside_tree() and kid.is_inside_tree():
			holder.global_transform = SandalView.held_pose(kid).scaled_local(Vector3.ONE * size / 0.55))


## Shots 5 and 6. Tim Biru walk out of the sun, their shadows first.
func they_arrive() -> void:
	_stack()
	_sun_from(Vector3(-0.96, 0.235, 0.10))
	var line := [["kepang", 2.45, 0.10, "kesal", -0.5], ["cepak", 1.70, 0.42, "melet", -0.1], ["ketua", 0.95, 0.0, "kesal", 0.35],
		["bob", 0.20, 0.27, "kesal", -0.1], ["jambul", -0.52, 0.55, "semangat", -0.5]]
	for one in line:
		var pose := {"spine": Vector3(-0.16, 0, 0), "head": Vector3(-0.10, 0, 0)}
		if one[0] == "ketua":
			pose = {"head": Vector3(-0.02, 0, 0.12), "spine": Vector3(-0.24, 0, 0)}
		var kid := _kid(one[0], Vector3(-2.9 + one[4], 0, one[1]), -4, "trudge", one[2], one[3], pose)
		if one[0] in ["ketua", "jambul"]:
			_in_hand(kid, 0.72)
	fill.light_energy = 0.75
	fill.basis = Basis.looking_at(Vector3(-1.0, -0.25, -0.35))
	env.volumetric_fog_density = 0.009
	_shoot(Vector3(1.75, 0.20, 1.05), Vector3(-2.9, 0.68, 0.62), 35, 4.5, 0.9, 2.0, 0.07)


## Shot 16. Everyone in the air at once.
func the_leap() -> void:
	_stack()
	_sun_from(Vector3(-0.96, 0.19, 0.02))
	env.volumetric_fog_density = 0.008
	var tuck := {"pelvis": Vector3(0, 0.70, 0), "tilt": Vector3(0.18, 0, 0)}
	# Jagoan, both arms up in front of him, one knee high.
	var boy := _kid("jagoan", Vector3(-0.15, 0.60, 1.05), 58, "fist", 0.2, "semangat", tuck.merged({"spine": Vector3(0.24, 0.1, 0),
		"head": Vector3(-0.16, -0.1, 0), "foot_l": Vector3(0.10, 0.36, 0.30), "foot_r": Vector3(-0.12, 0.36, -0.42), "knee_r": Vector3(-0.2, -0.6, 1.0),
		"toe_l": Vector3(0.5, 0, 0), "toe_r": Vector3(1.5, 0, 0), "hand_l": Vector3(0.07, 1.14, 0.36), "hand_r": Vector3(-0.05, 1.06, 0.38),
		"elbow_l": Vector3(0.3, -1.0, 0.5), "elbow_r": Vector3(-0.3, -1.0, 0.5)}))
	boy.rotation.z = 0.10
	# Ketua, the sandal up over his head.
	var chief := _kid("ketua", Vector3(-0.15, 0.62, -1.15), -56, "hold", 0.2, "semangat", tuck.merged({"spine": Vector3(-0.20, -0.45, 0),
		"head": Vector3(0.10, 0.30, 0), "foot_r": Vector3(-0.10, 0.36, 0.34), "foot_l": Vector3(0.12, 0.34, -0.44), "knee_l": Vector3(0.2, -0.6, 1.0),
		"toe_r": Vector3(0.4, 0, 0), "toe_l": Vector3(1.5, 0, 0), "hand_r": Vector3(-0.36, 1.33, -0.05), "elbow_r": Vector3(-1.0, 0.1, -0.2),
		"hand_l": Vector3(0.30, 0.84, 0.34), "elbow_l": Vector3(0.8, -0.5, 0.1)}))
	_in_hand(chief, 0.85)
	_kid("cepol", Vector3(-1.25, 0.0, 2.60), 60, "run", 0.12, "semangat")
	_kid("bob", Vector3(-1.45, 0.0, -2.95), -58, "run", 0.42, "semangat")
	_kid("klimis", Vector3(-2.5, 0.20, 1.55), 66, "run", 0.30, "semangat")
	_kid("cepak", Vector3(-2.5, 0.16, -1.45), -66, "run", 0.02, "semangat")
	_kid("lurus", Vector3(-3.3, 0.0, 2.75), 70, "run", 0.5, "semangat")
	_kid("kepang", Vector3(-3.3, 0.0, -2.75), -70, "run", 0.2, "semangat")
	_kid("jilbab", Vector3(-5.0, 0.0, 1.5), 70, "run", 0.3, "semangat")
	_kid("jambul", Vector3(-5.0, 0.0, -1.5), -70, "run", 0.0, "semangat")
	fill.light_energy = 0.85
	fill.basis = Basis.looking_at(Vector3(-1.0, 0.10, -0.15))
	_shoot(Vector3(2.65, 0.12, 0.0), Vector3(-0.3, 1.08, 0.0), 53, 2.85, 1.0, 3.0, 0.06)
