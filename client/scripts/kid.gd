class_name Kid
extends Node3D
## A child character facing +X, drawn from the model built by
## scripts/make_character.py. All children share one body and one set of
## animations; hair, face and colours make them different.
##
## What a child does is worked out here, from its entry in the simulation's
## snapshot and from what the game says has just happened. None of it changes
## the match.

## A knocked-out child has hit the ground.
signal fell(at: Vector3)

const MODEL := preload("res://models/anak.glb")
## The expressions, painted by scripts/face.py for a boy and a girl: plain,
## keen, joyful, startled, hurt, sad, a blink, cheeky (tongue out), taking aim,
## panicked, cross, starry-eyed and dazed.
const MOODS := ["biasa", "semangat", "senang", "kaget", "aduh", "sedih", "kedip",
	"melet", "fokus", "panik", "kesal", "juara", "pusing"]
## The expression that goes with a movement; any other wears the plain one.
const MOOD_OF := {
	"run": "semangat", "charge": "fokus", "throw": "semangat", "pass": "semangat", "build": "fokus",
	"call": "semangat", "fist": "semangat", "warmup": "semangat", "ready": "semangat",
	"cheer": "senang", "clap": "senang", "catch": "senang", "toss": "senang",
	"dodge": "kaget", "skid": "kaget", "fall_back": "aduh", "fall_front": "aduh",
	"get_up": "sedih", "trudge": "sedih", "dismay": "sedih", "sit": "sedih",
}
const SULK := 9.0  # seconds from the hit until a child on the bench cheers up
const BLINK := 0.13
## Seconds from a hit until the stars stop circling.
const DAZED := 2.45
## A sandal this near and this fast makes a child's eyes go wide.
const SCARE_REACH := 2.6
const SCARE_SPEED := 7.0
const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/child_outline.gdshader")
const Looks := preload("res://scripts/looks.gd")
const HeadLook := preload("res://scripts/art/head_look.gd")
const Feet := preload("res://scripts/art/feet.gd")
const LOOPING := ["idle", "run", "hold", "build", "sit", "cheer", "trudge", "call", "warmup", "fist",
	"ready", "knees", "toss"]
const OUTLINED := ["skin", "skin_arms", "skin_legs", "face", "hair", "shirt", "shirt_long", "shorts", "skirt", "jilbab", "campus", "art", "cap"]
const OUTLINE_WIDTH := 0.004
const LONG_SLEEVED := ["HomeVeil", "SchoolVeil", "Campus", "GuestVeil"]
const LONG_LEGGED := ["HomeVeil", "Campus", "Guest", "GuestVeil"]
const PARTS := 5  # at most, in one mesh; as in toon.gdshader
const OVERLAY := 4  # the place of a face among the pictures
## The strip the hairstyles take their colours from, in the order of
## scripts/hair.py: hair, hair ties, the peci and the lighter streaks, then the
## short sides fading from hair to skin (as at the model's own skin colour).
const HAIR_SWATCHES := [Color("30262e"), Color("e05568"), Color("2a2832"), Color("66535f"), Color("30262e"),
	Color("5c4c4c"), Color("806860"), Color("a47866"), Color("cc7a50")]
const FADE := 4  # where the fade begins in HAIR_SWATCHES
const RUN_SPEED := 4.6  # metres a second, as an attacker runs
## Movements played once: how long each lasts, and how much of it still plays
## when the child is already running again.
const ACTIONS := {
	"throw": [0.72, 0.3], "pass": [0.52, 0.2], "dodge": [0.52, 0.3], "catch": [0.86, 0.15],
	"skid": [0.5, 0.0], "pickup": [0.5, 0.0], "clap": [0.8, 0.0], "dismay": [1.5, 0.0], "cheer": [1.2, 0.0],
}
## What a child with nothing to do gets up to, by how the match stands for
## them, and for how long.
const FIDGETS := {
	"wait": ["call", "warmup", "fist", "scratch"],  # an attacker, for a turn
	"guard": ["knees", "clap", "warmup"],  # a defender, ready to pounce
	"bored": ["scratch", "stretch", "kick", "wipe", "look"],  # a defender, before the fall
}
const FIDGET_TIME := {"call": 2.1, "warmup": 1.9, "fist": 2.0, "scratch": 1.8, "knees": 2.4, "clap": 0.8,
	"stretch": 2.0, "kick": 1.4, "wipe": 1.5, "look": 2.4, "toss": 2.2}
