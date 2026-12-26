class_name KrakenEye
extends ColorRect
## Watches the cursor, blinks, sulks. set_hope() is the diegetic score preview.

var _look := Vector2.ZERO
var _hope := 0.0
var _shown := 0.3
var _lid := 0.0
var _anger := 0.0
var _blink := 2.0
var asleep := false
var target_override := Vector2.INF


func _process(dt: float) -> void:
	var to := target_override if target_override != Vector2.INF else get_global_mouse_position()
	var d := (to - (global_position + size / 2)) / 520.0
	_look = _look.lerp(d.limit_length(1.0), 1.0 - exp(-dt * 7.0))
	_shown = lerpf(_shown, clampf(0.12 + _hope * 0.85 + 0.02 * sin(Time.get_ticks_msec() * 0.004), 0.05, 1.0), 1.0 - exp(-dt * 6.0))
	_blink -= dt
	if _blink < 0.0: _blink = randf_range(2.0, 5.5)
	var closing := 1.0 if asleep else clampf(1.0 - absf(_blink - 0.09) / 0.09, 0.0, 1.0)
	_lid = lerpf(_lid, closing, 1.0 - exp(-dt * 30.0))
	_anger = move_toward(_anger, 0.0, dt * 0.35)
	var m: ShaderMaterial = material
	m.set_shader_parameter("look", _look)
	m.set_shader_parameter("pupil", _shown)
	m.set_shader_parameter("lid", _lid)
	m.set_shader_parameter("anger", clampf(_anger, 0.0, 1.0))


## 0 = nothing on the reels, 1 = this spin clears the dive.
func set_hope(v: float) -> void:
	_hope = clampf(v, 0.0, 1.0)


func enrage(v := 1.4) -> void:
	_anger = v


func blink() -> void:
	_blink = 0.18
