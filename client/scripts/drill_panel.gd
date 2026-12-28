extends Control
## Over the training field: how it is going, and what to train at which pace.

signal chosen(kind: String, pace: int)

const Signs := preload("res://scripts/art/signs.gd")
const Ui := preload("res://scripts/art/ui_style.gd")
const KINDS := {"drillThrow": "LEMPAR", "drillDodge": "HINDAR"}
const PACES := ["PELAN", "SEDANG", "CEPAT"]
const HINTS := {"drillThrow": ["Bidik anak biru, tahan klik kiri, lalu lepas. Yang lari: bidik di depannya.",
		"Geser tombol LEMPAR ke arah anak biru, lalu lepas. Yang lari: bidik di depannya."],
	"drillDodge": ["Lihat AWAS! lalu lari ke samping, atau tekan SPASI sambil jalan.",
		"Lihat AWAS! lalu lari ke samping, atau tekan HINDAR sambil jalan."]}

var touch := false
var record := 0  # the best ever at this exercise and pace

var _kind := ""
var _pace := -1
var _kinds := {}
var _paces: Array[Signs.Sign] = []
var _score: Label
var _streak: Label
var _hint: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	Signs.card(self, Rect2(-330, 12, 660, 150), Signs.SLATE)
	for i in KINDS.size():
		var kind: String = KINDS.keys()[i]
		var one := Signs.sign_button(self, Rect2(-318, 22 + i * 52, 132, 46), KINDS[kind], 16, Signs.TAN, 0.0, 0.0, 220 + i)
		one.pressed.connect(func(): chosen.emit(kind, maxi(_pace, 0)))
		_kinds[kind] = one
	for i in PACES.size():
		var one := Signs.sign_button(self, Rect2(-172 + i * 118, 74, 110, 46), PACES[i], 15, Signs.TAN, 0.0, 0.0, 223 + i)
		one.pressed.connect(func(): chosen.emit(_kind, i))
		_paces.append(one)
	_score = Ui.label(self, "", 26, Ui.YELLOW, 5)
	_score.position = Vector2(-172, 22)
	_score.size = Vector2(346, 44)
	_streak = Ui.label(self, "", 17, Signs.PALE)
	_streak.position = Vector2(186, 22)
	_streak.size = Vector2(136, 98)
	_hint = Ui.label(self, "", 15, Signs.PALE)
	_hint.position = Vector2(-324, 128)
	_hint.size = Vector2(648, 28)
	hide()


## `drill` is the simulation's: {pace, tries, good, streak, best}.
func update(kind: String, drill: Dictionary) -> void:
	show()
	if kind != _kind or int(drill.pace) != _pace:
		_kind = kind
		_pace = int(drill.pace)
		for one in _kinds:
			_kinds[one].repaint(Signs.GREEN if one == kind else Signs.TAN)
		for i in _paces.size():
			_paces[i].repaint(Signs.GOLD if i == _pace else Signs.TAN)
	_hint.text = HINTS[kind][1 if touch else 0]
	_score.text = "%s  %d / %d" % ["KENA" if kind == "drillThrow" else "LOLOS", drill.good, drill.tries]
	_streak.text = "Beruntun\n%d\nRekor %d" % [drill.streak, maxi(record, int(drill.best))]