const BLENDS := {"dodge": 0.05, "throw": 0.06, "pass": 0.08, "catch": 0.08, "fall_back": 0.05,
	"fall_front": 0.05, "get_up": 0.3, "trudge": 0.25, "sit": 0.4}
## Where a child glancing about looks, one place after another.
const GLANCES := [Vector3(1.0, 0.8, 2.5), Vector3(0.6, 0.9, -2.8), Vector3(2.0, 2.8, -0.6), Vector3(2.0, 0.2, 1.0)]
# The knock-out, in seconds from the hit.
const IMPACT := 0.09  # stock still for a moment
const LANDED := 0.52
const GET_UP := 1.35
const WALK_OFF := 2.85

const SHIRTS := [Color("d8432f"), Color("2f6fd1")]
## The maps where the children come as they are, in the team's colour.
const HOME := ["kampung", "nelayan"]
# At school both teams wear a white shirt: MERAH as primary school (SD) pupils,
# BIRU as junior high (SMP), told apart by cap, tie and shorts or skirt.
const SHIRT_WHITE := Color("f6f4ee")
const UNIFORMS := [Color("c92f27"), Color("24346e")]
## The strip the small uniform pieces take their colours from, after the team's
## own: belt and shoes, collar and pocket, badge, socks (scripts/uniform.py).
const UNIFORM_SWATCHES := [Color("141214"), Color("e6ebf2"), Color("f2cc4d"), Color("f5f5f0")]
# On campus (the Stulo Pacil map) MERAH wears the faculty's white jacket and
# BIRU its blue one, painted on a sheet each (JACKET_ART). These are the colours
# of the strip the trousers and sneakers take theirs from, in the order of
# scripts/jacket.py: three places not used, then trousers and sneakers.
const CAMPUS := [
	[Color.BLACK, Color.BLACK, Color.BLACK, Color("3d5a80"), Color("f4f2ec")],
	[Color.BLACK, Color.BLACK, Color.BLACK, Color("b39a74"), Color("f4f2ec")],
]
const JACKET_ART := [preload("res://models/jaket_white.png"), preload("res://models/jaket_blue.png")]
## What the lounge's onlookers wear: anything but the two teams' colours.
const GUEST_TOPS := [Color("6f8f6a"), Color("c99a3c"), Color("8c3f46"), Color("5b6270"), Color("d8d0bd"),
	Color("4f7d86"), Color("2f2f36"), Color("a9684a")]
const GUEST_TROUSERS := [Color("33343c"), Color("4a5f7d"), Color("8a7456"), Color("26272c")]
const VEILS := [Color("d9c3a5"), Color("3a3038"), Color("9fa9b5"), Color("e9e4d8"), Color("7c5560")]
# One look for each place in a team; the second team starts further down the
# list so that the two teams do not mirror each other.
const LOOKS := [
	{"hair": "crop", "face": "boy", "skin": 1.00, "shorts": Color("fff5de"), "size": 1.00},
	{"hair": "pony", "face": "girl", "skin": 1.07, "shorts": Color("3c5488"), "size": 0.98, "jilbab": true},
	{"hair": "spike", "face": "boy", "skin": 0.88, "shorts": Color("8a6a46"), "size": 1.04},
	{"hair": "bob", "face": "girl", "skin": 1.02, "shorts": Color("a8434a"), "size": 0.96},
	{"hair": "peci", "face": "boy", "skin": 0.94, "shorts": Color("4a4a52"), "size": 1.02},
	{"hair": "twin", "face": "girl", "skin": 0.92, "shorts": Color("e8d9b0"), "size": 0.95, "jilbab": true},
	{"hair": "side", "face": "boy", "skin": 1.10, "shorts": Color("4f7a5c"), "size": 1.01},
]

var player: AnimationPlayer
var skeleton: Skeleton3D
var hand_bone := -1
var current := ""
var was_holding := false
var watch: Node3D  # what the head follows
var head_look := HeadLook.new()
var feet := Feet.new()
var flustered := false  # the last attacker left in, who looks it

