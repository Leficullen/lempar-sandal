extends Node3D
## Client flow: reads input, asks the Go simulation to advance, draws the result.
## No game rules live here.

const YOU_RING := preload("res://shaders/you_ring.gdshader")
const MoveFx := preload("res://scripts/art/move_fx.gd")
const Snapshots := preload("res://scripts/net/snapshots.gd")
const LocalSession := preload("res://scripts/net/local_session.gd")
const OnlineSession := preload("res://scripts/net/online_session.gd")
const Ui := preload("res://scripts/art/ui_style.gd")
const Quality := preload("res://scripts/quality.gd")
const AimHelp := preload("res://scripts/aim_help.gd")
const HeldMarks := preload("res://scripts/art/held_marks.gd")
const MapPicker := preload("res://scripts/art/map_picker.gd")
const TapMarks := preload("res://scripts/art/tap_marks.gd")
const MenuStage := preload("res://scripts/menu_stage.gd")
const ResultStage := preload("res://scripts/result_stage.gd")
const IntroScreen := preload("res://scripts/intro_screen.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")
const Looks := preload("res://scripts/looks.gd")
const WarmUp := preload("res://scripts/warm_up.gd")
const SoloScreen := preload("res://scripts/solo_screen.gd")
## What the bots are called in the result, by whether they look like a boy.
const BOYS := ["Ujang", "Asep", "Budi", "Joko", "Bayu", "Dika", "Rian", "Tono", "Fajar",
	"Agus", "Wahyu", "Eko", "Galih", "Hendra", "Iwan", "Yusuf", "Reza"]
const GIRLS := ["Siti", "Ayu", "Dewi", "Rina", "Putri", "Nisa", "Lestari", "Wulan", "Intan",
	"Maya", "Sari", "Citra", "Ratna", "Fitri", "Laras", "Mira", "Yanti"]
const FORESHORTEN := 0.74  # how much the camera squashes distances up the screen
const PHONE_FPS := 60
const TOUCH_ZOOM := 0.72  # children are small on a phone: stand a little closer
const HURRY := 20.0  # seconds left in a round when the music picks up
const TICKING := 10  # and when each of the last ones is heard
const CAMERA_BACK := 1.15  # far enough to see the surroundings
const SWUNG_FOR := 1500  # ms a swing waits for the server to confirm it
## Of full strength: below, an opening throw falls short; above, it sails over.
const WEAK_THROW := 0.46
const HARD_THROW := 0.66
const CLICK_MS := 220  # a mouse button let go sooner than this is a click
## The field behind the menu, laid out like a match.
## What draws each map, by the name the server knows it by.
const FIELDS := {"kampung": preload("res://scripts/field.gd"), "sekolah": preload("res://scripts/school_field.gd"),
	"stulo": preload("res://scripts/stulo_field.gd"), "nelayan": preload("res://scripts/beach_field.gd")}
const MENU_FIELD := {"fieldHalfW": 13.0, "fieldHalfH": 9.0, "lineX": -10.0, "buildReach": 1.4, "obstacles": [
	{"x": 3.5, "z": -4.5, "r": 0.8, "kind": "pohon"}, {"x": -2.5, "z": 5.0, "r": 0.7, "kind": "bangku"},
	{"x": 7.0, "z": 3.5, "r": 0.5, "kind": "drum"}, {"x": -3.5, "z": -5.5, "r": 0.45, "kind": "pisang"},
	{"x": 7.5, "z": 6.5, "r": 0.7, "kind": "batu"}, {"x": -6.0, "z": 3.0, "r": 0.5, "kind": "drum"},
	{"x": 8.0, "z": -2.5, "r": 0.7, "kind": "bangku"}]}
const KEYS := {
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
	"pass": [KEY_Q], "interact": [KEY_E], "grab": [KEY_E], "dodge": [KEY_SPACE], "pause": [KEY_ESCAPE], "mute": [KEY_M],
}

var js  # browser window object
var hud := Hud.new()
var field := Field.new()
var camera := Camera3D.new()
var env := Environment.new()
var actors := Node3D.new()
var stage := MenuStage.new()  # the children playing behind the menu
var cheer := ResultStage.new()  # the winners, behind the result
var kids: Array[Kid] = []
var sandals: SandalView
var sounds := Sounds.new()
var session  # where the match comes from: LocalSession or OnlineSession
var online: Node  # the OnlineSession while in a room, else null
var seeker: Node  # the OnlineSession waiting in the queue, else null
var _public := false  # the match is, or was, between strangers
var _result_people := []  # see _people
var _ending := false  # the match is over, but its numbers are not in yet
var _look := []  # your own child's: see looks.gd
var _records := {}  # the best streak in each drill
var _ask_waiting: HTTPRequest  # how many are looking for opponents
var _ask_wait := 0.0
var _page_title := ""
var _nickname := ""
var _wanted_code := ""
var _step_wait := 0.0
var you_ring: Node3D
var _ring_fill: ShaderMaterial
var move_fx: MoveFx
var aim: AimGuide
var held_marks: HeldMarks
var cfg := {}
var lesson_step := ""  # "" outside the practice lesson
var _praised := false
var _goal: MeshInstance3D  # the green ring the lesson points with
var state := {}
var you := 0
var playing := false
var shown_round := 0
var charge := -1.0
var _strength := -1.0  # of your last throw, until it is judged
var _swung_at := -SWUNG_FOR  # when your arm last swung ahead of the server
var pending := {"throw": false, "pass": false, "dodge": false, "grab": false, "power": 0.0}
var focus := Vector3.ZERO
var zoom_level := 1.0  # mouse wheel; below 1 moves the camera toward your child
var touch_mode := false  # thumbs on the screen instead of keys and a mouse
var _coarse := false  # a phone or tablet
var _touch_aim := 0.0  # where the next throw or pass goes, on a touch screen
var _tap_aim = null  # where a tapped child is, until the throw or pass is sent
var _pressed_at := 0  # ms, when the left button went down
var _pressed_frame := 0
var tap_marks: Node3D
var _dragging := false  # LEMPAR is being dragged
var _held_before := false
var _in_intro := false
var _windup: AudioStreamPlayer  # heard while a throw gathers strength
var _built := 0.0  # the builder's progress when last looked at
var _build_wait := 0.0
var _second := 0  # the last one ticked
var _result_time := 0.0
var _passer := -1  # who sent the sandal that is being passed
var _thrower := -1  # who last threw it
var _bench := {}  # id -> where a knocked-out child goes to sit
var _quake := 0.0  # 0 to 1, a bigger jolt for what happens to you
var _buzzing_until := 0
var quality := Quality.new()
var sun: DirectionalLight3D
var perf := PerfOverlay.new()
var _warming := false
var _covered := ""  # by which part of the web page's film


