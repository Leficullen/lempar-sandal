class_name Sounds
extends Node
## Plays the game's effects and music (made by scripts/make_sounds.py and
## make_music.py) and remembers what the player turned down.

## Each name has one or more takes; a different one plays each time.
const EFFECTS := {
	"throw": [preload("res://sounds/throw1.wav"), preload("res://sounds/throw2.wav"), preload("res://sounds/throw3.wav")],
	"pass": [preload("res://sounds/pass1.wav"), preload("res://sounds/pass2.wav")],
	"dodge": [preload("res://sounds/dodge.wav")],
	"windup": [preload("res://sounds/windup.wav")],
	"catch": [preload("res://sounds/catch.wav")],
	"land": [preload("res://sounds/land1.wav"), preload("res://sounds/land2.wav")],
	"build": [preload("res://sounds/build1.wav"), preload("res://sounds/build2.wav")],
	"hit": [preload("res://sounds/hit1.wav"), preload("res://sounds/hit2.wav"), preload("res://sounds/hit3.wav")],
	"knockdown": [preload("res://sounds/knockdown1.wav"), preload("res://sounds/knockdown2.wav")],
	"step": [preload("res://sounds/step1.wav"), preload("res://sounds/step2.wav"),
		preload("res://sounds/step3.wav"), preload("res://sounds/step4.wav")],
	"yell": [preload("res://sounds/yell.wav")],
	"cheer": [preload("res://sounds/cheer1.wav"), preload("res://sounds/cheer2.wav")],
	"place1": [preload("res://sounds/place1.wav")],
	"place2": [preload("res://sounds/place2.wav")],
	"place3": [preload("res://sounds/place3.wav")],
	"miss": [preload("res://sounds/miss.wav")],
	"win": [preload("res://sounds/win.wav")],
	"lose": [preload("res://sounds/lose.wav")],
	"click": [preload("res://sounds/click.wav")],
	"tick": [preload("res://sounds/tick.wav")],
	"count": [preload("res://sounds/count.wav")],
	"wave": [preload("res://sounds/wave.wav")],
	"whistle": [preload("res://sounds/whistle.wav")],
}
## Thumps and swishes are never pitched quite the same; tunes are left alone.
const PHYSICAL := ["throw", "pass", "dodge", "catch", "land", "build", "hit", "knockdown", "step"]
## Each tune and how loud it plays. The match one stays out of the way.
const MUSIC := {
	"menu": [preload("res://sounds/music_menu.wav"), -8.0],
	"match": [preload("res://sounds/music_match.wav"), -14.0],
	"tense": [preload("res://sounds/music_tense.wav"), -11.0],
}
const AMBIENCE := preload("res://sounds/ambience.wav")
const SETTINGS := "user://settings.cfg"
const VOICES := 12  # sounds that can overlap
const LEVELS := [0.0, -10.0, -80.0]  # on, quiet, off
const LEVEL_NAMES := ["NYALA", "PELAN", "MATI"]
const FADE := 1.4  # how much of a tune's volume changes each second
const PAN_STEPS := 2  # places to each side of the middle a sound can come from

var muted := false
var music_level := 0
var effects_level := 0

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last_take := {}
var _ambience := AudioStreamPlayer.new()
var _tunes := {}
var _share := {}  # how far each tune is faded in, 0 to 1
var _wanted := ""
var _sided := {}  # [take, place] -> its stereo copy


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	for tune in MUSIC:
		var player := AudioStreamPlayer.new()
		player.stream = _looped(MUSIC[tune][0])
		add_child(player)
		_tunes[tune] = player
		_share[tune] = 0.0
	var settings := ConfigFile.new()
	settings.load(SETTINGS)  # missing on the first visit
	music_level = clampi(settings.get_value("sound", "music", 0), 0, LEVELS.size() - 1)
	effects_level = clampi(settings.get_value("sound", "effects", 0), 0, LEVELS.size() - 1)
	_ambience.stream = _looped(AMBIENCE)
	_ambience.volume_db = LEVELS[effects_level]
	_ambience.autoplay = true  # browsers start it at the first click
	add_child(_ambience)
	set_muted(settings.get_value("sound", "muted", false), false)