var _model: Node3D
var _size := Vector3.ONE
var _action := ""
var _acted := 0.0  # seconds into the action
var _fidget := ""
var _fidget_left := 1.0  # of the fidget, or until the next one
var _last := Vector3.INF
var _speed := 0.0
var _yaw := 0.0
var _ran := 0.0
var _squash := 0.0
var _dodging := false
var _phase := randf()  # so that no two children move in step
var _clock := 0.0
var _guest := false
var _faces := {}  # mood -> picture
var _face: ShaderMaterial
var _mood := ""
var _mood_left := 0.0  # seconds before the expression may change
var _feeling := ""  # about something that has just happened; see feel()
var _feeling_left := 0.0
var _slipped := false  # a sandal is going past a dodging child
var _blink := randf_range(0.5, 4.0)  # until the next one; below zero, blinking
var _watched := Vector3.INF  # where the thing being watched was
var _glance := Node3D.new()
var _stars := Node3D.new()
# Knocked out: seconds since the hit, or below zero.
var _ko := -1.0
var _ko_from := Vector3.ZERO
var _ko_dir := Vector3.ZERO
var _ko_clip := ""
var _ko_bench := Vector3.ZERO
var _ko_stays := false
var _ko_pace := 0.0
var _ko_landed := false

static var _star: ArrayMesh
static var _strips := {}  # colours -> the strip of them
static var _painted := {}  # "boy" or "girl" -> mood -> picture


## `place` is the map, which decides the clothes: "kampung", "sekolah",
## "stulo" or "nelayan". A `guest`, numbered from 0, is one of the lounge's onlookers rather
## than a player. `chosen` is how a player wants their child: see looks.gd.
func setup(team: int, slot: int, place := "kampung", guest := -1, chosen := []) -> void:
	var look: Dictionary = LOOKS[(slot + team * 3) % LOOKS.size()] if chosen.is_empty() else Looks.dress(chosen)
	# A child who chose a jilbab wears it at home too.
	var jilbab: bool = look.get("jilbab", false) and (place not in HOME or look.has("chosen"))
	var hair: String = look.hair
	if jilbab:
		hair = "jilbab"
	elif place == "sekolah":  # flat enough to go under a cap
		hair = "cap" if look.face == "boy" else "capbob"
	var model: Node3D = MODEL.instantiate()
	model.rotation.y = PI / 2  # the file faces +Z, a Kid faces +X
	add_child(model)
	_model = model
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	hand_bone = skeleton.find_bone("hand_r")
	_guest = guest >= 0
	_faces = _expressions(look.face)
	for anim_name in LOOPING:
		player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	var outfit := _outfit(look.face, place, jilbab, guest >= 0)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var what := str(mesh.name).trim_prefix("Shade_")
		if what not in ["Body", outfit, "Hair_" + hair] or (guest >= 0 and mesh.name != what):
			mesh.free()
		elif mesh.name == what:  # and not only the shape of a shadow
			mesh.material_override = _cartoon(mesh.mesh.get_meta("parts"), team, look, place, guest, outfit)
	_size = Vector3.ONE * 1.12 * look.size
	scale = _size
	skeleton.add_child(head_look)
	skeleton.add_child(feet)
	feet.stand_on(self, model.find_child("Body", true, false), skeleton)
	add_child(_glance)
	_make_stars()


## Which of the outfits put together by import/join_child.gd the child has on.
func _outfit(face: String, place: String, jilbab: bool, guest: bool) -> String:
	if place == "stulo":
		return ("GuestVeil" if jilbab else "Guest") if guest else "Campus"
	if place == "sekolah":  # long sleeves go with the jilbab
		return "SchoolBoy" if face == "boy" else ("SchoolVeil" if jilbab else "SchoolGirl")
	if jilbab:  # long sleeves and trousers
		return "HomeVeil"
	return "Beach" if place == "nelayan" and face == "boy" else "Home"


## All of a boy's or a girl's faces, loaded once so that none is waited for
## during play.
static func _expressions(who: String) -> Dictionary:
	if not _painted.has(who):
		_painted[who] = {}
		for mood: String in MOODS:
			_painted[who][mood] = load("res://models/face_%s_%s.png" % [who, mood])
	return _painted[who]


static func _strip(colours: Array) -> ImageTexture:
	var key := str(colours)
	if not _strips.has(key):
		var image := Image.create(colours.size(), 1, false, Image.FORMAT_RGBA8)
		for i in colours.size():
			image.set_pixel(i, 0, colours[i])
		_strips[key] = ImageTexture.create_from_image(image)
	return _strips[key]


