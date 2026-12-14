extends Node2D

@onready var mc: CharacterBody2D = $MC
@onready var camera: Camera2D = $Camera2D
@onready var visual: AnimatedSprite2D = $MC/AnimatedSprite2D
@onready var info: Label = $UI/Info


func _ready() -> void:
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 2048
	camera.limit_bottom = 768
	mc.use_map_bounds = true
	mc.map_bounds = Rect2(95, 95, 1858, 578)
	camera.global_position = visual.global_position
	camera.reset_smoothing()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()

	camera.global_position = visual.global_position
	info.text = "Posisi MC: (%.0f, %.0f)\nKecepatan: %.0f px/detik" % [
		visual.global_position.x,
		visual.global_position.y,
		mc.velocity.length(),
	]
