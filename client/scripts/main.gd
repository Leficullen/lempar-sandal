extends Node3D
## Client flow: reads input, asks the Go simulation to advance, draws the result.
## No game rules live here.

const TICK := 1.0 / 30.0
const Props := preload("res://scripts/art/props.gd")
const KEYS := {
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
	"pass": [KEY_Q], "interact": [KEY_E], "dodge": [KEY_SPACE], "pause": [KEY_ESCAPE],
}

var js  # browser window object
var hud := Hud.new()
var field := Field.new()
var camera := Camera3D.new()
var actors := Node3D.new()
var kids: Array[Kid] = []
var sandal: Node3D
var stack: Array[Node3D] = []
var marker: Node3D
var you_ring: Node3D
var aim_line: MeshInstance3D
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
	hud.play_pressed.connect(start_match)
	hud.rematch_pressed.connect(func(): start_match(cfg.teamSize))
	hud.menu_pressed.connect(func():
		playing = false
		hud.show_menu())
	if OS.has_feature("web"):
		js = JavaScriptBridge.get_interface("window")
	else:
		hud.play_button.disabled = true
		hud.status_label.text = "Main sendiri hanya tersedia di versi web (lihat README)."
	field.build({"fieldHalfW": 13.0, "fieldHalfH": 9.0, "lineX": -7.0, "buildReach": 1.4, "obstacles": []})
	_aim_camera(Vector3.ZERO, 13.0)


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
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9fd3e6")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfd8ff")
	e.ambient_light_energy = 0.32
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("ffe2b0")
	sun.light_energy = 0.68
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
	camera.position = target + Vector3(0, height, 15.0) * zoom * zoom_level
	camera.look_at(target)


func start_match(team_size: int) -> void:
	if js == null or not js.lsReady:
		hud.status_label.text = "Simulasi belum siap. %s" % (js.lsError if js else "")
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
	stack.clear()
	for p in s.players:
		var kid := Kid.new()
		kid.setup(int(p.team), int(p.slot))
		kid.position = Vector3(p.x, 0, p.z)
		actors.add_child(kid)
		kids.append(kid)
	sandal = Node3D.new()
	actors.add_child(sandal)
	Props.sandal(sandal, Color("ffe680"), Color("f2b21d"), Color("c8372b"))
	for strap in [Color("d94a36"), Color("2a78c8"), Color("3d9a52")]:
		var holder := Node3D.new()
		actors.add_child(holder)
		Props.sandal(holder, Color("f4efe2"), strap, strap)
		stack.append(holder)

	you_ring = Node3D.new()
	actors.add_child(you_ring)
	Shapes.ring(you_ring, 0.6, 0.11, Vector3(0, 0.04, 0), Color("ffe234"))
	marker = Node3D.new()
	actors.add_child(marker)
	Shapes.text(marker, "KAMU", Vector3.ZERO, Color("ffe234"), 56).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	aim_line = Shapes.box(actors, Vector3(1, 0.02, 0.07), Vector3.ZERO, Color("fff3a0"))


func _unhandled_input(event: InputEvent) -> void:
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
	_draw(delta)
	if state.round != shown_round:
		shown_round = state.round
		_announce_round()
	for ev in events:
		_on_event(ev.type, int(ev.player))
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
	marker.position = me.position + Vector3(0, 2.1, 0)
	(marker.get_child(0) as Label3D).pixel_size = 0.008 * lerpf(0.4, 1.0, inverse_lerp(0.25, 1.0, zoom_level))

	var s: Dictionary = state.sandal
	# Smaller in the hand, sized to the palm that holds it.
	sandal.scale = Vector3.ONE * (0.62 if s.holder >= 0 else 1.6)
	if s.holder >= 0:
		var holder := kids[s.holder]
		sandal.position = holder.hand_position()
		sandal.rotation = Vector3(0, holder.rotation.y, 0.4)
	else:
		var to := Vector3(s.x, maxf(s.y, 0.06), s.z)
		sandal.position = sandal.position.lerp(to, 1.0 - exp(-35.0 * delta))
		if s.state != "loose":
			sandal.rotation.y += delta * 18.0

	for i in 3:
		var a := i * TAU / 3.0
		var node := stack[i]
		var turn: Basis
		if state.standing or i < state.placed:  # leaning together like a tent
			node.position = Vector3(cos(a) * 0.22, 0.43, sin(a) * 0.22)
			turn = Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 1.95)
		else:
			node.position = Vector3(cos(a + 0.6) * 0.9, 0.08, sin(a + 0.6) * 0.9)
			turn = Basis(Vector3.UP, a * 2.0)
		node.basis = turn.scaled_local(Vector3.ONE * 1.9)

	aim_line.visible = s.holder == you and state.players[you].alive
	if aim_line.visible:
		var angle := _aim_angle()
		var length := 2.0 + 3.0 * maxf(charge, 0.0)
		aim_line.scale.x = length
		aim_line.position = me.position + Vector3(cos(angle), 0, sin(angle)) * (0.5 + length / 2.0) + Vector3(0, 0.05, 0)
		aim_line.rotation.y = -angle

	var want := Vector3((me.position.x + sandal.position.x) * 0.2, 0, (me.position.z + sandal.position.z) * 0.15)
	want = (me.position + Vector3(0, 0.9, 0)).lerp(want, inverse_lerp(0.25, 1.0, zoom_level))
	focus = focus.lerp(want, 1.0 - exp(-3.0 * delta))
	_aim_camera(focus, cfg.fieldHalfW)


func _announce_round() -> void:
	var role := "menyerang" if state.attackTeam == state.players[you].team else "menjaga"
	hud.flash("Babak %d - Kamu %s!" % [state.round + 1, role], 2.5)


func _on_event(type: String, player: int) -> void:
	var mine := player == you
	match type:
		"throw", "pass":
			kids[player].throw_anim()
			_shout("SYUUT!", kids[player].position)
		"knockdown":
			hud.flash("BRAK! Tumpukan roboh!")
			_shout("BRAK!", Vector3.ZERO)
		"hit":
			_shout("PLAK!", kids[player].position)
			hud.flash("Kamu kena!" if mine else "Kena!", 1.2)
		"place":
			_shout("SUSUN %d/3" % state.placed, Vector3.ZERO)
		"miss":
			_shout("MELESET!", kids[player].position)
		"roundEnd":
			var team: String = Hud.TEAMS[state.roundWon]
			if state.roundWon == state.attackTeam:
				hud.flash("Susunan jadi! Poin untuk %s" % team, 3.5)
			else:
				hud.flash("Penjaga (%s) menang babak ini" % team, 3.5)
		"matchEnd":
			hud.show_result(state)


func _shout(value: String, at: Vector3) -> void:
	var label := Shapes.text(actors, value, at + Vector3(0, 2.3, 0), Color("fff7d6"), 80)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y + 0.9, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.2)
	tween.tween_callback(label.queue_free)