## HAIR_SWATCHES for skin this light: the far end of the fade is the skin, and
## the steps before it follow it part of the way.
static func _hair_colours(skin: float) -> Array:
	var out := HAIR_SWATCHES.duplicate()
	for i in range(FADE + 1, out.size()):
		var light := lerpf(1.0, skin, float(i - FADE) / (out.size() - 1 - FADE))
		var colour: Color = out[i]
		out[i] = Color(colour.r * light, colour.g * light, colour.b * light)
	return out


## The cartoon material of a joined mesh, its parts coloured for this child.
func _cartoon(parts: Array, team: int, look: Dictionary, place: String, guest: int, outfit: String) -> ShaderMaterial:
	var tints := PackedColorArray()
	var looks := PackedVector4Array()
	var pictures := PackedInt32Array()
	var widths := PackedFloat32Array()
	tints.resize(PARTS)
	looks.resize(PARTS)
	pictures.resize(PARTS)
	widths.resize(PARTS)
	var textures: Array[Texture2D] = []
	var toon := ShaderMaterial.new()
	toon.shader = TOON
	for i in parts.size():
		var part: String = parts[i].name
		var cut: float = parts[i].cut
		var tint: Color = parts[i].tint
		var texture: Texture2D = parts[i].texture
		match part:
			"shirt", "shirt_long":
				if guest >= 0:
					tint = GUEST_TOPS[guest % GUEST_TOPS.size()]
				else:
					tint = SHIRTS[team] if place in HOME else SHIRT_WHITE
			"shorts":
				tint = UNIFORMS[team] if place == "sekolah" else look.shorts
			"skirt":
				tint = UNIFORMS[team]
			"uniform", "cap":
				tint = Color.WHITE
				texture = _strip([UNIFORMS[team]] + UNIFORM_SWATCHES)
			"campus":
				tint = Color.WHITE
				var colours: Array = CAMPUS[team].duplicate()
				if place in HOME:
					colours[3] = look.shorts
				if guest >= 0:
					colours[3] = GUEST_TROUSERS[guest % GUEST_TROUSERS.size()]
				texture = _strip(colours)
			"art":
				tint = Color.WHITE
				texture = JACKET_ART[team]
				cut = 0.5
			"hair":
				tint = Color.WHITE
				texture = _strip(_hair_colours(look.skin))
			"jilbab":
				if look.has("chosen") and place in HOME:
					tint = VEILS[3]
				elif place == "stulo":
					tint = VEILS[(guest if guest >= 0 else team * 3) % VEILS.size()]
			"skin", "skin_arms", "skin_legs", "skin_dark", "face":
				tint = Color(tint.r * look.skin, tint.g * look.skin, tint.b * look.skin)
		var softness := 0.12
		var fill := 0.0
		var shaded := 1.0
		if part.begins_with("skin") or part == "face":
			softness = 0.6  # a hard edge splits the face
			fill = 0.45
		if part in ["skin", "skin_arms", "skin_legs", "shirt", "shirt_long", "shorts"]:
			shaded = 0.4  # a soft shadow under the chin and the shirt's hem
		if part == "hair":  # soft, or the locks would run into one black shape
			softness = 0.25
			fill = 0.35
			shaded = 0.45
		if part == "face":
			shaded = 0.25  # keep the face readable
			pictures[i] = OVERLAY
			_face = toon
			_wear("biasa")
		elif texture:
			if texture not in textures:
				textures.append(texture)
				toon.set_shader_parameter("picture_%d" % textures.size(), texture)
			pictures[i] = textures.find(texture) + 1
		var covered: bool = (part == "skin_arms" and outfit in LONG_SLEEVED) or (part == "skin_legs" and outfit in LONG_LEGGED)
		if covered:
			tint.a = 0.0  # left out, so that no elbow or knee comes through
		tints[i] = tint
		looks[i] = Vector4(softness, fill, shaded, cut)
		# Hair is drawn with a finer line, so that its locks keep their shape.
		var width := OUTLINE_WIDTH * (0.65 if part == "hair" else 1.0)
		widths[i] = width if part in OUTLINED and not covered else 0.0
	toon.set_shader_parameter("tints", tints)
	toon.set_shader_parameter("looks", looks)
	toon.set_shader_parameter("pictures", pictures)
	var line := ShaderMaterial.new()
	line.shader = OUTLINE
	line.set_shader_parameter("widths", widths)
	line.set_shader_parameter("looks", looks)
	if textures:
		line.set_shader_parameter("picture_1", textures[0])
	toon.next_pass = line
	return toon