func _ready() -> void:
	_setup_input()
	_setup_scene()
	add_child(hud)
	add_child(perf)
	add_child(sounds)
	_show_sound()
	hud.sound_toggled.connect(_toggle_sound)
	hud.film_pressed.connect(func(): js.lsFilm.play())
	hud.level_pressed.connect(func(which: String):
		sounds.cycle(which)
		_show_sound())
	hud.clicked.connect(func(): sounds.play("click"))
	hud.play_pressed.connect(func():
		_go_fullscreen()
		start_match(hud.team_size))
	hud.drill_pressed.connect(func(kind: String, pace: int):
		_go_fullscreen()
		start_drill(kind, pace))
	hud.rematch_pressed.connect(func():
		_go_fullscreen()
		if _public:
			_to_menu()
			_search(_recall("lempar.name"))
		elif online:
			online.send({"t": "start"})
		else:
			start_match(cfg.teamSize))
	hud.menu_pressed.connect(_to_menu)
	for lesson_button in [hud.lesson_pressed, hud.lesson.start_pressed]:
		lesson_button.connect(func():
			_go_fullscreen()
			start_lesson())
	hud.lesson.offer_declined.connect(func(): _remember("lempar.lesson", "later"))
	hud.lesson.skip_pressed.connect(func(): session.skip_step())
	hud.lesson.play_pressed.connect(func(): start_match(hud.team_size))
	hud.lesson.menu_pressed.connect(_to_menu)
	_connect_online_screens()
	_connect_queue()
	hud.look_changed.connect(func(look: Array):
		_look = look
		_remember("lempar.look", JSON.stringify(look))
		stage.wear(look))
	hud.name_written.connect(func(nickname: String): _remember("lempar.name", nickname.strip_edges()))
	hud.child_toggled.connect(_dress_child)
	hud.layout_saved.connect(func(places: Dictionary): _remember("lempar.buttons", JSON.stringify(places)))
	hud.chat.said.connect(func(phrase: int):
		if online:
			online.send({"t": "say", "say": phrase}))
	hud.controls.throw_released.connect(_touch_throw)
	hud.controls.throw_cancelled.connect(func(): hud.flash("Geser tombol LEMPAR untuk membidik.", 1.6))
	hud.controls.pass_pressed.connect(_touch_pass)
	hud.controls.tapped.connect(_tap_child)
	hud.controls.dodge_pressed.connect(func(): pending.dodge = true)
	hud.controls.grab_pressed.connect(func(): pending.grab = true)
	hud.intro.counted.connect(func(number: int): sounds.play("count", -2.0, pow(2.0, (3 - number) * 2.0 / 12.0)))
	if OS.has_feature("web"):
		js = JavaScriptBridge.get_interface("window")
		_page_title = str(js.document.title)
	else:
		hud.menu.solo_button.disabled = true
		hud.set_status("Main sendiri hanya tersedia di versi web (lihat README).")
	_recall_choices()
	hud.choices_changed.connect(func():
		_remember("lempar.map", hud.map)
		_remember("lempar.level", hud.level)
		_remember("lempar.size", str(hud.team_size))
		_dress_menu())
	stage.wear(_look)
	_show_stage(true)
	# A match aims its camera every frame; the menu's only when the window changes.
	get_viewport().size_changed.connect(func():
		if stage.visible:
			stage.frame(get_viewport().get_visible_rect().size, env)
		if cheer.visible:
			cheer.frame(get_viewport().get_visible_rect().size, env))
	_fit_device()
	quality.scene = self
	quality.sun = sun
	quality.env = env
	quality.changed.connect(func():
		hud.show_graphics(quality.choice)
		perf.note = "grafis %s (%s), 3D %d%%" % [quality.choice.to_lower(), quality.LEVELS[quality.level].to_lower(),
			roundi(get_viewport().scaling_3d_scale * 100.0)])
	hud.graphics_picked.connect(quality.choose)
	add_child(quality)
	if js and js.lsLight:  # loaded again after losing the picture: see web/boot.js
		quality.lighten()
		js.lsWarm = true
	else:
		_warm_up()
	for one in [hud.menu.online_button, hud.menu.queue_button]:
		one.disabled = _server_url() == ""
	_ask_waiting = HTTPRequest.new()
	_ask_waiting.timeout = 5.0
	add_child(_ask_waiting)
	_ask_waiting.request_completed.connect(func(_result: int, status: int, _headers: PackedStringArray, body: PackedByteArray):
		var answer = JSON.parse_string(body.get_string_from_utf8()) if status == 200 else null
		hud.menu.show_waiting(int(answer.get("waiting", 0)) if answer is Dictionary and seeker == null else 0))
	_follow_invite()
	# A first visitor is offered the lesson, unless a friend's link brought them.
	if js and _wanted_code == "" and _recall("lempar.lesson") == "":
		hud.lesson.offer()


## Everything is drawn once before the menu shows: see warm_up.gd.
func _warm_up() -> void:
	_warming = true
	var warm := WarmUp.new()
	warm.main = self
	warm.done.connect(func():
		_warming = false
		if playing:
			camera.make_current()
		else:
			_show_stage(true)
		if js:
			js.lsWarm = true)
	add_child(warm)


## The film and the title (client/web/film.js) cover the game. It keeps quiet during the
## film, gives the title its music, and draws nothing until the sandal is thrown.
func _mind_film() -> void:
	var part := str(js.lsFilm.part) if js != null and js.lsFilm != null else ""
	if part != _covered:
		if part == "" and not playing and not _warming:  # the sandal lands
			sounds.play("knockdown")
			hud.menu.arrive()
		_covered = part
		AudioServer.set_bus_mute(0, part == "film" or sounds.muted)
	var resting := part in ["film", "title"] and not _warming
	if resting == RenderingServer.render_loop_enabled:
		RenderingServer.render_loop_enabled = not resting
		Engine.max_fps = 10 if resting else (PHONE_FPS if _coarse else 0)


## What was chosen on an earlier visit, as far as it still makes sense.
func _recall_choices() -> void:
	var size := int(_recall("lempar.size"))
	var where := _recall("lempar.map")
	var rivals := _recall("lempar.level")
	hud.set_choices(size if size in [3, 5, 7] else hud.team_size,
		where if MapPicker.offered(where) else hud.map,  # not one put on hold since
		rivals if SoloScreen.LEVELS.has(rivals) else hud.level)
	_look = Looks.clean(_recall_json("lempar.look"))
	hud.controls.set_layout(_recall_json("lempar.buttons"))
	var records = _recall_json("lempar.drill")
	_records = records if records is Dictionary else {}


## Asks now and then, while the menu is up, whether anyone is looking for
## opponents.
func _count_waiting(delta: float) -> void:
	_ask_wait -= delta
	if _ask_wait > 0.0 or hud.menu.queue_button.disabled or seeker or not hud.menu.visible:
		return
	_ask_wait = 12.0
	_ask_waiting.request(_server_url().replace("ws", "http").trim_suffix("/http") + "/waiting")


## The board to dress your own child: they step forward beside it.
func _dress_child(shown: bool) -> void:
	if shown:
		hud.child.nickname.text = _recall("lempar.name")
		if _look.is_empty():
			_look = Looks.DEFAULT.duplicate()
			_remember("lempar.look", JSON.stringify(_look))
		hud.child.show_look(_look)
		stage.wear(_look)
	if stage.visible:
		stage.pose(shown)
		stage.frame(get_viewport().get_visible_rect().size, env)


## Phones and tablets get thumb controls. `?touch=1` in
## the address tries the controls on a computer.
func _fit_device() -> void:
	if js == null:
		_coarse = OS.has_feature("mobile")
	else:
		_coarse = bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true))
	quality.phone = _coarse
	if _coarse:  # screens that go up to 120 would only make it hot
		Engine.max_fps = PHONE_FPS
	if _coarse or (js != null and str(js.location.search).contains("touch=1")):
		_set_touch(true)


func _set_touch(value: bool) -> void:
	if value == touch_mode:
		return
	touch_mode = value
	hud.set_touch(value)
	if value and zoom_level == 1.0:
		zoom_level = TOUCH_ZOOM


## A phone's browser bars take a good part of the screen. Only a browser that
## allows it, and only from a press, goes full screen and stays on its side.
func _go_fullscreen() -> void:
	if not _coarse or js == null:
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	JavaScriptBridge.eval("setTimeout(() => { screen.orientation?.lock?.('landscape').catch(() => {}) }, 600)", true)


## A call or another app on top: a match of your own waits for you.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and touch_mode and playing and online == null \
			and not hud.result.visible and not _in_intro:
		hud.pause_panel.show()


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
	sun = DirectionalLight3D.new()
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
	add_child(stage)
	add_child(cheer)
	cheer.set_shown(false)


## Out of a match, the field is the menu's: the last match's children go, and
## the little show takes their place.
func _show_stage(on: bool) -> void:
	stage.set_shown(on)
	actors.visible = not on
	if on:
		_dress_menu()
		stage.frame(get_viewport().get_visible_rect().size, env)
	else:
		camera.make_current()
		if quality.is_inside_tree():
			quality.dress()


