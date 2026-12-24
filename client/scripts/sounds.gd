class_name Sounds
extends Node
## Plays the game's sounds (made by scripts/make_sounds.py) and remembers
## whether the player turned them off.

const STREAMS := {
	"throw": preload("res://sounds/throw.wav"),
	"pass": preload("res://sounds/pass.wav"),
	"catch": preload("res://sounds/catch.wav"),
	"land": preload("res://sounds/land.wav"),
	"hit": preload("res://sounds/hit.wav"),
	"knockdown": preload("res://sounds/knockdown.wav"),
	"place": preload("res://sounds/place.wav"),
	"miss": preload("res://sounds/miss.wav"),
	"win": preload("res://sounds/win.wav"),
	"lose": preload("res://sounds/lose.wav"),
	"cheer": preload("res://sounds/cheer.wav"),
	"click": preload("res://sounds/click.wav"),
	"step1": preload("res://sounds/step1.wav"),
	"step2": preload("res://sounds/step2.wav"),
	"step3": preload("res://sounds/step3.wav"),
}
const AMBIENCE := preload("res://sounds/ambience.wav")
const SETTINGS := "user://settings.cfg"
const VOICES := 10  # sounds that can overlap

var muted := false

var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	var ambience := AudioStreamPlayer.new()
	var loop: AudioStreamWAV = AMBIENCE
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	ambience.stream = loop
	ambience.volume_db = -9.0
	ambience.autoplay = true  # browsers start it at the first click
	add_child(ambience)
	var settings := ConfigFile.new()
	settings.load(SETTINGS)  # missing on the first visit
	set_muted(settings.get_value("sound", "muted", false), false)


func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = STREAMS[sound]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


## A soft step on packed earth, never quite the same twice.
func footstep() -> void:
	play("step%d" % randi_range(1, 3), -7.0, randf_range(0.9, 1.1))


func set_muted(value: bool, remember := true) -> void:
	muted = value
	AudioServer.set_bus_mute(0, muted)
	if remember:
		var settings := ConfigFile.new()
		settings.set_value("sound", "muted", muted)
		settings.save(SETTINGS)