## The face follows the body: this runs wherever a child is shown, in a match,
## behind the menu or behind the result.
func _process(delta: float) -> void:
	var mood: String = MOOD_OF.get(current, "biasa")
	var scared := _scared(delta)
	_feeling_left -= delta
	# A sandal dodged earns a tongue out.
	if current == "dodge" and scared:
		_slipped = true
	elif _slipped and current != "dodge":
		_slipped = false
		if _ko < 0.0:
			feel("melet", 1.4)
	if _ko >= 0.0:
		mood = "aduh" if _ko < LANDED else ("pusing" if _ko < DAZED else ("sedih" if _ko < SULK else "biasa"))
	elif current == "sit" and _guest:
		mood = "biasa"  # an onlooker, not a loser
	elif flustered or head_look.strain:
		mood = "panik"
	elif scared:
		mood = "kaget"
	elif head_look.brace:
		mood = "semangat"
	elif _feeling_left > 0.0:
		mood = _feeling
	_mood_left -= delta
	_blink -= delta
	if _blink < -BLINK:
		_blink = randf_range(1.8, 5.0)
	if _mood != "kedip" and mood != _mood and _mood_left > 0.0 and mood != "aduh":
		return  # hold it long enough to be read
	if mood == "biasa" and _blink < 0.0:
		mood = "kedip"
	_wear(mood)


## Wears `mood` for some seconds whatever the child is doing, unless they are
## hurt or startled meanwhile.
func feel(mood: String, seconds: float) -> void:
	_feeling = mood
	_feeling_left = seconds


func _wear(mood: String) -> void:
	if mood == _mood:
		return
	_mood = mood
	_mood_left = 0.0 if mood in ["biasa", "kedip"] else 0.35
	_face.set_shader_parameter("overlay", _faces[mood])


## Whether the sandal in the air is about to go past, or into, this child.
func _scared(delta: float) -> bool:
	if not is_instance_valid(watch) or not watch.is_inside_tree():
		_watched = Vector3.INF
		return false
	var at := watch.global_position
	var moved := Vector3.ZERO if _watched == Vector3.INF else at - _watched
	_watched = at
	if head_look.reach_for != null or current in ["throw", "pass", "catch", "cheer", "clap"]:
		return false  # it is on its way to a friend, or was one's own
	var gap := global_position + Vector3.UP * 0.8 - at
	return gap.length() < SCARE_REACH and moved.length() > SCARE_SPEED * delta and moved.dot(gap) > 0.0


## Where a held sandal belongs: the palm.
func hand_position() -> Vector3:
	return skeleton.global_transform * (skeleton.get_bone_global_pose(hand_bone) * Vector3(0, 0.07, 0))


## The palm and the way it is turned: Y runs along the fingers, Z out of the
## palm.
func hand_transform() -> Transform3D:
	var bone := skeleton.global_transform * skeleton.get_bone_global_pose(hand_bone)
	return Transform3D(bone.basis.orthonormalized(), bone * Vector3(0, 0.07, 0))


## Plays one of the movements in ACTIONS, from the start.
func act(action: String) -> void:
	_action = action
	_acted = 0.0
	if current == action:
		player.stop(true)
	current = ""
	if action in ["dodge", "skid"]:
		_squash = 1.0 if action == "skid" else 0.6


## Both arms go out to meet it, or come back with null.
func reach(thing: Node3D) -> void:
	head_look.reach_for = thing


func knocked_out() -> bool:
	return _ko >= 0.0


## A sandal travelling in `direction` has hit: the child flies off their feet,
## lies dazed, gets up and drags over to `bench`, or stays put if `stays`.
func knock(direction: Vector3, bench: Vector3, stays := false) -> void:
	_ko = 0.0
	_ko_from = position
	_ko_dir = direction.normalized()
	# Hit in the front they go over backwards, hit from behind on their face.
	var front := Vector3(cos(rotation.y), 0, -sin(rotation.y)).dot(_ko_dir) <= 0.0
	_ko_clip = "fall_back" if front else "fall_front"
	var face := -_ko_dir if front else _ko_dir
	rotation = Vector3(0, -atan2(face.z, face.x), 0)
	_ko_bench = bench
	_ko_stays = stays
	_ko_pace = 0.0
	_ko_landed = false
	_action = ""
	_squash = 1.0
	current = ""
	_model.position.z = 0.0
	head_look.target = null
	head_look.reach_for = null
	head_look.brace = false
	head_look.strain = false


