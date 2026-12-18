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
@onready var camera: Camera2D = $Camera2D
@onready var info: Label = $UI/Info
@onready var hint: Label = $UI/Hint
@onready var selection_panel: PanelContainer = $UI/CharacterSelect
@onready var npc_panel: PanelContainer = $UI/NPCPanel
@onready var npc_list: ItemList = $UI/NPCPanel/VBoxContainer/NPCList
@onready var npc_anim_label: Label = $UI/NPCPanel/VBoxContainer/AnimButtons/AnimLabel
@onready var anim_prev_button: Button = $UI/NPCPanel/VBoxContainer/AnimButtons/AnimPrevButton
@onready var anim_next_button: Button = $UI/NPCPanel/VBoxContainer/AnimButtons/AnimNextButton
@onready var back_to_mc_button: Button = $UI/NPCPanel/VBoxContainer/BackButton

var active_player: CharacterBody2D
var active_anchor_offset := Vector2.ZERO
var mc_anchor_offset := Vector2.ZERO
var mc_woman_anchor_offset := Vector2.ZERO
var npcs: Array[Node2D] = []
var focused_npc: Node2D

func _ready() -> void:
	mc.set_physics_process(false)
	mc_woman.set_physics_process(false)
	mc_collision.set_deferred("disabled", true)
	mc_woman_collision.set_deferred("disabled", true)

	$UI/CharacterSelect/VBoxContainer/MCButton.pressed.connect(_on_mc_selected)
	$UI/CharacterSelect/VBoxContainer/MCWomanButton.pressed.connect(_on_mc_woman_selected)

	npcs.assign(get_tree().get_nodes_in_group("npc"))
	_fill_npc_list()
	npc_list.item_selected.connect(_on_npc_item_selected)
	anim_prev_button.pressed.connect(_on_anim_prev_pressed)
	anim_next_button.pressed.connect(_on_anim_next_pressed)
	back_to_mc_button.pressed.connect(_on_back_to_mc_pressed)
	npc_panel.hide()

	hint.hide()
	info.hide()
	mc_anchor_offset = $MC/AnimatedSprite2D.global_position - mc.global_position
	mc_woman_anchor_offset = $MCWoman/AnimatedSprite2D.global_position - mc_woman.global_position
	camera.global_position = (
		mc.global_position + mc_anchor_offset + mc_woman.global_position + mc_woman_anchor_offset
	) * 0.5
	camera.reset_smoothing()


func _on_mc_selected() -> void:
	_select_player(mc, mc_woman, mc_collision, mc_woman_collision, mc_anchor_offset)


func _on_mc_woman_selected() -> void:
	_select_player(mc_woman, mc, mc_woman_collision, mc_collision, mc_woman_anchor_offset)


func _select_player(
	selected: CharacterBody2D,
	other: CharacterBody2D,
	selected_collision: CollisionShape2D,
	other_collision: CollisionShape2D,
	anchor_offset: Vector2
) -> void:
	active_player = selected
	active_anchor_offset = anchor_offset
	selected.set_physics_process(true)
	selected_collision.set_deferred("disabled", false)
	other.set_physics_process(false)
	other_collision.set_deferred("disabled", true)
	other.hide()
	selection_panel.hide()
	npc_panel.show()
	hint.show()
	info.show()
	camera.global_position = active_player.global_position + active_anchor_offset
	camera.reset_smoothing()


func _fill_npc_list() -> void:
	npc_list.clear()
	for npc in npcs:
		var display_name := str(npc.get("npc_name"))
		if display_name.is_empty():
			display_name = npc.name
		npc_list.add_item(display_name)


func _unhandled_input(event: InputEvent) -> void:
	if selection_panel.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_V:
				_cycle_focused_npc(1)
				get_viewport().set_input_as_handled()
			KEY_Z:
				_cycle_focused_anim(-1)
				get_viewport().set_input_as_handled()
			KEY_C:
				_cycle_focused_anim(1)
				get_viewport().set_input_as_handled()


func _on_npc_item_selected(index: int) -> void:
	_set_focused_npc(npcs[index])


func _set_focused_npc(npc: Node2D) -> void:
	focused_npc = npc
	active_player.set_physics_process(false)
	var index := npcs.find(npc)
	if index >= 0:
		npc_list.select(index)
	_refresh_npc_anim_label()
	camera.global_position = npc.global_position
	camera.reset_smoothing()


func _on_back_to_mc_pressed() -> void:
	focused_npc = null
	if active_player != null:
		active_player.set_physics_process(true)
	npc_list.deselect_all()
	_refresh_npc_anim_label()
	camera.global_position = active_player.global_position + active_anchor_offset
	camera.reset_smoothing()


func _on_anim_prev_pressed() -> void:
	_cycle_focused_anim(-1)


func _on_anim_next_pressed() -> void:
	_cycle_focused_anim(1)


func _cycle_focused_npc(step: int) -> void:
	if npcs.is_empty():
		return
	var index := (npcs.find(focused_npc) + step + npcs.size()) % npcs.size()
	_set_focused_npc(npcs[index])


func _cycle_focused_anim(step: int) -> void:
	if focused_npc == null:
		return
	var visual: AnimatedSprite2D = focused_npc.get("sprite")
	if visual == null or visual.sprite_frames == null:
		return
	var names := visual.sprite_frames.get_animation_names()
	if names.is_empty():
		return
	var index := (names.find(visual.animation) + step + names.size()) % names.size()
	visual.animation = names[index]
	visual.play()
	_refresh_npc_anim_label()


func _refresh_npc_anim_label() -> void:
	if focused_npc == null:
		npc_anim_label.text = "-"
		return
	var visual: AnimatedSprite2D = focused_npc.get("sprite")
	npc_anim_label.text = str(visual.animation) if visual != null else "-"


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

	if focused_npc != null:
		camera.global_position = focused_npc.global_position
		info.text = "NPC: %s\nAnimasi: %s" % [
			str(focused_npc.get("npc_name")),
			npc_anim_label.text,
		]
		return

	if active_player == null:
		return

	camera.global_position = active_player.global_position + active_anchor_offset
	info.text = "Posisi MC: (%.0f, %.0f)\nKecepatan: %.0f px/detik" % [
		active_player.global_position.x,
		active_player.global_position.y,
		active_player.velocity.length(),
	]