## The menu's scene, in the place about to be played: a room's, once in one.
func _dress_menu() -> void:
	if playing:
		return
	var config := MENU_FIELD.duplicate()
	config.map = online.room.get("map", hud.map) if online else hud.map
	_build_field(config)
	stage.dress(_place_of(config))
	if quality.is_inside_tree():
		quality.dress()


## Builds the field the config asks for, changing which kind it is if need be.
func _build_field(config: Dictionary) -> void:
	var kind: GDScript = FIELDS[_place_of(config)]
	if field.get_script() != kind:
		remove_child(field)
		field.queue_free()
		field = kind.new()
		add_child(field)
	field.build(config)
	quality.place = config


## The map a config asks for; one this version does not know is the kampung.
func _place_of(config: Dictionary) -> String:
	var place: String = config.get("map", "kampung")
	return place if FIELDS.has(place) else "kampung"


## While the result is up, the winners take the field.
func _show_cheer(on: bool) -> void:
	cheer.set_shown(on)
	actors.visible = not on and playing
	if on:
		var best := [null, null]
		for one in _result_people:
			if one.best:
				best[one.team] = one
		cheer.celebrate(int(state.winner), _place_of(cfg), best)
		cheer.frame(get_viewport().get_visible_rect().size, env)
	elif playing:
		camera.make_current()
	if on:
		quality.dress()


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
	session = LocalSession.new(js)
	var data: Dictionary = session.start(team_size, hud.map, hud.level)
	_begin(data.config, data.you, data.state, IntroScreen.LENGTH)


func start_lesson() -> void:
	if js == null or not js.lsReady:
		hud.set_status("Simulasi belum siap. %s" % (js.lsError if js else ""))
		return
	_remember("lempar.lesson", "seen")  # offered once is enough
	session = LocalSession.new(js)
	var data: Dictionary = session.start_lesson()
	_begin(data.config, data.you, data.state)


## The training field: see drill_panel.gd.
func start_drill(kind: String, pace: int) -> void:
	if js == null or not js.lsReady:
		hud.set_status("Simulasi belum siap. %s" % (js.lsError if js else ""))
		return
	session = LocalSession.new(js)
	hud.drill.record = int(_records.get("%s%d" % [kind, pace], 0))
	var data: Dictionary = session.start_drill(kind, pace)
	_begin(data.config, data.you, data.state)


## Shows a match that the current session has just started or rejoined, after
## `intro` seconds of opening scene.
func _begin(config: Dictionary, player: int, first: Dictionary, intro := 0.0) -> void:
	cfg = config
	you = player
	state = first
	_public = online != null and online.room.get("public", false)
	_ending = false
	_build_field(cfg)
	_spawn(state)
	quality.dress()
	quality.settle()  # a match's first seconds say little about the machine
	playing = true
	charge = -1.0
	_swung_at = -SWUNG_FOR
	focus = Vector3.ZERO
	pending = {"throw": false, "pass": false, "dodge": false, "grab": false, "power": 0.0}
	hud.dodge_cooldown = cfg.dodgeCooldown
	hud.build_reach = cfg.buildReach
	_dragging = false
	_held_before = false
	hud.face_pop.put_away()
	if not state.has("lesson"):
		_dress_face()  # while the field is being built, not at the first hit
	hud.show_match()
	hud.set_online(online != null)
	hud.result.buttons(online != null, online != null and online.is_host(), _public)
	shown_round = state.round
	lesson_step = ""
	hud.set_lesson(state.has("lesson"))
	_in_intro = intro > 0.0 and not state.has("lesson")
	if _in_intro:
		var attacking: bool = state.attackTeam == state.players[you].team
		hud.set_playing_view(false)
		hud.intro.start("BABAK %d" % (state.round + 1), int(state.players[you].team), attacking, intro, online == null)
	elif not state.has("lesson"):
		_announce_round()


func _to_menu() -> void:
	if online:
		_forget_room()
	playing = false
	lesson_step = ""
	hud.set_online(false)
	hud.show_menu()
	_dress_menu()


# --- finding opponents ----------------------------------------------------------

func _connect_queue() -> void:
	var queue := hud.queue
	queue.nickname.text = _recall("lempar.name")
	queue.toggled.connect(func():
		if queue.board_open() and not queue.searching:
			queue.nickname.text = _recall("lempar.name"))
	queue.nickname.written.connect(func(value: String): _remember("lempar.name", value.strip_edges()))
	hud.queue_pressed.connect(func(): _search(queue.nickname.text))
	queue.cancel_pressed.connect(_stop_search)
	queue.ready_pressed.connect(func():
		if seeker:
			seeker.send({"t": "yes"}))


## Waits in the queue. The menu and matches against bots go on meanwhile.
func _search(nickname: String) -> void:
	_go_fullscreen()
	_stop_search()
	_nickname = nickname
	seeker = OnlineSession.new()
	seeker.js = js
	seeker.look = _look
	add_child(seeker)
	seeker.queued.connect(func(found: int, busy: bool):
		_call_back(false)
		hud.queue.found(found, busy))
	seeker.asked.connect(func(yes: int, need: int, mine: bool, left: float):
		if not hud.queue.asking:
			_call_back(true)
		hud.queue.ask(yes, need, mine, left))
	seeker.started.connect(_on_opponents)
	seeker.lost.connect(func(): hud.queue.found(0, false))
	seeker.refused.connect(func(message: String):
		_stop_search()
		hud.queue.finish(message))
	hud.menu.show_waiting(0)
	hud.queue.begin()
	seeker.open(_server_url(), nickname, {"t": "queue"})


func _stop_search() -> void:
	_call_back(false)
	if seeker:
		seeker.leave()
		seeker.queue_free()
		seeker = null
	hud.queue.finish()


## Makes sure the player notices, even in another tab, that everybody is there.
func _call_back(on: bool) -> void:
	if on:
		charge = -1.0
		sounds.play("whistle")
		sounds.play("count", 0.0, 1.3)
		_buzz([200, 100, 200, 100, 400])
	if js:
		js.document.title = "LAWAN DITEMUKAN!" if on else _page_title


## Everybody was ready: from here on it is a match in a room.
func _on_opponents(config: Dictionary, player: int, first: Dictionary, intro: float) -> void:
	_call_back(false)
	hud.queue.finish()
	online = seeker
	seeker = null
	session = online
	for signal_ in [online.queued, online.asked, online.started, online.lost, online.refused]:
		for link in signal_.get_connections():
			signal_.disconnect(link.callable)
	_listen(online)
	_on_room(online.room)
	_begin(config, player, first, intro)


# --- rooms ----------------------------------------------------------------------

func _connect_online_screens() -> void:
	hud.online_pressed.connect(func(): hud.online.show_entry(_recall("lempar.name"), _wanted_code))
	hud.lobby_pressed.connect(func(): online.send({"t": "lobby"}))
	var screens := hud.online
	screens.create_pressed.connect(func(nickname: String):
		_enter_room({"t": "create", "size": hud.team_size, "map": hud.map}, nickname))
	screens.join_pressed.connect(func(nickname: String, code: String):
		_enter_room({"t": "join", "code": code}, nickname))
	screens.team_pressed.connect(func(team: int): online.send({"t": "team", "team": team}))
	screens.size_pressed.connect(func(size: int): online.send({"t": "size", "size": size}))
	screens.map_pressed.connect(func(where: String): online.send({"t": "map", "map": where}))
	screens.start_pressed.connect(func(): online.send({"t": "start"}))
	screens.leave_pressed.connect(_to_menu)
	screens.copy_pressed.connect(func():
		DisplayServer.clipboard_set(_invite_link())
		screens.set_message("Tautan disalin."))


func _enter_room(request: Dictionary, nickname: String) -> void:
	_go_fullscreen()
	_stop_search()
	_close_room()
	_nickname = nickname
	_remember("lempar.name", nickname)
	if request.t == "join":
		# A token from before gets the same child back.
		var tab := _recall_room(true)
		var saved := _recall_room(false)
		if tab.get("code", "") == request.code:
			request.token = tab.token
		if saved.get("code", "") == request.code:
			request.spare = saved.token
	online = OnlineSession.new()
	online.js = js
	online.look = _look
	session = online
	add_child(online)
	_listen(online)
	hud.online.set_message("Menyambung...")
	online.open(_server_url(), nickname, request)