## Back to a child who has just walked on: a new round, or another try.
func reset() -> void:
	_ko = -1.0
	_action = ""
	_fidget = ""
	_fidget_left = randf_range(0.8, 3.0)
	_last = Vector3.INF
	_speed = 0.0
	_ran = 0.0
	_squash = 0.0
	_dodging = false
	was_holding = true  # whoever starts with the sandal does not stoop for it
	current = ""
	rotation = Vector3(0, rotation.y, 0)
	scale = _size
	_model.position.z = 0.0
	_stars.visible = false
	head_look.target = null
	head_look.reach_for = null
	head_look.brace = false
	head_look.strain = false
	flustered = false
	_feeling_left = 0.0
	_slipped = false


## How far above the hand a sandal being tossed for fun is.
func toss_lift() -> float:
	if current != "toss":
		return 0.0
	var k := (fposmod(player.current_animation_position, 1.1) - 0.24) / 0.62
	return 3.0 * k * (1.0 - k) if k > 0.0 and k < 1.0 else 0.0


## `state` is the child's entry in a snapshot. `mood` says what standing about
## looks like, one of FIDGETS or "" to stand quietly. `charge` is how far a
## throw is wound up, or below zero.
func animate(delta: float, state: Dictionary, celebrate: bool, mood := "", charge := -1.0) -> void:
	_clock += delta
	if _ko >= 0.0:
		_fall(delta)
		return
	var moved := Vector3.ZERO if _last == Vector3.INF else position - _last
	_last = position
	var speed := moved.length() / maxf(delta, 0.001)
	_speed = lerpf(_speed, minf(speed, 12.0), 1.0 - exp(-14.0 * delta))
	var turning := wrapf(-rotation.y - _yaw, -PI, PI) / maxf(delta, 0.001)
	_yaw = -rotation.y

	if not state.alive:  # already out when this child was first seen
		_play("sit")
		player.speed_scale = 1.0
		head_look.target = watch
		return

	var moving: bool = state.moving
	var holding: bool = state.get("holding", false)
	if state.dodging and not _dodging:
		act("dodge")
	_dodging = state.dodging
	if holding and not was_holding and not moving:
		act("pickup")
	was_holding = holding
	if moving:
		_ran += delta
	else:
		if _ran > 0.35 and _action == "":
			act("skid")
		_ran = 0.0
	if _action != "":
		_acted += delta
		if _acted >= ACTIONS[_action][0] or (moving and _acted > ACTIONS[_action][1]):
			_action = ""

	var next := ""
	if celebrate:
		next = "cheer"
	elif state.building:
		next = "build"
	elif _action != "":
		next = _action
	elif charge >= 0.0:
		next = "charge"
	elif moving:
		next = "run"
	if next == "":
		next = _stand(delta, holding, mood)
	else:
		_fidget = ""
		_fidget_left = randf_range(0.8, 3.0)
	_play(next)

	match next:
		"run":  # the run clip is slower than a child in this game
			player.speed_scale = 1.45 * clampf(_speed / RUN_SPEED, 0.45, 1.5)
			# Dragging someone, the feet go back the way the child is pulling.
			if head_look.brace and moved.dot(Vector3.RIGHT.rotated(Vector3.UP, rotation.y)) < 0.0:
				player.speed_scale = -player.speed_scale
		"charge":
			player.speed_scale = 1.0
			player.seek(clampf(charge, 0.0, 1.0), true)
		_:
			player.speed_scale = 1.0

	head_look.target = watch
	if holding or next in ["build", "charge", "throw", "pass", "dodge", "cheer"]:
		head_look.target = null
	elif _fidget == "look" and next not in ["run", "catch"]:
		_glance.position = GLANCES[int(_clock / 0.8 + _phase * 4.0) % GLANCES.size()]
		head_look.target = _glance

	# Bank into turns, lean with speed, shake a little when fully wound up.
	var bank := 0.0
	var lean := 0.0
	if next == "run":
		var share := clampf(_speed / RUN_SPEED, 0.0, 1.2)
		bank = clampf(turning * 0.12, -0.46, 0.46) * minf(share, 1.0)
		lean = -0.12 * share
	var k := 1.0 - exp(-12.0 * delta)
	rotation.x = lerp_angle(rotation.x, bank, k)
	rotation.z = lerp_angle(rotation.z, lean, k)
	if next == "charge" and charge > 0.9:
		rotation.x += sin(_clock * 70.0) * 0.015
	# A guard shifts from foot to foot.
	var sway := sin(_clock * TAU / 1.1 + _phase * TAU) * 0.08 if next == "ready" else 0.0
	_model.position.z = lerpf(_model.position.z, sway, k)
	_stretch(delta)


