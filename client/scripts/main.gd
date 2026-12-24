extends Node3D
## Client flow: reads input, asks the Go simulation to advance, draws the result.
## No game rules live here.

const TICK := 1.0 / 30.0
const YOU_RING := preload("res://shaders/you_ring.gdshader")
const MoveFx := preload("res://scripts/art/move_fx.gd")
const CAMERA_BACK := 1.15  # far enough to see the surroundings
## The field behind the menu, laid out like a match.
const MENU_FIELD := {"fieldHalfW": 13.0, "fieldHalfH": 9.0, "lineX": -10.0, "buildReach": 1.4, "obstacles": [
	{"x": 3.5, "z": -4.5, "r": 0.8, "kind": "pohon"}, {"x": -2.5, "z": 5.0, "r": 0.7, "kind": "bangku"},
	{"x": 7.0, "z": 3.5, "r": 0.5, "kind": "drum"}, {"x": -3.5, "z": -5.5, "r": 0.45, "kind": "pisang"},
	{"x": 2.0, "z": 6.0, "r": 0.7, "kind": "batu"}, {"x": -6.0, "z": 3.0, "r": 0.5, "kind": "drum"},
	{"x": 8.0, "z": -2.5, "r": 0.7, "kind": "bangku"}]}
const KEYS := {
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
	"pass": [KEY_Q], "interact": [KEY_E], "dodge": [KEY_SPACE], "pause": [KEY_ESCAPE], "mute": [KEY_M],
}

var js  # browser window object
var hud := Hud.new()
var field := Field.new()
var camera := Camera3D.new()
var env := Environment.new()
var actors := Node3D.new()
var kids: Array[Kid] = []
var sandals: SandalView
var sounds := Sounds.new()
var _step_wait := 0.0
var you_ring: Node3D
var _ring_fill: ShaderMaterial
var move_fx: MoveFx
var aim: AimGuide
var cfg := {}
var state := {}
var you := 0
var playing := false
var shown_round := 0
var acc := 0.0
var charge := -1.0
var pending := {"throw": false, "pass": false, "dodge": false, "power": 0.0}
var focus := Vector3.ZERO
var zoom_level := 1.0  # mouse wheel; below 1 moves the camera toward your child


func _ready() -> void:
	_setup_input()
	_setup_scene()
	add_child(hud)
	add_child(PerfOverlay.new())
	add_child(sounds)
	hud.show_sound(not sounds.muted)
	hud.sound_toggled.connect(_toggle_sound)
	hud.clicked.connect(func(): sounds.play("click"))
	hud.play_pressed.connect(start_match)
	hud.rematch_pressed.connect(func(): start_match(cfg.teamSize))
	hud.menu_pressed.connect(func():
		playing = false
		hud.show_menu())
	if OS.has_feature("web"):
		js = JavaScriptBridge.get_interface("window")
	else:
		hud.play_button.disabled = true
		hud.set_status("Main sendiri hanya tersedia di versi web (lihat README).")
	field.build(MENU_FIELD)
	_aim_camera(Vector3.ZERO, 13.0)
	# A match aims the camera every frame; the menu only when the window changes.
	get_viewport().size_changed.connect(func():
		if not playing:
			_aim_camera(Vector3.ZERO, cfg.get("fieldHalfW", 13.0)))


func _setup_input() -> void:
	for action in KEYS:
		InputMap.add_action(action)
		for key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	InputMap.add_action("throw")
	for pair in [["throw", MOUSE_BUTTON_LEFT], ["pass", MOUSE_BUTTON_RIGHT]]:
		var ev := InputEventMouseButton.new()
		ev.button_index = pair[1]
		InputMap.action_add_event(pair[0], ev)


func _setup_scene() -> void:
	var world := WorldEnvironment.new()
	var e := env
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("f2b27a")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cdbfe0")
	e.ambient_light_energy = 0.36
	# A warm haze over what lies beyond the field.
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("f2b27a")
	world.environment = e
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -52, 0)  # low, late in the afternoon
	sun.light_color = Color("ffd19a")
	sun.light_energy = 0.76
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70
	# Two shadow layers, not four: each layer draws every child again.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	camera.fov = 40
	add_child(camera)
	add_child(field)
	add_child(actors)


