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
@onready var mc_woman: CharacterBody2D = $MCWoman
@onready var mc_collision: CollisionShape2D = $MC/CollisionShape2D
@onready var mc_woman_collision: CollisionShape2D = $MCWoman/CollisionShape2D
@onready var mc_visual: AnimatedSprite2D = $MC/AnimatedSprite2D
@onready var mc_woman_visual: AnimatedSprite2D = $MCWoman/AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var info: Label = $UI/Info
@onready var hint: Label = $UI/Hint
@onready var selection_panel: PanelContainer = $UI/CharacterSelect

var active_player: CharacterBody2D
var active_visual: AnimatedSprite2D

func _ready() -> void:
	mc.set_physics_process(false)
	mc_woman.set_physics_process(false)
	mc_collision.set_deferred("disabled", true)
	mc_woman_collision.set_deferred("disabled", true)

	$UI/CharacterSelect/VBoxContainer/MCButton.pressed.connect(_on_mc_selected)
	$UI/CharacterSelect/VBoxContainer/MCWomanButton.pressed.connect(_on_mc_woman_selected)

	hint.hide()
	info.hide()
	camera.global_position = (mc_visual.global_position + mc_woman_visual.global_position) * 0.5
	camera.reset_smoothing()


func _on_mc_selected() -> void:
	_select_player(mc, mc_woman, mc_collision, mc_woman_collision, mc_visual)


func _on_mc_woman_selected() -> void:
	_select_player(mc_woman, mc, mc_woman_collision, mc_collision, mc_woman_visual)


func _select_player(
	selected: CharacterBody2D,
	other: CharacterBody2D,
	selected_collision: CollisionShape2D,
	other_collision: CollisionShape2D,
	selected_visual: AnimatedSprite2D
) -> void:
	active_player = selected
	active_visual = selected_visual
	selected.set_physics_process(true)
	selected_collision.set_deferred("disabled", false)
	other.set_physics_process(false)
	other_collision.set_deferred("disabled", true)
	other.hide()
	selection_panel.hide()
	hint.show()
	info.show()
	camera.global_position = active_visual.global_position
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

	if active_player == null:
		return

	camera.global_position = active_visual.global_position
	info.text = "Posisi MC: (%.0f, %.0f)\nKecepatan: %.0f px/detik" % [
		active_player.global_position.x,
		active_player.global_position.y,
		active_player.velocity.length(),
	]