## What to do with nothing to do.
func _stand(delta: float, holding: bool, mood: String) -> String:
	var base := "hold" if holding else ("ready" if mood == "guard" else "idle")
	var pool: Array = (["toss"] if mood != "" else []) if holding else FIDGETS.get(mood, [])
	_fidget_left -= delta
	if _fidget != "" and (_fidget_left <= 0.0 or _fidget not in pool):
		_fidget = ""
		_fidget_left = randf_range(1.5, 4.5)
	elif _fidget == "" and _fidget_left <= 0.0 and not pool.is_empty():
		_fidget = pool.pick_random()
		_fidget_left = FIDGET_TIME[_fidget]
	if _fidget == "" or _fidget == "look":
		return base
	return _fidget


func _play(clip: String) -> void:
	if current == clip:
		return
	current = clip
	player.play(clip, BLENDS.get(clip, 0.15))
	if clip in ["idle", "ready", "call", "warmup", "fist", "knees"]:
		player.seek(_phase * player.current_animation_length, true)


func _stretch(delta: float) -> void:
	_squash = maxf(0.0, _squash - delta * 5.0)
	var s := sin(_squash * PI) * 0.1
	scale = _size * Vector3(1.0 + s, 1.0 - s, 1.0 + s)


func _fall(delta: float) -> void:
	_ko += delta
	var pace := 1.0
	if _ko < IMPACT:
		_play(_ko_clip)
		pace = 0.12
	elif _ko < GET_UP:
		_play(_ko_clip)
	if _ko < GET_UP:  # knocked off their feet, a metre along the sandal's way
		var k := clampf((_ko - IMPACT) / 0.5, 0.0, 1.0)
		position = _ko_from + _ko_dir * (1.0 - (1.0 - k) * (1.0 - k))
	if not _ko_landed and _ko > LANDED:
		_ko_landed = true
		_squash = 0.8
		fell.emit(position)
	_stars.visible = _ko > LANDED and _ko < DAZED
	if _ko >= WALK_OFF and not _ko_stays:
		var to := _ko_bench - position
		if to.length() > 0.06:
			if _ko_pace == 0.0:  # a long way off is walked faster
				_ko_pace = clampf(to.length() / 4.0, 1.8, 3.5)
			position = position.move_toward(_ko_bench, _ko_pace * delta)
			rotation.y = lerp_angle(rotation.y, -atan2(to.z, to.x), 1.0 - exp(-10.0 * delta))
			_play("trudge")
			pace = _ko_pace / 1.35
		else:
			rotation.y = lerp_angle(rotation.y, PI / 2.0, 1.0 - exp(-8.0 * delta))  # facing the field
			_play("sit")
			head_look.target = watch
	elif _ko >= WALK_OFF:
		_play("idle")
	elif _ko >= GET_UP:
		_play("get_up")
	player.speed_scale = pace
	_stretch(delta)
	_circle_stars()


func _make_stars() -> void:
	if _star == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 10:
			var a := PI / 2.0 + i * PI / 5.0
			var b := a + PI / 5.0
			var from := 1.0 if i % 2 == 0 else 0.45
			var to := 0.45 if i % 2 == 0 else 1.0
			for point in [Vector3.ZERO, Vector3(cos(a), sin(a), 0) * from, Vector3(cos(b), sin(b), 0) * to]:
				tool.add_vertex(point)
		_star = tool.commit()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("ffd23f")
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_star.surface_set_material(0, mat)
	for i in 3:
		var star := MeshInstance3D.new()
		star.mesh = _star
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stars.add_child(star)
	_stars.top_level = true
	_stars.visible = false
	add_child(_stars)


func _circle_stars() -> void:
	if not _stars.visible:
		return
	var head := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin
	_stars.global_position = head + Vector3.UP * 0.42
	for i in 3:
		var a := _ko * 6.0 + i * TAU / 3.0
		var star: Node3D = _stars.get_child(i)
		star.position = Vector3(cos(a) * 0.32, sin(a * 2.0) * 0.05, sin(a) * 0.2)
		star.scale = Vector3.ONE * 0.085
