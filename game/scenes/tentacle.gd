class_name Tentacle
extends Node2D
## One rendered tentacle bent along any curve. Free ones sway; posed ones follow the points they get.

const TEX := preload("res://art/tentacle.png")
const JOINTS := 20

@export var length := 700.0
@export var width := 130.0
@export var angle := 0.0       ## direction at the base, radians
@export var curl := 1.6        ## total bend toward the tip
@export var sway := 0.25
@export var speed := 0.8
@export var phase := 0.0
var free := true
var agitation := 0.0

var _line := Line2D.new()


func _ready() -> void:
	_line.texture = TEX
	_line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	_line.joint_mode = Line2D.LINE_JOINT_SHARP
	add_child(_line)


func _process(dt: float) -> void:
	_line.width = width
	if not free: return
	agitation = move_toward(agitation, 0.0, dt * 0.7)
	phase += dt * speed * (1.0 + agitation * 5.0)
	var pts := PackedVector2Array()
	var p := Vector2.ZERO
	var step := length / JOINTS
	for i in JOINTS + 1:
		pts.append(p)
		var s := float(i) / JOINTS
		var a := angle + curl * s * s + sin(phase - s * 3.2) * sway * s * (1.6 + agitation) + sin(phase * 0.53 + s * 2.0) * sway * 0.5
		p += Vector2.from_angle(a) * step
	_line.points = pts


func pose(points: PackedVector2Array) -> void:
	free = false
	_line.points = points