func _aim_camera(target: Vector3, half_w: float) -> void:
	var view := get_viewport().get_visible_rect().size
	# Pull back on narrower windows so the sides of the field stay visible.
	var zoom := (0.45 + 0.55 * half_w / 13.0) * clampf(1.78 / (view.x / view.y), 1.0, 2.1)
	# Zooming in also lowers the camera, so faces and clothes can be seen.
	var height := lerpf(9.0, 16.5, inverse_lerp(0.25, 1.0, zoom_level))
	camera.position = target + Vector3(0, height, 15.0) * zoom * zoom_level * CAMERA_BACK
	camera.look_at(target)
	# The haze starts beyond the field however far back the camera is.
	env.fog_depth_begin = camera.position.distance_to(target) + 14.0
	env.fog_depth_end = env.fog_depth_begin + 55.0


func start_match(team_size: int) -> void:
	if js == null or not js.lsReady:
		hud.set_status("Simulasi belum siap. %s" % (js.lsError if js else ""))
		return
	var data: Dictionary = JSON.parse_string(js.lsNew(team_size, randi() % 1000000))
	cfg = data.config
	for key in ["teamSize"]:
		cfg[key] = int(cfg[key])
	you = int(data.you)
	field.build(cfg)
	_spawn(data.state)
	state = _clean(data.state)
	playing = true
	acc = 0.0
	charge = -1.0
	focus = Vector3.ZERO
	hud.dodge_cooldown = cfg.dodgeCooldown
	hud.show_match()
	shown_round = 0
	_announce_round()


## JSON numbers arrive as floats; convert the ones used as indices or in text.
func _clean(s: Dictionary) -> Dictionary:
	for key in ["round", "rounds", "attackTeam", "winner", "roundWon", "thrower", "attempts", "placed"]:
		s[key] = int(s[key])
	s.score = [int(s.score[0]), int(s.score[1])]
	s.sandal.holder = int(s.sandal.holder)
	for p in s.players:
		p.id = int(p.id)
		p.team = int(p.team)
		p.holding = p.id == s.sandal.holder
	return s


func _spawn(s: Dictionary) -> void:
	for child in actors.get_children():
		child.queue_free()
	kids.clear()
	for p in s.players:
		var kid := Kid.new()
		kid.setup(int(p.team), int(p.slot))
		kid.position = Vector3(p.x, 0, p.z)
		actors.add_child(kid)
		kids.append(kid)
	sandals = SandalView.new()
	sandals.landed.connect(func(): sounds.play("land", -4.0))
	actors.add_child(sandals)

	you_ring = Node3D.new()
	actors.add_child(you_ring)
	var ring := MeshInstance3D.new()  # under your child; doubles as the dodge meter
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.2, 1.2)
	ring.mesh = plane
	_ring_fill = ShaderMaterial.new()
	_ring_fill.shader = YOU_RING
	ring.material_override = _ring_fill
	ring.position.y = 0.04
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	you_ring.add_child(ring)
	aim = AimGuide.new()
	actors.add_child(aim)
	move_fx = MoveFx.new()
	move_fx.dodged.connect(func(id: int): sounds.play("pass", -2.0 if id == you else -10.0, 1.5))
	actors.add_child(move_fx)


func _toggle_sound() -> void:
	sounds.set_muted(not sounds.muted)
	hud.show_sound(not sounds.muted)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		_toggle_sound()
	if not playing:
		return
	if event.is_action_pressed("pause"):
		if hud.help_panel.visible:
			hud.help_panel.hide()
		else:
			hud.pause_panel.visible = not hud.pause_panel.visible
	if hud.pause_panel.visible or hud.result.visible:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_level = maxf(0.25, zoom_level - 0.08)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_level = minf(1.0, zoom_level + 0.08)
	if event.is_action_pressed("throw") and state.sandal.holder == you:
		charge = 0.0
	elif event.is_action_released("throw") and charge >= 0.0:
		pending.throw = true
		pending.power = charge
		charge = -1.0
	elif event.is_action_pressed("pass"):
		pending["pass"] = true
	elif event.is_action_pressed("dodge"):
		pending.dodge = true


