extends Node2D
## Scene uji gerak karakter.
## Grid berfungsi sebagai referensi visual supaya pergerakan terlihat jelas,
## kamera mengikuti karakter, dan label menampilkan posisi serta kecepatan.

const GRID_STEP := 128.0
const GRID_EXTENT := 8192.0
const GRID_COLOR := Color(1.0, 1.0, 1.0, 0.07)
const MAJOR_GRID_COLOR := Color(1.0, 1.0, 1.0, 0.14)
const AXIS_COLOR := Color(0.35, 0.85, 1.0, 0.5)

@onready var mc: CharacterBody2D = $MC
@onready var visual: AnimatedSprite2D = $MC/AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var info: Label = $UI/Info


func _ready() -> void:
	camera.global_position = visual.global_position
	camera.reset_smoothing()


func _draw() -> void:
	var extent := int(GRID_EXTENT)
	var step := int(GRID_STEP)
	var major_step := step * 4

	for offset in range(-extent, extent + 1, step):
		var color := MAJOR_GRID_COLOR if posmod(offset, major_step) == 0 else GRID_COLOR
		draw_line(Vector2(offset, -extent), Vector2(offset, extent), color, 2.0)
		draw_line(Vector2(-extent, offset), Vector2(extent, offset), color, 2.0)

	# Garis sumbu X dan Y sebagai penanda titik (0, 0).
	draw_line(Vector2(-extent, 0), Vector2(extent, 0), AXIS_COLOR, 3.0)
	draw_line(Vector2(0, -extent), Vector2(0, extent), AXIS_COLOR, 3.0)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()

	camera.global_position = visual.global_position

	info.text = "Posisi MC: (%.0f, %.0f)\nKecepatan: %.0f px/detik" % [
		mc.global_position.x,
		mc.global_position.y,
		mc.velocity.length(),
	]
