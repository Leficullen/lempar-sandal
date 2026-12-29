extends Node
## Draws every map, child and effect once behind a loading screen. A browser
## gets a shader ready only when it first draws with it, which would otherwise
## make the first match stutter.

signal done

const Looks := preload("res://scripts/looks.gd")
const MapPicker := preload("res://scripts/art/map_picker.gd")
const MoveFx := preload("res://scripts/art/move_fx.gd")
const SandalFx := preload("res://scripts/art/sandal_fx.gd")
const TapMarks := preload("res://scripts/art/tap_marks.gd")
const AimGuide := preload("res://scripts/aim_guide.gd")
const FRAMES := 3  # drawn for each map: one is enough to compile, the rest to settle

var main: Node  # whose field, camera and graphics level are used


func _ready() -> void:
	var cover := _cover()
	var label: Label = cover.get_child(0).get_child(0)
	var camera := Camera3D.new()
	camera.fov = 60
	add_child(camera)
	camera.position = Vector3(0, 26, 24)
	camera.look_at(Vector3.ZERO)
	var maps: Array = MapPicker.MAPS.filter(MapPicker.offered)
	for i in maps.size():
		if main.playing:  # back into a match already: leave its field alone
			break
		label.text = "Menyiapkan lapangan… %d%%" % roundi(100.0 * i / maps.size())
		var config: Dictionary = main.MENU_FIELD.duplicate()
		config.map = maps[i]
		main._build_field(config)
		main.stage.set_shown(false)
		var things := _things(maps[i])
		main.quality.dress()
		camera.make_current()
		for frame in FRAMES:
			await get_tree().process_frame
			if main.playing:
				break
			_stir(things, frame)
		things.queue_free()
	done.emit()
	queue_free()


func _cover() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var back := ColorRect.new()
	back.color = Color("f2b27a")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	var label := Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 36)
	label.add_theme_color_override("font_color", Color("4a2a18"))
	back.add_child(label)
	return layer


## A child in every hairstyle and both teams' colours, and every effect.
func _things(place: String) -> Node3D:
	var all := Node3D.new()
	add_child(all)
	for i in Looks.HAIRS.size():
		var kid := Kid.new()
		kid.setup(i % 2, 0, place, -1, [i, i % 5, i % 8, i % 8])
		kid.position = Vector3(-7 + (i % 8) * 2, 0, 2 + (i / 8) * 2)
		all.add_child(kid)
		kid._stars.visible = true  # as over a child who was hit
	for i in Looks.SANDALS.size():
		Looks.make_sandal(all, i)
	var sandal := SandalFx.new()
	all.add_child(sandal)
	sandal.place_shadow(sandal.shadow(), Vector3(0, 1, 4))
	sandal.dust(Vector3(1, 0, 4), 4, 1.0)
	for x in 3:
		sandal.trail(Vector3(x, 1, 4), true, 0.02)
	var move := MoveFx.new()
	all.add_child(move)
	move.burst(Vector3(-1, 0, 4), 6, 1.0)
	var aim := AimGuide.new()
	all.add_child(aim)
	var marks := TapMarks.new()
	all.add_child(marks)
	marks.show_marks([["pass", Vector3(-3, 0, 4)], ["hit", Vector3(3, 0, 4)]])
	return all


## Faces are pictures of their own: each is put on once, so it is loaded.
func _stir(things: Node3D, frame: int) -> void:
	for thing in things.get_children():
		if thing is Kid:
			thing._wear(Kid.MOODS[frame % Kid.MOODS.size()])
