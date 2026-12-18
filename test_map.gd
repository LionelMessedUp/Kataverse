extends Node2D

const MC_FEMALE_SCENE := preload("res://mc_woman.tscn")
const MC_SCRIPT := preload("res://mc.gd")
const IDLE_REFERENCE_ANIMATION: StringName = &"idle_front"

@onready var mc: CharacterBody2D = $MC
@onready var camera: Camera2D = $Camera2D
@onready var visual: AnimatedSprite2D = $MC/AnimatedSprite2D
@onready var info: Label = $UI/Info
@onready var command_panel: TextureRect = $UI/CommandPanel
@onready var speaker_name: Label = $UI/CommandPanel/SpeakerName
@onready var dialogue_text: Label = $UI/CommandPanel/DialogueText
@onready var question_panel: TextureRect = $UI/QuestionPanel
@onready var question_title: Label = $UI/QuestionPanel/QuestionTitle
@onready var question_prompt: Label = $UI/QuestionPanel/QuestionPrompt
@onready var question_feedback: Label = $UI/QuestionPanel/QuestionFeedback
@onready var answer_options: Array[Button] = [
	$UI/QuestionPanel/AnswerOption1 as Button,
	$UI/QuestionPanel/AnswerOption2 as Button,
	$UI/QuestionPanel/AnswerOption3 as Button,
	$UI/QuestionPanel/AnswerOption4 as Button,
]
@onready var score_points_label: Label = $UI/ScorePanel/ScorePoints
@onready var score_coins_label: Label = $UI/ScorePanel/ScoreCoins
@onready var score_energy_label: Label = $UI/ScorePanel/ScoreEnergy
@onready var npc_panel: TextureRect = $UI/NPCPanel
@onready var portrait: TextureRect = $UI/NPCPanel/Portrait

const POINTS_PER_CORRECT_ANSWER := 25
const COINS_PER_CORRECT_ANSWER := 10
const ENERGY_COST_PER_ANSWER := 10
const MAX_ENERGY := 100

@export var camera_limits: Rect2i = Rect2i(0, 0, 2048, 768)
@export var mc_map_bounds: Rect2 = Rect2(95, 95, 1858, 578)

var _active_npc: Node
var _active_question_npc: Node
var _points := 0
var _coins := 0
var _energy := MAX_ENERGY
var _visual_anchor_offset := Vector2.ZERO


func _ready() -> void:
	_apply_selected_mc()
	_visual_anchor_offset = visual.global_position - mc.global_position
	camera.limit_left = camera_limits.position.x
	camera.limit_top = camera_limits.position.y
	camera.limit_right = camera_limits.end.x
	camera.limit_bottom = camera_limits.end.y
	mc.use_map_bounds = true
	mc.map_bounds = mc_map_bounds
	camera.global_position = mc.global_position + _visual_anchor_offset
	camera.reset_smoothing()
	for npc in get_tree().get_nodes_in_group("npc"):
		npc.connect("talked_to", _on_npc_talked_to)
		npc.connect("dialogue_finished", _on_npc_dialogue_finished)
		npc.connect("answer_submitted", _on_npc_answer_submitted)
	for index in answer_options.size():
		answer_options[index].pressed.connect(_on_answer_option_pressed.bind(index))
	_update_score_display()
	command_panel.hide()
	question_panel.hide()
	npc_panel.hide()


func _apply_selected_mc() -> void:
	if Game.selected_mc != Game.McGender.FEMALE:
		_apply_next_spawn()
		return

	var female := MC_FEMALE_SCENE.instantiate() as CharacterBody2D
	female.name = "MC"
	female.position = mc.position
	female.scale = mc.scale
	female.speed = mc.speed

	var male_shape: CollisionShape2D = mc.get_node("CollisionShape2D")
	var female_shape: CollisionShape2D = female.get_node("CollisionShape2D")
	female_shape.position = male_shape.position
	female_shape.scale = male_shape.scale
	female_shape.shape = male_shape.shape

	var male_sprite: AnimatedSprite2D = mc.get_node("AnimatedSprite2D")
	var female_sprite: AnimatedSprite2D = female.get_node("AnimatedSprite2D")
	female_sprite.position = male_sprite.position
	var male_frame := _reference_frame_texture(male_sprite)
	var female_frame := _reference_frame_texture(female_sprite)
	var male_measure := _measure_character(male_frame)
	var female_measure := _measure_character(female_frame)
	var size_ratio := float(male_measure.height) / maxf(float(female_measure.height), 1.0)
	female_sprite.scale = male_sprite.scale * size_ratio

	var male_feet_offset: float = male_measure.feet_offset * male_sprite.scale.y
	var female_feet_offset: float = female_measure.feet_offset * female_sprite.scale.y
	female_sprite.position.y = male_sprite.position.y + male_feet_offset - female_feet_offset

	remove_child(mc)
	mc.queue_free()
	add_child(female)
	mc = female
	visual = female_sprite
	_apply_next_spawn()


func _apply_next_spawn() -> void:
	if Game.has_next_spawn:
		mc.position = Game.next_spawn_position
		Game.has_next_spawn = false


func _reference_frame_texture(sprite: AnimatedSprite2D) -> Texture2D:
	var frames := sprite.sprite_frames
	if frames == null:
		return null
	var animation := IDLE_REFERENCE_ANIMATION
	if not frames.has_animation(animation):
		var names := frames.get_animation_names()
		if names.is_empty():
			return null
		animation = StringName(names[0])
	if frames.get_frame_count(animation) <= 0:
		return null
	return frames.get_frame_texture(animation, 0)


