extends "res://scripts/art/signs.gd".Screen
## Who won, the score, and where to go next.

signal rematch_pressed
signal lobby_pressed
signal leave_pressed

const Ui := preload("res://scripts/art/ui_style.gd")
const Signs := preload("res://scripts/art/signs.gd")
const TEAMS := ["MERAH", "BIRU"]
const TEAM_COLORS := [Ui.RED, Ui.BLUE]

var _confetti := Confetti.new()
var _heading := Control.new()  # the banner and its words, dropped in together
var _banner: Signs.Plank
var _title: Signs.Baked
var _digits: Array[Signs.Baked] = [null, null]
var _score_board := Control.new()
var _again: Signs.Sign
var _lobby: Signs.Sign
var _leave: Signs.Sign
var _waiting: Panel


func _init() -> void:
	super(0.2)


func _ready() -> void:
	add_child(_confetti)
	move_child(_confetti, 0)  # behind the signs
	_heading.size = Vector2(1280, 200)
	_heading.pivot_offset = Vector2(640, 112)
	_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_heading)
	Signs.hang(_heading, [360, 920], 60)
	_banner = Signs.plank(_heading, Rect2(250, 44, 780, 138), Signs.RED, -0.016, 0.0, 130)

	_score_board.size = Vector2(1280, 720)
	_score_board.pivot_offset = Vector2(640, 310)
	_score_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_score_board)
	Signs.board(_score_board, Rect2(430, 204, 420, 218), false, 135)
	for team in 2:
		var centre := Vector2(532 + team * 216, 306)
		var lid := Signs.lid(_score_board, 72.0, TEAM_COLORS[team])
		lid.position = centre - lid.size / 2.0
		var name := Ui.label(_score_board, TEAMS[team], 18, Signs.CREAM, 6)
		name.position = centre + Vector2(-80, 78)
		name.size = Vector2(160, 28)

	_again = Signs.sign_button(page, Rect2(426, 446, 406, 94), "MAIN LAGI", 40, Signs.GREEN, -0.016, 40.0, 140)
	_again.pressed.connect(func(): rematch_pressed.emit())
	_waiting = Signs.card(page, Rect2(430, 464, 420, 52), Signs.SLATE, "Menunggu tuan rumah...", 20)
	_lobby = Signs.sign_button(page, Rect2(450, 560, 380, 66), "KEMBALI KE LOBI", 21, Signs.BLUE, 0.014, 0.0, 141)
	_lobby.pressed.connect(func(): lobby_pressed.emit())
	_leave = Signs.sign_button(page, Rect2(490, 642, 300, 56), "MENU UTAMA", 18, Signs.TAN, -0.012, 0.0, 142)
	_leave.pressed.connect(func(): leave_pressed.emit())
	buttons(false, false)


## Offline the player may always play again; in a room only the host decides.
func buttons(in_room: bool, host: bool) -> void:
	_again.visible = not in_room or host
	_lobby.visible = in_room and host
	_waiting.visible = in_room and not host
	_leave.write("KELUAR DARI RUANG" if in_room else "MENU UTAMA")
	_leave.position.y = 642 if _lobby.visible else 566


## `winner` is a team, or below zero for a draw.
func announce(winner: int, score: Array) -> void:
	_banner.wood = Signs.TAN if winner < 0 else [Signs.RED, Signs.BLUE][winner]
	_banner.queue_redraw()
	if _title:
		_title.queue_free()
	_title = Signs.title(_heading, "SERI!" if winner < 0 else "%s MENANG!" % TEAMS[winner], Vector2(640, 112), 60, Ui.YELLOW)
	for team in 2:
		if _digits[team]:
			_digits[team].queue_free()
		_digits[team] = Signs.title(_score_board, str(int(score[team])), Vector2(532 + team * 216, 306), 60)
	_confetti.visible = winner >= 0
	show()
	_pop(_heading, 0.0)
	_pop(_score_board, 0.25)


func _pop(part: Control, delay: float) -> void:
	part.scale = Vector2.ONE * 0.4
	part.modulate.a = 0.0
	var tween := part.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(part, "scale", Vector2.ONE, 0.45).set_delay(delay)
	tween.parallel().tween_property(part, "modulate:a", 1.0, 0.2).set_delay(delay)


## Paper flags and sandals thrown in the air, falling for as long as it is up.
class Confetti extends Control:
	const Ui := preload("res://scripts/art/ui_style.gd")

	var _bits: Array = []  # [node, fall speed, sway, spin]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _ready() -> void:
		var colors := [Ui.RED, Ui.YELLOW, Color("fff3d6"), Ui.BLUE, Ui.GREEN]
		var view := get_viewport_rect().size
		for i in 70:
			var flag := Polygon2D.new()
			flag.polygon = PackedVector2Array([Vector2(-8, -5), Vector2(8, -5), Vector2(0, 11)])
			flag.color = colors[i % colors.size()]
			_add(flag, view, randf_range(40, 90), randf_range(1.5, 4.0))
		for i in 8:
			var sandal := Ui.sandal_icon(self, Vector2.ZERO, randf_range(44, 70), colors[i % 3], colors[(i + 3) % 5])
			_add(sandal, view, randf_range(60, 120), randf_range(0.6, 1.6))

	func _add(node: CanvasItem, view: Vector2, speed: float, spin: float) -> void:
		if not node.get_parent():
			add_child(node)
		node.position = Vector2(randf_range(0, view.x), randf_range(-40, view.y))
		node.rotation = randf_range(0, TAU)
		_bits.append([node, speed, randf_range(0, TAU), spin * (1.0 if randf() < 0.5 else -1.0)])

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		for bit in _bits:
			var node: CanvasItem = bit[0]
			bit[2] += delta * 2.0
			node.position += Vector2(sin(bit[2]) * 30.0, bit[1]) * delta
			node.rotation += bit[3] * delta
			if node.position.y > size.y + 60.0:
				node.position = Vector2(randf_range(0, size.x), -60.0)
