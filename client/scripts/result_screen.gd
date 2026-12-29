extends "res://scripts/art/signs.gd".Screen
## Who won, the best of each team, and then everybody's numbers. The two best
## stand on the stage behind (result_stage.gd) until the boards cover it.

signal rematch_pressed
signal lobby_pressed
signal leave_pressed

const Ui := preload("res://scripts/art/ui_style.gd")
const Signs := preload("res://scripts/art/signs.gd")
const TEAMS := ["MERAH", "BIRU"]
const TEAM_COLORS := [Ui.RED, Ui.BLUE]
const WOODS := [Signs.RED, Signs.BLUE]
const APPLAUSE := 3.2  # seconds for the two best before the boards come
## The numbers, as the server names them, and what heads their column.
const COLUMNS := [["hits", "Kena"], ["knocks", "Roboh"], ["placed", "Susun"], ["assists", "Umpan"],
	["dodges", "Hindar"], ["points", "POIN"]]
const FIRST := 236.0  # where the columns start on a board
const STEP := 57.0

var _confetti := Confetti.new()
var _heading := Control.new()  # the banner, its words and the score, dropped in together
var _banner: Signs.Plank
var _title: Signs.Baked
var _digits: Array[Signs.Baked] = [null, null]
var _best: Array[Panel] = []  # under the best of each team
var _boards: Array[Control] = []
var _tables: Array[Control] = []
var _buttons := Control.new()
var _again: Signs.Sign
var _lobby: Signs.Sign
var _leave: Signs.Sign
var _waiting: Panel
var _until_boards := -1.0


func _init() -> void:
	super(0.12)


func _ready() -> void:
	add_child(_confetti)
	move_child(_confetti, 0)  # behind the signs
	_heading.size = Vector2(1280, 150)
	_heading.pivot_offset = Vector2(640, 76)
	_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_heading)
	Signs.hang(_heading, [380, 900], 30)
	_banner = Signs.plank(_heading, Rect2(280, 20, 720, 112), Signs.RED, -0.01, 0.0, 130)
	for team in 2:
		var centre := Vector2(190 + team * 900, 78)
		var lid := Signs.lid(_heading, 58.0, TEAM_COLORS[team])
		lid.position = centre - lid.size / 2.0

	for team in 2:
		var slate := Signs.card(page, Rect2(262 + team * 396, 520, 360, 84), Signs.SLATE)
		Medal.pin(slate, Vector2(40, 42), 27.0)
		for line in [["", 21, Ui.YELLOW, 8.0], ["", 17, Signs.PALE, 42.0]]:
			var label := Ui.label(slate, line[0], line[1], line[2])
			label.position = Vector2(70, line[3])
			label.size = Vector2(280, 32)
		_best.append(slate)

	for team in 2:
		var board := Control.new()
		board.position = Vector2(24 + team * 624, 150)
		board.size = Vector2(608, 440)
		board.pivot_offset = board.size / 2.0
		board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(board)
		_boards.append(board)
		var table := Control.new()
		table.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_child(table)
		_tables.append(table)

	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_buttons)
	_again = Signs.sign_button(_buttons, Rect2(446, 616, 370, 86), "MAIN LAGI", 38, Signs.GREEN, -0.012, 36.0, 140)
	_again.pressed.connect(func(): rematch_pressed.emit())
	_waiting = Signs.card(_buttons, Rect2(430, 632, 420, 52), Signs.SLATE, "Menunggu tuan rumah...", 20)
	_lobby = Signs.sign_button(_buttons, Rect2(70, 628, 320, 64), "KEMBALI KE LOBI", 20, Signs.BLUE, 0.012, 0.0, 141)
	_lobby.pressed.connect(func(): lobby_pressed.emit())
	_leave = Signs.sign_button(_buttons, Rect2(890, 628, 320, 64), "MENU UTAMA", 19, Signs.TAN, 0.012, 0.0, 142)
	_leave.pressed.connect(func(): leave_pressed.emit())
	buttons(false, false)


## Offline the player may always play again; in a room only the host decides;
## after a match between strangers everyone may look for another.
func buttons(in_room: bool, host: bool, public := false) -> void:
	_again.write("CARI LAGI" if public else "MAIN LAGI")
	_again.visible = public or not in_room or host
	_lobby.visible = in_room and host and not public
	_waiting.visible = in_room and not host and not public
	_leave.write("KELUAR DARI RUANG" if in_room and not public else "MENU UTAMA")