func _measure_character(texture: Texture2D) -> Dictionary:
	return MC_SCRIPT.measure_frame(texture)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()

	var anchor_position := mc.global_position + _visual_anchor_offset
	camera.global_position = anchor_position
	info.text = "Posisi MC: (%.0f, %.0f)\nKecepatan: %.0f px/detik" % [
		anchor_position.x,
		anchor_position.y,
		mc.velocity.length(),
	]


func _unhandled_key_input(event: InputEvent) -> void:
	if _active_question_npc == null:
		return

	var key_event := event as InputEventKey
	if key_event == null:
		return
	if not key_event.pressed or key_event.echo or key_event.keycode < KEY_1 or key_event.keycode > KEY_4:
		return

	_try_submit_answer(key_event.keycode - KEY_1)


func _on_answer_option_pressed(answer_index: int) -> void:
	_try_submit_answer(answer_index)


func _try_submit_answer(answer_index: int) -> void:
	if _active_question_npc == null:
		return
	var choices: PackedStringArray = _active_question_npc.get("answer_options")
	if answer_index < 0 or answer_index >= choices.size():
		return
	if _energy < ENERGY_COST_PER_ANSWER:
		question_feedback.text = "Energi habis! Kamu tidak bisa menjawab soal."
		for answer_option in answer_options:
			answer_option.disabled = true
		return

	_energy -= ENERGY_COST_PER_ANSWER
	_update_score_display()
	_active_question_npc.call("submit_answer", answer_index)


func _update_score_display() -> void:
	score_points_label.text = str(_points)
	score_coins_label.text = str(_coins)
	score_energy_label.text = str(_energy)


func _on_npc_talked_to(npc: Node) -> void:
	_active_npc = npc
	speaker_name.text = str(npc.get("npc_name"))
	var question := str(npc.get("question"))
	if question.is_empty():
		_active_question_npc = null
		dialogue_text.text = str(npc.get("dialogue"))
		question_panel.hide()
	else:
		_active_question_npc = npc
		question_title.text = "SOAL"
		question_prompt.text = question
		dialogue_text.text = str(npc.get("question_intro"))
		question_feedback.text = ""
		var choices: PackedStringArray = npc.get("answer_options")
		for index in answer_options.size():
			if index < choices.size():
				answer_options[index].text = "%d. %s" % [index + 1, choices[index]]
				answer_options[index].disabled = _energy < ENERGY_COST_PER_ANSWER
				answer_options[index].show()
			else:
				answer_options[index].hide()
		if choices.is_empty():
			question_feedback.text = "Soal ini belum memiliki pilihan jawaban."
			_active_question_npc = null
		elif _energy < ENERGY_COST_PER_ANSWER:
			question_feedback.text = "Energi habis! Kamu tidak bisa menjawab soal."
		question_panel.show()

	var npc_sprite := npc.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var frame_texture := npc_sprite.sprite_frames.get_frame_texture(
		npc_sprite.animation,
		npc_sprite.frame
	)
	portrait.texture = _make_portrait_texture(frame_texture)
	command_panel.show()
	npc_panel.show()


func _make_portrait_texture(frame_texture: Texture2D) -> AtlasTexture:
	var fallback := AtlasTexture.new()
	fallback.atlas = frame_texture
	fallback.region = Rect2(0.0, 0.0, frame_texture.get_width(), frame_texture.get_height() * 0.6)

	var image := frame_texture.get_image()
	if image == null:
		return fallback
	if image.is_compressed():
		image.decompress()

	var width := image.get_width()
	var height := image.get_height()
	var top := height
	var bottom := -1
	var left := width
	var right := -1
	for y in height:
		for x in width:
			if image.get_pixel(x, y).a > 0.1:
				top = mini(top, y)
				bottom = maxi(bottom, y)
				left = mini(left, x)
				right = maxi(right, x)
	if bottom < top or right < left:
		return fallback

	var content_top := float(top)
	var content_height := float(bottom - top + 1)
	var face_bottom := content_top + content_height * 0.55
	var face_width := float(right - left + 1)
	var face_height := face_bottom - content_top
	var side := maxf(face_width, face_height) * 1.15
	var center := Vector2((float(left) + float(right)) * 0.5, (content_top + face_bottom) * 0.5)
	var face_rect := Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side))
	face_rect = face_rect.intersection(Rect2(0.0, 0.0, float(width), float(height)))
	if face_rect.size.x <= 0.0 or face_rect.size.y <= 0.0:
		return fallback

	var portrait := AtlasTexture.new()
	portrait.atlas = frame_texture
	portrait.region = face_rect
	return portrait


func _on_npc_answer_submitted(npc: Node, is_correct: bool) -> void:
	if npc != _active_npc:
		return

	_active_question_npc = null
	for answer_option in answer_options:
		answer_option.disabled = true
	if is_correct:
		_points += POINTS_PER_CORRECT_ANSWER
		_coins += COINS_PER_CORRECT_ANSWER
		_update_score_display()
		question_feedback.text = "Benar! Jawabanmu tepat."
	else:
		question_feedback.text = "Jawaban belum tepat"


func _on_npc_dialogue_finished(npc: Node) -> void:
	if npc != _active_npc:
		return

	_active_npc = null
	_active_question_npc = null
	command_panel.hide()
	question_panel.hide()
	npc_panel.hide()