func _listen(room: Node) -> void:
	room.room_changed.connect(_on_room)
	room.started.connect(_begin)
	room.refused.connect(_on_refused)
	room.refused_action.connect(func(message: String): hud.online.set_message(message))
	room.lost.connect(func(): hud.online.show_lost(true))
	room.restored.connect(func(): hud.online.show_lost(false))
	room.said.connect(func(player: int, phrase: int):
		if playing and player >= 0 and player < kids.size() and not hud.result.visible:
			hud.chat.bubble(player, phrase, int(state.players[player].team))
			sounds.play("click", -6.0, 1.3, _on_screen(kids[player].position)))


## Leaves the room for good, and does not come back to it after a reload.
func _forget_room() -> void:
	_close_room()
	_remember_tab("")
	_set_address("")
	_wanted_code = ""


func _close_room() -> void:
	if online:
		online.leave()
		online.queue_free()
		online = null
		session = null


func _on_room(room: Dictionary) -> void:
	_wanted_code = online.code
	_remember_tab(JSON.stringify({"code": online.code, "token": online.token}))
	_remember("lempar.room", JSON.stringify({"code": online.code, "token": online.token}))
	_set_address(online.code)
	hud.result.buttons(true, online.is_host(), room.get("public", false))
	if playing:
		_dress_people()
	# A newcomer who arrives between matches waits with the lobby card.
	if room.get("public", false):
		if room.phase == "result" and not playing:  # reloaded after the end
			_to_menu()
	elif room.phase == "lobby" or (room.phase == "result" and not playing):
		playing = false
		hud.show_lobby(room, online.id, _invite_link())
		_dress_menu()


func _on_refused(message: String) -> void:
	_close_room()
	_remember_tab("")
	_set_address("")
	playing = false
	hud.set_online(false)
	hud.show_menu()
	_dress_menu()
	hud.online.show_entry(_recall("lempar.name"), _wanted_code)
	hud.online.set_message(message)


## Opens the join screen for an invitation link, or rejoins after a reload.
func _follow_invite() -> void:
	if js == null:
		return
	var query := str(js.location.search)
	var at := query.find("room=")
	if at < 0:
		return
	_wanted_code = query.substr(at + 5, 5).to_upper()
	if _recall_room(true).get("code", "") == _wanted_code:
		_enter_room({"t": "join", "code": _wanted_code}, _recall("lempar.name"))
		hud.online.show_entry(_nickname, _wanted_code)
		hud.online.set_message("Menyambung lagi...")
	else:
		hud.online.show_entry(_recall("lempar.name"), _wanted_code)


func _server_url() -> String:
	if js == null:  # a native build, for testing
		return OS.get_environment("LEMPAR_SERVER")
	var scheme := "wss://" if str(js.location.protocol) == "https:" else "ws://"
	return scheme + str(js.location.host) + "/ws"


func _invite_link() -> String:
	if js == null:
		return online.code
	return "%s%s?room=%s" % [js.location.origin, js.location.pathname, online.code]


func _set_address(code: String) -> void:
	if js:
		js.history.replaceState(null, "", "?room=" + code if code else str(js.location.pathname))


func _remember(key: String, value: String) -> void:
	if js:
		js.localStorage.setItem(key, value)


func _recall_json(key: String) -> Variant:
	var value := _recall(key)
	return JSON.parse_string(value) if value != "" else null


func _recall(key: String) -> String:
	if js == null:
		return ""
	var value = js.localStorage.getItem(key)
	return "" if value == null else str(value)


## Kept for this tab only, so that two tabs are two players.
func _remember_tab(value: String) -> void:
	if js:
		js.sessionStorage.setItem("lempar.room", value)


## The room this tab (or else this browser) was last in: {code, token} or {}.
func _recall_room(this_tab: bool) -> Dictionary:
	if js == null:
		return {}
	var value = js.sessionStorage.getItem("lempar.room") if this_tab else js.localStorage.getItem("lempar.room")
	var data = JSON.parse_string(str(value)) if value else null
	return data if data is Dictionary else {}


func _spawn(s: Dictionary) -> void:
	for child in actors.get_children():
		child.queue_free()
	kids.clear()
	hud.screen_fx.clear()
	for p in s.players:
		kids.append(_new_kid(p, _look_of(p.id)))
	sandals = SandalView.new()
	sandals.landed.connect(func(): sounds.play("land", -4.0, 1.0, _on_screen(sandals.flying.position)))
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
	held_marks = HeldMarks.new()
	actors.add_child(held_marks)
	tap_marks = TapMarks.new()
	actors.add_child(tap_marks)
	_tap_aim = null
	_goal = MeshInstance3D.new()
	var goal_plane := PlaneMesh.new()
	goal_plane.size = Vector2(2.0, 2.0)
	_goal.mesh = goal_plane
	var green := ShaderMaterial.new()
	green.shader = YOU_RING
	green.set_shader_parameter("ready", Color("8dff5a"))
	_goal.material_override = green
	_goal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_goal.visible = false
	actors.add_child(_goal)
	move_fx = MoveFx.new()
	move_fx.dodged.connect(func(id: int): sounds.play("dodge", -3.0 if id == you else -12.0, 1.0, _on_screen(kids[id].position)))
	actors.add_child(move_fx)
	_bench.clear()
	_passer = -1
	_thrower = -1
	_quake = 0.0


func _new_kid(p: Dictionary, look: Array) -> Kid:
	var kid := Kid.new()
	kid.setup(int(p.team), int(p.slot), _place_of(cfg), -1, look)
	kid.position = Vector3(p.x, 0, p.z)
	kid.rotation.y = -p.yaw
	kid.set_meta("look", look)
	kid.fell.connect(func(at: Vector3): move_fx.burst(at, 9, 1.3))
	actors.add_child(kid)
	return kid


## How the person playing a child dressed them; [] for a bot, or no choice.
func _look_of(player: int) -> Array:
	if online:
		for member in online.room.get("members", []):
			if member.player == player:
				return member.look
		return []
	return _look if player == you else []


## Somebody came or went during a match: their child changes with them.
func _dress_people() -> void:
	for i in kids.size():
		var look := _look_of(i)
		if kids[i].get_meta("look") == look or kids[i].knocked_out():
			continue  # one lying down keeps their clothes until the next round
		var old := kids[i]
		var kid := _new_kid(state.players[i], look)
		kid.position = old.position
		kid.rotation = old.rotation
		kids[i] = kid
		old.queue_free()


func _toggle_sound() -> void:
	sounds.set_muted(not sounds.muted)
	_show_sound()


func _show_sound() -> void:
	hud.show_sound(not sounds.muted, Sounds.LEVEL_NAMES[sounds.music_level], Sounds.LEVEL_NAMES[sounds.effects_level])


## Where on the screen something in the field is, to be heard from that side.
func _on_screen(at: Vector3) -> Vector2:
	return camera.unproject_position(at)


