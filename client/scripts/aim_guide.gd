class_name AimGuide
extends Node3D
## Dashes along the path a throw would take, and a ring where it comes down.
## The flight numbers mirror server/game: the sandal leaves 0.45 m ahead of the
## thrower at 1 m high, rising at 2.2 m/s. It only guides; the server decides.

const MeshKit := preload("res://scripts/art/meshkit.gd")
const DOTS := 12
const AHEAD := 0.45
const HEIGHT := 1.0
const RISE := 2.2
const GRAVITY := 9.8
const COLOR := Color("fff3a0")

var _dots: Array[MeshInstance3D] = []
var _ring: MeshInstance3D


func _ready() -> void:
	var dot := MeshKit.new()
	dot.blob(Vector3.ZERO, Vector3(0.13, 0.07, 0.1), COLOR, 0.0, 8, 6)
	for i in DOTS:
		var node := dot.node(self, 0.008)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dots.append(node)
	var ring := MeshKit.new()
	ring.torus(Vector3.ZERO, Basis(Vector3.RIGHT, PI / 2), 0.5, 0.07, COLOR, 28, 6)
	_ring = ring.node(self, 0.008)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `angle` as in the simulation: atan2(z, x). `speed` in metres a second.
func update(from: Vector3, angle: float, speed: float) -> void:
	var dir := Vector3(cos(angle), 0, sin(angle))
	var start := Vector3(from.x, HEIGHT, from.z) + dir * AHEAD
	var time := (RISE + sqrt(RISE * RISE + 2.0 * GRAVITY * HEIGHT)) / GRAVITY  # until it lands
	for i in DOTS:
		var t := time * (i + 1) / float(DOTS + 1)
		var node := _dots[i]
		node.position = start + dir * speed * t + Vector3.UP * (RISE * t - GRAVITY * t * t / 2.0)
		node.rotation.y = -angle
		node.scale = Vector3.ONE * (1.0 - 0.3 * i / DOTS)
	_ring.position = Vector3(start.x, 0.05, start.z) + dir * speed * time