func _aim_angle() -> float:
	var mouse := get_viewport().get_mouse_position()
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		return 0.0
	var me: Dictionary = state.players[you]
	return atan2(hit.z - me.z, hit.x - me.x)


func _process(delta: float) -> void:
	if not playing:
		return
	if charge >= 0.0:
		charge = minf(1.0, charge + delta)
		if state.sandal.holder != you:
			charge = -1.0
	var events := []
	var sandal_was: String = state.sandal.state
	if not hud.pause_panel.visible:  # solo play pauses the simulation
		acc = minf(acc + delta, 0.25)
		var ticks := int(acc / TICK)
		if ticks > 0:
			acc -= ticks * TICK
			var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
			var input := {
				"mx": move.x, "mz": move.y, "aim": _aim_angle(), "power": pending.power,
				"throw": pending.throw, "pass": pending["pass"], "dodge": pending.dodge,
				"interact": Input.is_action_pressed("interact"),
			}
			state = _clean(JSON.parse_string(js.lsStep(JSON.stringify(input), ticks)))
			events = state.events
			pending.throw = false
			pending["pass"] = false
			pending.dodge = false
	if state.round != shown_round:
		shown_round = state.round
		sandals.reset()
		move_fx.clear()
		_announce_round()
	for ev in events:
		if ev.type == "pickup" and sandal_was == "pass":
			kids[int(ev.player)].was_holding = true  # a catch, not a stoop to pick up
			_shout("TANGKAP!", "tangkap", kids[int(ev.player)].position)
		_on_event(ev.type, int(ev.player))
	_draw(delta)
	move_fx.update(kids, state.players, delta if not hud.pause_panel.visible else 0.0)
	_footsteps(delta)
	hud.update_match(state, state.players[you], delta)
	hud.charge_bar.visible = charge >= 0.0
	hud.charge_bar.value = maxf(charge, 0.0)


func _draw(delta: float) -> void:
	var smooth := 1.0 - exp(-22.0 * delta)
	var benched := [0, 0]
	for i in kids.size():
		var p: Dictionary = state.players[i]
		var kid := kids[i]
		var target := Vector3(p.x, 0, p.z)
		if not p.alive and kid.down_t >= 1.4:  # sit along the near edge
			target = Vector3(-cfg.fieldHalfW + 2.0 + benched[p.team] * 1.0 + p.team * 9.0, 0, cfg.fieldHalfH + 0.9)
			benched[p.team] += 1
			kid.position = target
			kid.rotation.y = PI / 2
		else:
			kid.position = kid.position.lerp(target, smooth)
			kid.rotation.y = lerp_angle(kid.rotation.y, -p.yaw, smooth)
		var celebrate: bool = state.phase in ["roundEnd", "matchEnd"] and p.team == state.roundWon
		kid.animate(delta, p, celebrate)
	var me := kids[you]
	you_ring.position = me.position
	var mine: Dictionary = state.players[you]
	var cool: float = mine.get("dodgeCool", 0.0) if state.phase == "chase" and mine.alive else 0.0
	_ring_fill.set_shader_parameter("fill", 1.0 - cool / cfg.dodgeCooldown)

	sandals.update(state, kids, delta)

	var s: Dictionary = state.sandal
	aim.visible = s.holder == you and state.players[you].alive
	if aim.visible:
		var speed: float = lerpf(cfg.throwMinSpeed, cfg.throwMaxSpeed, maxf(charge, 0.0))
		aim.update(me.position, _aim_angle(), speed)

	var at := sandals.flying.position
	var want := Vector3((me.position.x + at.x) * 0.2, 0, (me.position.z + at.z) * 0.15)
	want = (me.position + Vector3(0, 0.9, 0)).lerp(want, inverse_lerp(0.25, 1.0, zoom_level))
	focus = focus.lerp(want, 1.0 - exp(-3.0 * delta))
	_aim_camera(focus, cfg.fieldHalfW)
	# A short jolt when something is hit.
	var jolt := sandals.shake * sandals.shake * 0.22
	var now := Time.get_ticks_msec()
	camera.position += Vector3(sin(now * 0.087), cos(now * 0.111), 0) * jolt
	hud.place_marker(camera.unproject_position(me.position + Vector3(0, 1.85, 0)))