## The first finger on any screen brings the thumb controls; a real mouse on a
## computer takes them away again.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_set_touch(true)
	elif not _coarse and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION \
			and event.relative.length() > 2.0 and not (js and str(js.location.search).contains("touch=1")):
		_set_touch(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		_toggle_sound()
	if not playing or _in_intro or hud.queue.asking:
		return
	if event.is_action_pressed("pause") and not hud.result.visible:
		hud.back()
	if hud.pause_panel.visible or hud.result.visible or hud.lesson.done_shown:
		return
	# A finger also arrives as a mouse click; the thumb controls deal with it.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_level = maxf(0.25, zoom_level - 0.08)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_level = minf(1.0, zoom_level + 0.08)
	if event.is_action_pressed("throw") and state.sandal.holder == you:
		charge = 0.0
		_pressed_at = Time.get_ticks_msec()
		_pressed_frame = Engine.get_process_frames()
	elif event.is_action_released("throw") and charge >= 0.0:
		# A click on a child passes or throws to them by itself.
		var quick := Time.get_ticks_msec() - _pressed_at <= CLICK_MS \
			or Engine.get_process_frames() - _pressed_frame <= 1
		if quick and _tap_child(event.position):
			charge = -1.0
			return
		pending.throw = true
		pending.power = charge
		charge = -1.0
		_swing_now("throw")
	elif event.is_action_pressed("pass"):
		pending["pass"] = true
		if _has_receiver():
			_swing_now("pass")
	elif event.is_action_pressed("dodge"):
		pending.dodge = true
	elif event.is_action_pressed("grab"):
		pending.grab = true


## The world's direction for a drag across the screen.
func _drag_angle(drag: Vector2) -> float:
	return atan2(drag.y / FORESHORTEN, drag.x)


## Where a new sandal holder looks before their thumb says otherwise: at the
## stack, or in play at the nearest child still in.
func _default_aim() -> float:
	var me: Dictionary = state.players[you]
	if state.phase == "throw":
		return atan2(-me.z, -me.x)
	var best: float = me.yaw
	var near := INF
	for p in state.players:
		var far := Vector2(p.x - me.x, p.z - me.z)
		if p.team != me.team and p.alive and far.length() < near:
			near = far.length()
			best = far.angle()
	return best


## What the thumbs are offered, and where they are aiming.
func _update_touch() -> void:
	var on := touch_mode and not (_in_intro or hud.queue.asking or hud.pause_panel.visible or hud.help_panel.visible
		or hud.result.visible or hud.lesson.done_shown)
	hud.controls.enabled = on
	var me: Dictionary = state.players[you]
	var holding: bool = state.sandal.holder == you
	if holding and not _held_before:
		_touch_aim = _default_aim()
	_held_before = holding
	if on:
		var chase: bool = state.phase == "chase"
		var learning: Dictionary = state.get("lesson", {})  # it brings in one thing at a time
		var caught: bool = me.get("holds", -1) >= 0 or me.get("heldBy", -1) >= 0
		var may_grab: bool = chase and me.alive and not holding and not caught and learning.is_empty() \
			and me.team != state.attackTeam
		var may_dodge: bool = chase and me.alive and not holding \
			and learning.get("step", "dodge") in ["dodge", "drillDodge", "drillThrow"]
		hud.controls.offer(holding and me.alive, holding and chase and not learning.has("drill"), may_dodge,
			hud.can_build(state, me), float(me.get("dodgeCool", 0.0)) / cfg.dodgeCooldown, may_grab,
			float(me.get("grabCool", 0.0)) / float(cfg.get("grabCooldown", 6.0)), caught)
	if hud.controls.aiming:
		_dragging = true
		var drag: Vector2 = hud.controls.aim_drag
		if drag.length() > TouchControls.DEAD:
			_touch_aim = _drag_angle(drag)
			charge = TouchControls.power(drag)
		else:
			charge = -1.0
		return
	if _dragging:  # let go of, or taken away
		_dragging = false
		charge = -1.0
	# The holder cannot walk, so the stick only turns them.
	if holding and not pending.throw and not pending["pass"] and hud.controls.move != Vector2.ZERO:
		_touch_aim = hud.controls.move.angle()


func _touch_throw(drag: Vector2) -> void:
	_dragging = false
	charge = -1.0
	if state.sandal.holder != you:
		return
	_touch_aim = _drag_angle(drag)
	pending.throw = true
	pending.power = TouchControls.power(drag)
	_swing_now("throw")


## OPER goes to the teammate the stick points toward, or else the nearest one.
func _touch_pass() -> void:
	var me: Dictionary = state.players[you]
	var stick: Vector2 = hud.controls.move
	var best := INF
	var found := false
	for p in state.players:
		if p.id == you or p.team != me.team:
			continue
		var far := Vector2(p.x - me.x, p.z - me.z)
		var score := far.length() if stick == Vector2.ZERO else absf(angle_difference(stick.angle(), far.angle()))
		if score < best:
			best = score
			found = true
			_touch_aim = far.angle()
	if not found:
		return
	pending["pass"] = true
	if _has_receiver():
		_swing_now("pass")


## A tap or a click on a child, while you hold the sandal and the stack is down:
## a friend gets a pass, an enemy standing still gets a throw of the right
## strength. A moving enemy is left to your own aim. Says whether there was a
## child there to deal with.
func _tap_child(at: Vector2) -> bool:
	if not playing or _in_intro or hud.pause_panel.visible or hud.result.visible or hud.help_panel.visible:
		return false
	if state.phase != "chase" or state.sandal.holder != you or pending.throw or pending["pass"] or _swung():
		return false
	var child := AimHelp.tapped(camera, at, state.players, you)
	if child.is_empty():
		return false
	var me: Dictionary = state.players[you]
	var to := Vector2(child.x - me.x, child.z - me.z)
	if child.team == me.team:
		_tap_aim = to.angle()
		pending["pass"] = true
		if _has_receiver():
			_swing_now("pass")
	elif child.moving or child.dodging:
		hud.flash("Dia lagi gerak! Tahan lalu bidik." if not touch_mode else "Dia lagi gerak! Pakai LEMPAR.", 1.2)
	elif not _can_reach(me, child):
		hud.flash("Kejauhan atau terhalang! Oper dulu.", 1.2)
	else:
		_tap_aim = to.angle()
		pending.throw = true
		pending.power = AimHelp.power_to(to.length(), cfg.throwMinSpeed, cfg.throwMaxSpeed)
		_swing_now("throw")
	_touch_aim = to.angle()
	return true


func _can_reach(me: Dictionary, other: Dictionary) -> bool:
	return AimHelp.reachable(Vector2(me.x, me.z), Vector2(other.x, other.z), cfg.obstacles)


## Which children a tap would reach now, ringed.
func _mark_taps() -> void:
	var marks := []
	var me: Dictionary = state.players[you]
	if state.phase == "chase" and state.sandal.holder == you and me.alive and not _swung() and not _in_intro:
		for p: Dictionary in state.players:
			if p.id == you or not p.alive or not kids[p.id].visible:
				continue
			if p.team == me.team:
				marks.append(["pass", kids[p.id].position])
			elif not (p.moving or p.dodging) and _can_reach(me, p):
				marks.append(["hit", kids[p.id].position])
	tap_marks.show_marks(marks)


## Online, your own arm swings as you let go, not a round trip later. Whether
## and where the sandal flies is still the server's to say.
func _swing_now(kind: String) -> void:
	if online == null or state.sandal.holder != you or _swung():
		return
	_swung_at = Time.get_ticks_msec()
	_passer = you if kind == "pass" else -1
	_thrower = you if kind == "throw" else -1
	kids[you].act(kind)
	sounds.play(kind, 0.0, 1.0, _on_screen(kids[you].position))


func _swung() -> bool:
	return Time.get_ticks_msec() - _swung_at < SWUNG_FOR


## Whether a pass would go to anyone: the server's cone (match.go, pass).
func _has_receiver() -> bool:
	if state.phase != "chase":
		return false
	var me: Dictionary = state.players[you]
	var toward := _aim_angle()
	return state.players.any(func(p: Dictionary) -> bool:
		return p.id != you and p.team == me.team and absf(angle_difference(atan2(p.z - me.z, p.x - me.x), toward)) < PI / 3)


func _aim_angle() -> float:
	if _tap_aim != null:
		return _tap_aim
	if touch_mode:
		return _touch_aim
	var mouse := get_viewport().get_mouse_position()
	var me: Dictionary = state.players[you]
	if state.phase == "chase":
		var child := AimHelp.under(camera, mouse, state.players, you)
		if not child.is_empty():
			return atan2(child.z - me.z, child.x - me.x)
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		return 0.0
	return atan2(hit.z - me.z, hit.x - me.x)


## Where a throw goes: the aim, helped a little when it is at an enemy. A pass
## keeps the plain aim.
func _throw_angle() -> float:
	var toward := _aim_angle()
	var me: Dictionary = state.players[you]
	if state.phase != "chase" or state.sandal.holder != you or me.team == state.attackTeam:
		return toward
	var power: float = pending.power if pending.throw else maxf(charge, 0.0)
	var speed: float = lerpf(cfg.throwMinSpeed, cfg.throwMaxSpeed, power)
	return AimHelp.assist(toward, state.players, me, speed, cfg.attackerSpeed)


func _process(delta: float) -> void:
	_mind_film()
	quality.watching = playing and not (_in_intro or hud.pause_panel.visible or hud.result.visible)
	_count_waiting(delta)
	if _warming:
		return
	if stage.visible == playing:
		_show_stage(not playing)
	if (playing and hud.result.visible) != cheer.visible:
		_show_cheer(not cheer.visible)
	_update_sound(delta)
	if not playing:
		hud.controls.enabled = false
		return
	if _in_intro:
		hud.intro.advance()
		if not hud.intro.running:  # played out, or tapped away
			_in_intro = false
			hud.set_playing_view(true)
			hud.flash("MULAI!", 1.4)
			sounds.play("whistle", -4.0)
	_update_touch()
	if charge >= 0.0:
		if not _dragging:
			charge = minf(1.0, charge + delta)
		if state.sandal.holder != you:
			charge = -1.0
	var events := []
	var sandal_was: String = state.sandal.state
	var held_back: bool = _in_intro or hud.pause_panel.visible or hud.queue.asking
	var paused: bool = online == null and held_back  # only solo play can pause
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if hud.controls.move != Vector2.ZERO:
		move = hud.controls.move
	if touch_mode and pending.dodge and move == Vector2.ZERO:  # dodge the way you face
		move = Vector2.from_angle(state.players[you].yaw)
	var out: Dictionary = {} if session == null else session.advance({
		"mx": move.x, "mz": move.y, "aim": _aim_angle() if pending["pass"] else _throw_angle(), "power": pending.power,
		"throw": pending.throw, "pass": pending["pass"], "dodge": pending.dodge, "grab": pending.grab,
		"interact": Input.is_action_pressed("interact") or hud.controls.building,
	}, delta, held_back)
	if out.has("sent"):
		if pending.throw:
			_strength = pending.power
		_tap_aim = null
		pending.throw = false
		pending["pass"] = false
		pending.dodge = false
		pending.grab = false
	if out.has("state"):
		state = out.state
		events = out.events
	if state.round != shown_round:
		shown_round = state.round
		sandals.reset()
		move_fx.clear()
		_line_up()
		_announce_round()
		sounds.play("whistle", -4.0)
	if state.has("lesson"):
		_follow_lesson()
	for ev in events:
		if ev.type == "pickup" and sandal_was == "pass":
			_catch(int(ev.player))
		_on_event(ev.type, int(ev.player))
	if _ending and state.has("summary"):
		_ending = false
		_finish_match()
	if state.has("water"):
		field.set_water(state.water)
		move_fx.water = state.water
	_draw(delta)
	_mark_taps()
	move_fx.update(kids, state.players, 0.0 if paused else delta)
	_footsteps(delta)
	_building(delta)
	if state.has("lesson"):
		hud.update_lesson(state, state.players[you], delta)
	else:
		hud.update_match(state, state.players[you], delta)
	hud.charge_bar.visible = charge >= 0.0
	hud.charge_bar.value = maxf(charge, 0.0)


## Puts every child where the simulation now has them, back on their feet.
func _line_up() -> void:
	for i in kids.size():  # no sliding across the field
		var p: Dictionary = state.players[i]
		kids[i].reset()
		kids[i].position = Vector3(p.x, 0, p.z)
		kids[i].rotation.y = -p.yaw
	_bench.clear()
	hud.screen_fx.clear()


## A pass arrives: the one who gets it holds it up, the one who sent it claps.
func _catch(player: int) -> void:
	var kid := kids[player]
	kid.was_holding = true  # a catch, not a stoop to pick up
	kid.act("catch")
	if _passer >= 0 and _passer != player:
		kids[_passer].act("clap")
	_shout("TANGKAP!", "tangkap", kid.position)
	if player == you:
		_buzz([35])


## The teammate a pass is on its way to: the one nearest its line of flight.
func _receiver() -> int:
	if _passer < 0 or state.sandal.state != "pass":
		return -1
	var from := Vector2(state.sandal.x, state.sandal.z)
	var way := Vector2(sandals.travel.x, sandals.travel.z).normalized()
	var best := -1
	var near := 1.5
	for p in state.players:
		if p.team != state.players[_passer].team or p.id == _passer or not p.alive:
			continue
		var to := Vector2(p.x, p.z) - from
		var off := absf(way.cross(to)) if to.dot(way) > 0.0 else to.length()
		if off < near and to.length() < 3.5:
			near = off
			best = p.id
	return best


## Where a knocked-out child sits: the next place along the near edge.
func _bench_of(player: int) -> Vector3:
	if not _bench.has(player):
		var team: int = state.players[player].team
		var taken := _bench.keys().filter(func(id: int) -> bool: return int(state.players[id].team) == team).size()
		_bench[player] = Vector3(-cfg.fieldHalfW + 2.0 + taken * 1.0 + team * 9.0, 0, cfg.fieldHalfH + 0.9)
	return _bench[player]


## A sandal has found a child: they go down, the others react, and if it
## happens to you the screen and the phone make sure you know.
func _knock_out(player: int) -> void:
	var kid := kids[player]
	var lesson := state.has("lesson")
	var way := Vector3(sandals.travel.x, 0, sandals.travel.z)
	if way.length() < 0.5:  # too close to tell: assume it came from the front
		way = -Vector3(cos(-kid.rotation.y), 0, sin(-kid.rotation.y))
	kid.knock(way, kid.position if lesson else _bench_of(player), lesson)

	var victim: Dictionary = state.players[player]
	for p in state.players:
		var other := kids[p.id]
		if p.id != player and p.team == victim.team and p.alive and not other.knocked_out() \
				and other.position.distance_to(kid.position) < 7.0:
			other.act("dismay")
	if _thrower >= 0 and state.players[_thrower].team != victim.team:
		kids[_thrower].act("cheer")
		kids[_thrower].feel("melet", 2.0)

	if player == you:
		_quake = 1.0
		if lesson:
			hud.screen_fx.flash(Ui.RED, 0.55)
		else:
			hud.screen_fx.knocked_out(state.phase == "chase")
		_buzz([250, 80, 250, 80, 450])
	elif _thrower == you:
		hud.screen_fx.flash(Ui.YELLOW, 0.35)
		_buzz([70, 50, 140])
	elif victim.team == state.players[you].team:
		hud.screen_fx.flash(Ui.RED, 0.22)
		_buzz([60])


## Vibrates the phone, where the browser can: milliseconds on, off, on...
## A short one does not cut off a longer one still going.
func _buzz(pattern: Array) -> void:
	var length: int = pattern.reduce(func(sum: int, ms: int) -> int: return sum + ms, 0)
	var now := Time.get_ticks_msec()
	if now + length < _buzzing_until:
		return
	_buzzing_until = now + length
	if js:
		JavaScriptBridge.eval("navigator.vibrate && navigator.vibrate(%s)" % JSON.stringify(pattern), true)


## Starts each step of the lesson cleanly, and celebrates its end.
func _follow_lesson() -> void:
	var lesson: Dictionary = state.lesson
	if lesson.step != lesson_step:
		lesson_step = lesson.step
		charge = -1.0
		sandals.reset()
		move_fx.clear()
		hud.flash("", 0.0)
		_line_up()
		if lesson_step == "done":
			sounds.play("win")
	if lesson.has("drill"):
		var key := "%s%d" % [lesson.step, int(lesson.drill.pace)]
		if int(lesson.drill.best) > int(_records.get(key, 0)):
			_records[key] = int(lesson.drill.best)
			_remember("lempar.drill", JSON.stringify(_records))
	if lesson.solved and not _praised:
		sounds.play("place3")
	_praised = lesson.solved


func _draw(delta: float) -> void:
	var smooth := 1.0 - exp(-30.0 * delta)
	var lesson_on := state.has("lesson")
	var receiver := _receiver()
	var attackers := 0  # still in the game, while the chase is on
	if not lesson_on and state.phase == "chase":
		for p in state.players:
			if p.alive and p.team == state.attackTeam:
				attackers += 1
	var holds := []  # [grabber, held child, share of the time left]
	for i in kids.size():
		var p: Dictionary = state.players[i]
		var kid := kids[i]
		var gripping: int = p.get("holds", -1)
		var caught: int = p.get("heldBy", -1)
		if caught >= 0:
			holds.append([caught, i, float(p.grip) / float(cfg.grabTime)])
		if lesson_on and p.alive and kid.knocked_out():  # the lesson lets you try again
			kid.reset()
			kid.position = Vector3(p.x, 0, p.z)
			hud.screen_fx.clear()
		if kid.knocked_out():
			pass  # the fall and the walk off are the child's own
		elif not p.alive and not lesson_on:  # out before we could see it happen
			kid.position = _bench_of(i)
			kid.rotation.y = PI / 2
		elif p.alive:
			var target := Vector3(p.x, 0, p.z)
			# Your predicted child is already smooth; easing would only delay it.
			kid.position = target if p.get("predicted", false) else kid.position.lerp(target, smooth)
			var yaw: float = p.yaw
			if gripping >= 0:  # whoever holds on faces whom they hold
				var other: Dictionary = state.players[gripping]
				yaw = atan2(other.z - p.z, other.x - p.x)
			kid.rotation.y = lerp_angle(kid.rotation.y, -yaw, smooth)
		var celebrate: bool = state.phase in ["roundEnd", "matchEnd"] and p.team == state.roundWon and p.alive
		var mood := ""
		if not lesson_on and state.phase in ["throw", "chase"]:
			mood = "wait" if p.team == state.attackTeam else ("guard" if state.phase == "chase" else "bored")
		kid.watch = sandals.flying if state.sandal.y > -1.0 else null
		kid.flustered = attackers == 1 and p.alive and p.team == state.attackTeam and state.players.size() > 2
		if celebrate and state.phase == "matchEnd":
			kid.feel("juara", 1.0)
		kid.head_look.brace = gripping >= 0
		kid.head_look.planted = not p.moving
		kid.head_look.strain = caught >= 0
		if gripping >= 0:
			kid.reach(held_marks.grip(gripping))
		else:
			kid.reach(sandals.flying if i == receiver else null)
		kid.animate(delta, p, celebrate, mood, charge if i == you else -1.0)
		if gripping >= 0 or caught >= 0:
			kid.head_look.target = kids[gripping if gripping >= 0 else caught]
	var me := kids[you]
	held_marks.show_holds(holds, kids, camera, delta, camera.unproject_position(me.position + Vector3(0, 1.85, 0)))
	you_ring.position = me.position
	var mine: Dictionary = state.players[you]
	var cool: float = mine.get("dodgeCool", 0.0) if state.phase == "chase" and mine.alive else 0.0
	_ring_fill.set_shader_parameter("fill", 1.0 - cool / cfg.dodgeCooldown)

	sandals.update(state, kids, delta)
	var lesson: Dictionary = state.get("lesson", {})
	var cast: Array = lesson.get("cast", [])
	for i in kids.size():
		kids[i].visible = lesson.is_empty() or float(i) in cast
	sandals.flying.visible = state.sandal.y > -1.0  # a lesson step may have no use for it
	var target = lesson.get("target")
	_goal.visible = target != null
	if target != null:
		_goal.position = Vector3(target.x, 0.05, target.z)
		_goal.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.006))

	var s: Dictionary = state.sandal
	aim.visible = s.holder == you and state.players[you].alive and not _swung() and not _in_intro
	if aim.visible:
		var power := maxf(charge, 0.0)
		var speed: float = lerpf(cfg.throwMinSpeed, cfg.throwMaxSpeed, power)
		if state.phase == "throw":
			var rise: float = AimGuide.RISE + cfg.throwLob * maxf(0.0, power - cfg.throwLobFrom)
			aim.update(me.position, _throw_angle(), speed, rise, true)
		else:
			aim.update(me.position, _throw_angle(), speed)

	var at := sandals.flying.position
	var want := Vector3((me.position.x + at.x) * 0.2, 0, (me.position.z + at.z) * 0.15)
	want = (me.position + Vector3(0, 0.9, 0)).lerp(want, inverse_lerp(0.25, 1.0, zoom_level))
	focus = focus.lerp(want, 1.0 - exp(-3.0 * delta))
	if not cheer.visible:  # the result has its own view
		_aim_camera(focus, cfg.fieldHalfW)
		if _in_intro:
			_circle_camera()
	# A short jolt when something is hit.
	_quake = maxf(_quake - delta * 1.8, 0.0)
	var jolt := maxf(sandals.shake * sandals.shake * 0.22, _quake * _quake * 0.6)
	var now := Time.get_ticks_msec()
	camera.position += Vector3(sin(now * 0.087), cos(now * 0.111), 0) * jolt
	hud.place_marker(camera.unproject_position(me.position + Vector3(0, 1.85, 0)))
	_name_people()
	hud.chat.follow(func(player: int) -> Vector2:
		# Clear of the name, or of the arrow over your own child.
		return camera.unproject_position(kids[player].position + Vector3(0, 1.9, 0)) \
			- Vector2(0, 56 if player == you else 24), delta)


