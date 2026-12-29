extends "res://scripts/art/signs.gd".Screen
## "Cara Bermain": four pages, each a picture and a few short lines.

const Signs := preload("res://scripts/art/signs.gd")
const Pictures := preload("res://scripts/art/help_pictures.gd")
const TABS := ["TUJUAN", "MENYERANG", "MENJAGA", "KONTROL"]
const TEXT := [
	"[center]Dua tim bergantian. [color=#ff9a86][b]Penyerang[/b][/color] merobohkan tumpukan sandal lalu menyusunnya lagi.\n[color=#9cc4ff][b]Penjaga[/b][/color] berusaha mengenai mereka sebelum susunan jadi.\nSusunan jadi = 1 poin. 6 babak; kalau seri, ada babak tambahan, lalu yang menyusun lebih cepat menang.[/center]",
	"[center]Tiap penyerang punya [b]3 lemparan[/b], masing-masing [b]10 detik[/b]. Habis? Giliran teman berikutnya.\nSemua gagal = tanpa poin. Setelah roboh ada [b]90 detik[/b]; yang sudah terpasang tetap terpasang.\nBergerak, menghindar, atau kena = sandal yang sedang dipasang batal.[/center]",
	"[center]Penjaga [b]pemegang sandal tidak bisa jalan[/b]: klik/sentuh teman buat oper, atau lawan yang [b]diam[/b] buat melempar.\nHanya [b]lemparan[/b] yang masih kencang yang bikin keluar, sampai babak berikutnya.\nOperan dan sandal tergeletak aman. Semua penyerang kena atau waktu habis = penjaga menang.\nTanpa sandal? [b]PEGANG[/b] (tombol E) lawan di dekatmu: dia lambat, tak bisa menyusun.[/center]",
	"[center]Menghindar bisa dipakai lagi setelah [b]2,5 detik[/b]; lihat lingkaran di kakimu.\nMenghindar juga melepaskanmu kalau dipegang penjaga.\nMain sendiri: Esc menghentikan permainan. Main bareng: permainan tetap jalan.[/center]",
]

## The controls page with thumbs.
const TOUCH_CONTROLS := "[center]Menghindar bisa dipakai lagi setelah [b]2,5 detik[/b]; lihat tombol HINDAR.\nDipegang penjaga? Tekan LEPAS.\nTombol jeda ada di kanan atas. Main bareng: permainan tetap jalan.[/center]"

var touch := false:
	set(value):
		touch = value
		_picture.touch = value
var _picture := Pictures.new()
var _words := RichTextLabel.new()
var _tabs: Array[Signs.Sign] = []


func _init() -> void:
	super(0.6)


func _ready() -> void:
	Signs.board(page, Rect2(190, 14, 900, 692), false)
	Signs.title(page, "CARA BERMAIN", Vector2(640, 54), 34)
	for i in TABS.size():
		var tab := Signs.sign_button(page, Rect2(232 + i * 208, 90, 196, 52), TABS[i], 14, Signs.TAN,
			0.01 if i % 2 else -0.01, 0.0, 110 + i)
		tab.pressed.connect(open.bind(i))
		_tabs.append(tab)
	Signs.card(page, Rect2(222, 154, 836, 346), Signs.CREAM)
	_picture.position = Vector2(230, 162)
	_picture.size = Vector2(820, 330)
	page.add_child(_picture)
	Signs.card(page, Rect2(222, 510, 836, 114), Signs.SLATE)
	_words.bbcode_enabled = true
	_words.position = Vector2(236, 521)
	_words.size = Vector2(808, 98)
	_words.add_theme_color_override("default_color", Signs.PALE)
	_words.add_theme_font_size_override("normal_font_size", 17)
	_words.add_theme_font_size_override("bold_font_size", 17)
	page.add_child(_words)
	Signs.sign_button(page, Rect2(530, 632, 220, 58), "TUTUP", 24, Signs.RED, -0.014, 0.0, 120).pressed.connect(hide)
	visibility_changed.connect(func():
		if visible:
			open(0))
	open(0)


func open(index: int) -> void:
	_picture.page = index
	_picture.queue_redraw()
	_words.text = TOUCH_CONTROLS if touch and index == 3 else TEXT[index]
	for i in _tabs.size():
		_tabs[i].repaint(Signs.GOLD if i == index else Signs.TAN)