## `winner` is a team, or below zero for a draw. `people` has one entry per
## child: {name, team, you, best, stats}.
func announce(winner: int, score: Array, people: Array) -> void:
	_banner.wood = Signs.TAN if winner < 0 else WOODS[winner]
	_banner.queue_redraw()
	if _title:
		_title.queue_free()
	_title = Signs.title(_heading, "SERI!" if winner < 0 else "%s MENANG!" % TEAMS[winner], Vector2(640, 78), 52, Ui.YELLOW)
	for team in 2:
		if _digits[team]:
			_digits[team].queue_free()
		_digits[team] = Signs.title(_heading, str(int(score[team])), Vector2(190 + team * 900, 78), 50)
		_fill(team, people.filter(func(one: Dictionary) -> bool: return one.team == team))
	_confetti.visible = winner >= 0
	show()
	_pop(_heading, 0.0)
	for team in 2:
		_boards[team].hide()
		if _best[team].visible:
			_pop(_best[team], 0.35 + team * 0.2)
	_buttons.hide()
	_until_boards = APPLAUSE if _best[0].visible or _best[1].visible else 0.6


func _process(delta: float) -> void:
	if _until_boards < 0.0 or not is_visible_in_tree():
		return
	_until_boards -= delta
	if _until_boards < 0.0:
		_show_boards()


## A tap or a click does not wait for the applause to end.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _until_boards >= 0.0 and _until_boards < APPLAUSE - 0.6:
		_until_boards = 0.0


func _show_boards() -> void:
	for team in 2:
		_best[team].hide()
		_boards[team].show()
		_pop(_boards[team], team * 0.12)
	_buttons.show()
	_pop(_buttons, 0.25)


## One team's board: a row for each child, the best first.
func _fill(team: int, rows: Array) -> void:
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.best if a.best != b.best else a.stats.points > b.stats.points)
	var best: Array = rows.filter(func(one: Dictionary) -> bool: return one.best)
	_best[team].visible = not best.is_empty()
	if not best.is_empty():
		_best[team].get_child(1).text = "MVP %s" % TEAMS[team]
		_best[team].get_child(2).text = "%s · %d poin" % [best[0].name, best[0].stats.points]

	var table := _tables[team]
	for child in table.get_children():
		child.queue_free()
	var step := minf(62.0, 336.0 / rows.size())
	var tall := 92.0 + step * rows.size()
	Signs.board(table, Rect2(0, 0, 608, tall + 8.0), false, 230 + team * 10, ["red", "blue"][team])
	Signs.plank(table, Rect2(16, 8, 196, 48), WOODS[team], -0.012, 0.0, 236 + team, false)
	Signs.title(table, TEAMS[team], Vector2(114, 32), 22)
	for i in COLUMNS.size():
		var head := Ui.label(table, COLUMNS[i][1], 14, Signs.CREAM, 5)
		head.position = Vector2(FIRST + i * STEP, 34)
		head.size = Vector2(STEP, 26)
	for i in rows.size():
		_row(table, rows[i], Rect2(14, 66 + i * step, 580, step - 6.0))


func _row(table: Control, one: Dictionary, rect: Rect2) -> void:
	var paper := Ui.panel(table, rect, Ui.YELLOW if one.you else Signs.CREAM, 10, 3)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var room := 208.0
	var left := 12.0
	if one.best:
		Medal.pin(paper, Vector2(26, rect.size.y / 2.0), minf(19.0, rect.size.y * 0.42))
		left = 50.0
		room = 170.0
	var wide := Ui.font().get_string_size(one.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var name := Ui.label(paper, one.name, int(19.0 * minf(1.0, room / wide)))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.position = Vector2(left, 0)
	name.size = Vector2(room, rect.size.y)
	for i in COLUMNS.size():
		var key: String = COLUMNS[i][0]
		var value := int(one.stats[key])
		var label := Ui.label(paper, str(value), 21 if key == "points" else 18,
			Ui.RED if key == "points" else (Ui.INK if value > 0 else Color("a08d72")))
		label.position = Vector2(FIRST - rect.position.x + i * STEP, 0)
		label.size = Vector2(STEP, rect.size.y)


func _pop(part: Control, delay: float) -> void:
	part.scale = Vector2.ONE * 0.6
	part.modulate.a = 0.0
	var tween := part.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(part, "scale", Vector2.ONE, 0.4).set_delay(delay)
	tween.parallel().tween_property(part, "modulate:a", 1.0, 0.2).set_delay(delay)


## A gold bottle cap with a star, for the best of a team.
class Medal extends Control:
	const Ui := preload("res://scripts/art/ui_style.gd")

	static func pin(parent: Node, at: Vector2, radius: float) -> void:
		var out := Medal.new()
		out.size = Vector2.ONE * radius * 2.0
		out.position = at - out.size / 2.0
		out.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(out)

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		draw_circle(c, r, Ui.INK, true, -1.0, true)
		draw_circle(c, r - 2.5, Color("f0b323"), true, -1.0, true)
		var star := PackedVector2Array()
		for i in 10:
			star.append(c + Vector2.from_angle(-PI / 2 + i * TAU / 10.0) * r * (0.72 if i % 2 == 0 else 0.32))
		draw_colored_polygon(star, Color("fff6d8"))
		star.append(star[0])
		draw_polyline(star, Ui.INK, 1.6, true)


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