## The opening scene: low around the stack, then back up to the playing view.
func _circle_camera() -> void:
	var blend := hud.intro.camera_blend()
	var around := PI * 0.75 - hud.intro.elapsed() * 0.32
	var near := Vector3(cos(around) * 7.0, 3.2, sin(around) * 7.0)
	camera.position = near.lerp(camera.position, blend)
	camera.look_at(Vector3(0, 0.7, 0).lerp(focus, blend))


## Nicknames over everybody who is a person, friend or rival.
func _name_people() -> void:
	if online == null:
		return
	var tags := []
	for member in online.room.get("members", []):
		var i: int = member.player
		if i >= 0 and i != you and i < kids.size():
			tags.append([camera.unproject_position(kids[i].position + Vector3(0, 1.9, 0)), member.name,
				int(state.players[i].team)])
	hud.set_tags(tags)
	hud.set_net(online.ping_now(), online.jitter_ms(), online.server_late_ms)


## Only your own child's steps: a whole team's would be a din.
func _footsteps(delta: float) -> void:
	var me: Dictionary = state.players[you]
	if (online == null and hud.pause_panel.visible) or not (me.alive and me.moving):
		_step_wait = 0.0
		return
	_step_wait -= delta
	if _step_wait <= 0.0:
		sounds.play("step", -7.0, 1.0, _on_screen(kids[you].position))
		_step_wait = 0.16 if me.dodging else 0.27


