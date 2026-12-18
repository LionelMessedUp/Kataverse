extends Sprite2D

@export var bob_amplitude: float = 8.0
@export var bob_speed: float = 7.0

var _start_position: Vector2


func _ready() -> void:
	_start_position = position


func _process(_delta: float) -> void:
	position.y = _start_position.y + sin(Time.get_ticks_msec() * 0.001 * bob_speed) * bob_amplitude
