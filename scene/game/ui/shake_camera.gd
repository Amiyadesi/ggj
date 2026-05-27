class_name GameCamera
extends Camera2D

@export var follower: CanvasItem = null

@export_group("Shake Settings")
@export var default_amplitude: float = 10.0
@export var default_frequency: int = 2
@export var default_duration: int = 30
@export var default_enable_damping: bool = false

var _shake_amplitude: float = 10.0
var _shake_frequency: int = 2
var _shake_duration: int = 30
var _shake_enable_damping: bool = false

var _shake_timer: int = 0
var _shake_seed: float = 0.0
var _damped_time: float = 0.0
var _base_position: Vector2


func _ready() -> void:
	_base_position = position


func _process(delta: float) -> void:
	if follower:
		global_position = global_position.lerp(follower.global_position, 10 * delta)
		_base_position = position

	if _shake_timer > 0:
		_update_shake(delta)
		_shake_timer -= 1
	elif _shake_enable_damping and _damped_time < PI:
		_update_damped_oscillation(delta)
		_damped_time += delta * 10.0


func shake(
	amp: float = default_amplitude,
	freq: int = default_frequency,
	dur: int = default_duration,
	enable_damping: bool = default_enable_damping
) -> void:
	_shake_amplitude = amp
	_shake_frequency = freq
	_shake_duration = dur
	_shake_enable_damping = enable_damping

	_shake_timer = _shake_duration
	_shake_seed = randf() * 1000.0
	_damped_time = 0.0


func _update_shake(delta: float) -> void:
	var frame_step: float = 1.0 / _shake_frequency
	var noise_val: float = _get_noise(_shake_seed + _shake_timer * frame_step)
	var offset: Vector2 = Vector2(noise_val - 0.5, noise_val - 0.5) * _shake_amplitude
	position = _base_position + offset


func _update_damped_oscillation(delta: float) -> void:
	var damping: float = exp(-_damped_time * 2.0)
	var oscillation: float = sin(_damped_time * 15.0) * damping
	var offset: Vector2 = Vector2(oscillation, oscillation * 0.5) * _shake_amplitude * 0.3
	position = _base_position + offset


func _get_noise(t: float) -> float:
	return (sin(t * 1.1) + sin(t * 2.3) * 0.5 + sin(t * 4.7) * 0.25) / 1.75 * 0.5 + 0.5