## Sandals nudged into place, heard for as long as the progress bar fills.
func _building(delta: float) -> void:
	var progress: float = state.progress
	_build_wait -= delta
	if progress > _built and _build_wait <= 0.0:
		sounds.play("build", -5.0, 1.0, _on_screen(Vector3.ZERO))
		_build_wait = 0.32
	_built = progress


## The music that suits the moment, the rising whoosh of a throw being wound up,
## and the clock in a round's last seconds.
func _update_sound(delta: float) -> void:
	_result_time = _result_time + delta if playing and hud.result.visible else 0.0
	var left: float = state.get("timer", 0.0) if playing else 0.0
	var chasing: bool = playing and not _in_intro and state.phase == "chase" and not state.has("lesson")
	var tune := "menu"
	if playing and hud.result.visible:  # the winning or losing tune has it first
		tune = "menu" if _result_time > 4.0 else ""
	elif playing:
		tune = "tense" if chasing and left <= HURRY else "match"
	sounds.music("" if _covered == "film" else tune)  # so that it begins when the film ends

	var second := ceili(left)
	if chasing and second != _second and second > 0 and second <= TICKING:
		sounds.play("tick", -4.0, 1.25 if second <= 3 else 1.0)
	_second = second

	var winding := playing and charge >= 0.0
	if winding and _windup == null:
		_windup = sounds.play("windup", -8.0)
	elif not winding and _windup != null:
		if _windup.stream in Sounds.EFFECTS.windup:  # its voice may have been reused
			_windup.stop()
		_windup = null