func _looped(stream: AudioStreamWAV) -> AudioStreamWAV:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream


## `at` is where on the screen it happens; without it the sound is in the middle.
func play(sound: String, volume_db := 0.0, pitch := 1.0, at = null) -> AudioStreamPlayer:
	var takes: Array = EFFECTS[sound]
	var take := randi() % takes.size()
	if takes.size() > 1 and take == _last_take.get(sound, -1):
		take = (take + 1) % takes.size()
	_last_take[sound] = take
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = takes[take] if at == null else _from_side(takes[take], at.x)
	player.volume_db = volume_db + LEVELS[effects_level]
	player.pitch_scale = pitch * (randf_range(0.94, 1.06) if sound in PHYSICAL else 1.0)
	player.play()
	return player


## A stereo copy that leans to the side of the screen `x` is on. Godot's own
## panning player starts silent for a moment in a browser, which would swallow
## the slap of a sandal, so the lean is written into the sound instead.
func _from_side(take: AudioStreamWAV, x: float) -> AudioStreamWAV:
	var width := get_viewport().get_visible_rect().size.x
	var place := clampi(roundi((x / width - 0.5) * 2.6 * PAN_STEPS), -PAN_STEPS, PAN_STEPS)
	if place == 0 or take.format != AudioStreamWAV.FORMAT_16_BITS or take.stereo:
		return take
	var key := [take, place]
	if not _sided.has(key):
		var side := place / float(PAN_STEPS)  # -1 to 1
		var left := 1.0 - maxf(side, 0.0) * 0.7
		var right := 1.0 + minf(side, 0.0) * 0.7
		var mono := take.data
		var both := PackedByteArray()
		both.resize(mono.size() * 2)
		for i in mono.size() / 2:
			var value := mono.decode_s16(i * 2)
			both.encode_s16(i * 4, int(value * left))
			both.encode_s16(i * 4 + 2, int(value * right))
		var copy := AudioStreamWAV.new()
		copy.format = AudioStreamWAV.FORMAT_16_BITS
		copy.mix_rate = take.mix_rate
		copy.stereo = true
		copy.data = both
		_sided[key] = copy
	return _sided[key]


## The tune to have playing: "menu", "match", "tense" or "" for none. A new one
## fades in while the old one fades out.
func music(tune: String) -> void:
	_wanted = tune


func _process(delta: float) -> void:
	for tune in _tunes:
		var player: AudioStreamPlayer = _tunes[tune]
		var share: float = move_toward(_share[tune], 1.0 if tune == _wanted and music_level < 2 else 0.0, delta * FADE)
		_share[tune] = share
		if share <= 0.0:
			if player.playing:
				player.stop()
			continue
		player.volume_db = linear_to_db(share) + MUSIC[tune][1] + LEVELS[music_level]
		if not player.playing:
			player.play()


func set_muted(value: bool, remember := true) -> void:
	muted = value
	AudioServer.set_bus_mute(0, muted)
	if remember:
		_save()


## Steps music or effects through on, quiet and off.
func cycle(which: String) -> void:
	if muted:  # pressing a level is a wish to hear something
		set_muted(false, false)
	elif which == "music":
		music_level = (music_level + 1) % LEVELS.size()
	else:
		effects_level = (effects_level + 1) % LEVELS.size()
		_ambience.volume_db = LEVELS[effects_level]
	_save()


func _save() -> void:
	var settings := ConfigFile.new()
	settings.set_value("sound", "muted", muted)
	settings.set_value("sound", "music", music_level)
	settings.set_value("sound", "effects", effects_level)
	settings.save(SETTINGS)