## Only your own child's steps: a whole team's would be a din.
func _footsteps(delta: float) -> void:
	var me: Dictionary = state.players[you]
	if hud.pause_panel.visible or not (me.alive and me.moving):
		_step_wait = 0.0
		return
	_step_wait -= delta
	if _step_wait <= 0.0:
		sounds.footstep()
		_step_wait = 0.16 if me.dodging else 0.27


## A tune and a cheer when your team takes it, a falling one when it does not.
func _result_sound(winner: int) -> void:
	if winner == int(state.players[you].team):
		sounds.play("win")
		sounds.play("cheer")
	else:
		sounds.play("lose")


func _announce_round() -> void:
	var role := "menyerang" if state.attackTeam == state.players[you].team else "menjaga"
	var title := "Babak %d" % (state.round + 1) if state.round < state.rounds else "Babak tambahan"
	hud.flash("%s - Kamu %s!" % [title, role], 2.5)


func _on_event(type: String, player: int) -> void:
	var mine := player == you
	var kid: Kid = kids[player] if player >= 0 else null
	sandals.on_event(type, kid, state)
	match type:
		"throw", "pass":
			sounds.play(type)
			kid.throw_anim()
			# Behind the thrower: the sandal leaves the other way.
			var yaw: float = state.players[player].yaw
			_shout("SYUUT!", "syuut", kid.position - Vector3(cos(yaw), 0, sin(yaw)) * 1.6)
		"pickup":
			sounds.play("catch", -3.0)
		"knockdown":
			sounds.play("knockdown")
			hud.flash("BRAK! Tumpukan roboh!")
			_shout("BRAK!", "brak", Vector3.ZERO)
		"hit":
			sounds.play("hit")
			_shout("PLAK!", "plak", kid.position)
			hud.flash("Kamu kena!" if mine else "Kena!", 1.2)
		"place":
			sounds.play("place", 0.0, 1.0 + 0.12 * state.placed)
			_shout("SUSUN %d/3" % state.placed, "jadi" if state.placed >= 3 else "susun", Vector3.ZERO)
		"miss":
			sounds.play("miss", -4.0)
			_shout("MELESET!", "meleset", kid.position)
		"roundEnd":
			if state.phase != "matchEnd":  # the last round has the result's own sound
				_result_sound(state.roundWon)
			var team: String = Hud.TEAMS[state.roundWon]
			if state.roundWon == state.attackTeam:
				hud.flash("Susunan jadi! Poin untuk %s" % team, 3.5)
			else:
				hud.flash("Penjaga (%s) menang babak ini" % team, 3.5)
		"matchEnd":
			_result_sound(state.winner)
			hud.show_result(state)


func _shout(value: String, kind: String, at: Vector3) -> void:
	# High above what it is about; over the stack higher still, clear of the
	# sandals flying out. The throw shout stays low, under your arrow.
	var height := 3.0
	if kind == "syuut":
		height = 0.9
	elif kind in ["brak", "susun", "jadi"]:
		height = 4.6
	elif kind == "plak":  # beside the child, not over the name tag or the arrow
		at += Vector3(1.6, 0, 0)
		height = 1.2
	hud.shout(value, kind, camera.unproject_position(at + Vector3(0, height, 0)))