## Your child, held up large for a moment. The lesson and the training field
## have their own things to say.
func _face_pop(mood: String, word: String) -> void:
	if state.has("lesson"):
		return
	_dress_face()
	hud.face_pop.pop(mood, word)


func _dress_face() -> void:
	var me: Dictionary = state.players[you]
	hud.face_pop.dress([int(me.team), int(me.slot), _place_of(cfg), _look_of(you)])


## A tune and a cheer when your team takes it, a falling one when it does not.
func _result_sound(winner: int) -> void:
	if winner == int(state.players[you].team):
		sounds.play("win")
		sounds.play("cheer")
	else:
		sounds.play("lose")


func _announce_round() -> void:
	var role := "PENYERANG: robohkan dan susun!" if state.attackTeam == state.players[you].team \
		else "PENJAGA: kenai lawan!"
	var title := "Babak %d" % (state.round + 1) if state.round < state.rounds else "Babak tambahan"
	hud.flash("%s - Kamu %s" % [title, role], 3.0)


func _on_event(type: String, player: int) -> void:
	var mine := player == you
	var kid: Kid = kids[player] if player >= 0 else null
	# Your own throw that has already been acted out is not acted out twice.
	var acted := mine and type in ["throw", "pass"] and _swung()
	sandals.on_event(type, kid, state, (Time.get_ticks_msec() - _swung_at) / 1000.0 if acted else 0.0)
	match type:
		"throw", "pass":
			_passer = player if type == "pass" else -1
			_thrower = player if type == "throw" else -1
			if acted:
				_swung_at = -SWUNG_FOR
			else:
				sounds.play(type, 0.0, 1.0, _on_screen(kid.position))
				kid.act(type)
			# Behind the thrower: the sandal leaves the other way.
			var yaw: float = state.players[player].yaw
			_shout("SYUUT!", "syuut", kid.position - Vector3(cos(yaw), 0, sin(yaw)) * 1.6)
		"pickup":
			sounds.play("catch", -3.0, 1.0, _on_screen(kid.position))
		"grab":
			sounds.play("catch", -1.0, 0.8, _on_screen(kid.position))
			if mine:
				_face_pop("panik", "LEPASIN!")
				_buzz([90, 40, 90])
		"knockdown":
			if _thrower == you:
				_face_pop("juara", "MANTAP!")
			sounds.play("knockdown", 0.0, 1.0, _on_screen(Vector3.ZERO))
			sounds.play("yell", -9.0)
			hud.flash("BRAK! Tumpukan roboh!")
			_shout("BRAK!", "brak", Vector3.ZERO)
			_quake = maxf(_quake, 0.55)
			hud.screen_fx.flash(Ui.YELLOW, 0.4)
			_buzz([110, 50, 110])
		"hit":
			if mine:
				_face_pop("pusing", "ADUH!")
			elif _thrower == you:
				_face_pop("melet", "WEK!")
			sounds.play("hit", 0.0, 1.0, _on_screen(kid.position))
			_shout("PLAK!", "plak", kid.position)
			_knock_out(player)
			if not mine and not state.get("lesson", {}).has("drill"):  # yours is told by the screen itself
				hud.flash("Kena! Lawan tereliminasi." if _thrower == you else "Kena!", 1.6)
		"place":
			if state.placed >= 3:
				if state.players[you].team == state.attackTeam:
					_face_pop("senang", "JADI!")
				hud.screen_fx.flash(Ui.GREEN, 0.4)
				_buzz([80, 60, 80, 60, 200])
			else:
				_buzz([40])
			sounds.play("place%d" % clampi(state.placed, 1, 3), -1.0)
			_shout("SUSUN %d/3" % state.placed, "jadi" if state.placed >= 3 else "susun", Vector3.ZERO)
		"aim":
			_shout("AWAS!", "awas", kid.position)
		"miss":
			kid.feel("kesal", 2.2)
			sounds.play("miss", -4.0, 1.0, _on_screen(kid.position))
			# Your own opening throw says what was wrong with it.
			var word := "MELESET!"
			if mine and state.phase == "throw" and _strength >= 0.0:
				if _strength < WEAK_THROW:
					word = "KURANG KENCANG!"
				elif _strength > HARD_THROW:
					word = "KEKENCANGAN!"
			_strength = -1.0
			_shout(word, "meleset", kid.position)
		"wave":
			sounds.play("wave", -5.0)
			_shout("OMBAK!", "ombak", Vector3(-3, 0, -cfg.fieldHalfH * 0.35))
		"roundEnd":
			var won: bool = state.roundWon == state.players[you].team
			hud.screen_fx.flash(Ui.GREEN if won else Ui.RED, 0.3)
			_buzz([60, 60, 60, 60, 200] if won else [300])
			if state.phase != "matchEnd":  # the last round has the result's own sound
				_result_sound(state.roundWon)
			var team: String = Hud.TEAMS[state.roundWon]
			if state.roundWon == state.attackTeam:
				hud.flash("Susunan jadi! Poin untuk %s" % team, 3.5)
			else:
				hud.flash("Penjaga (%s) menang babak ini" % team, 3.5)
		"decided":  # nobody can catch up, so the match ends with this round
			var ahead: int = 0 if state.score[0] > state.score[1] else 1
			hud.flash("Tak terkejar! %s sudah pasti menang" % Hud.TEAMS[ahead], 3.5)
			_shout("TAK TERKEJAR!", "tamat", Vector3.ZERO)
		"matchEnd":
			if hud.result.visible:  # told again after being away
				return
			_ending = true


## The match is over and its numbers are in: the result takes the screen.
func _finish_match() -> void:
	_result_sound(state.winner)
	_result_people = _people()
	hud.show_result(state, _result_people)
	if _public:  # nothing is left to do in there, and others may want the place
		_forget_room()
		hud.set_online(false)
		hud.result.buttons(false, false, true)


## Everybody in the match with what they did, for the result.
func _people() -> Array:
	var names := {}
	if online:
		for member in online.room.get("members", []):
			names[member.player] = member.name
	elif _recall("lempar.name") != "":
		names[you] = _recall("lempar.name")
	else:
		names[you] = "Kamu"
	var out := []
	# No bot is called what a person here is called.
	var boys := BOYS.filter(func(one: String) -> bool: return one not in names.values())
	var girls := GIRLS.filter(func(one: String) -> bool: return one not in names.values())
	for p in state.players:
		if not names.has(p.id):
			var boy: bool = Kid.LOOKS[(int(p.slot) + int(p.team) * 3) % Kid.LOOKS.size()].face == "boy"
			names[p.id] = (boys if boy else girls).pop_front()
		out.append({"name": names[p.id], "team": int(p.team), "slot": int(p.slot), "you": p.id == you,
			"best": state.summary.mvp[int(p.team)] == p.id, "look": kids[p.id].get_meta("look"),
			"stats": state.summary.stats[p.id]})
	return out


func _shout(value: String, kind: String, at: Vector3) -> void:
	# High above what it is about; over the stack higher still, clear of the
	# sandals flying out. The throw shout stays low, under your arrow.
	var height := 3.0
	if kind == "syuut":
		height = 0.9
	elif kind in ["brak", "susun", "jadi", "tamat"]:
		height = 4.6
	elif kind == "plak":  # beside the child, not over the name tag or the arrow
		at += Vector3(1.6, 0, 0)
		height = 1.2
	hud.shout(value, kind, camera.unproject_position(at + Vector3(0, height, 0)))
