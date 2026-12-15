extends Node2D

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

var _active_npc: Node
var _active_question_npc: Node
var _points := 0
var _coins := 0
var _energy := MAX_ENERGY


func _ready() -> void:
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 2048
	camera.limit_bottom = 768
	mc.use_map_bounds = true
	mc.map_bounds = Rect2(95, 95, 1858, 578)
	camera.global_position = visual.global_position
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


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()

	camera.global_position = visual.global_position
	info.text = "Posisi MC: (%.0f, %.0f)\nKecepatan: %.0f px/detik" % [
		visual.global_position.x,
		visual.global_position.y,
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
		if _energy < ENERGY_COST_PER_ANSWER:
			question_feedback.text = "Energi habis! Kamu tidak bisa menjawab soal."
		question_panel.show()

	var npc_sprite := npc.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var frame_texture := npc_sprite.sprite_frames.get_frame_texture(
		npc_sprite.animation,
		npc_sprite.frame
	)
	var portrait_texture := AtlasTexture.new()
	portrait_texture.atlas = frame_texture
	portrait_texture.region = Rect2(
		0.0,
		0.0,
		frame_texture.get_width(),
		frame_texture.get_height() * 0.6
	)
	portrait.texture = portrait_texture
	command_panel.show()
	npc_panel.show()


func _on_npc_answer_submitted(npc: Node, is_correct: bool) -> void:
	if npc != _active_npc:
		return

	_active_question_npc = null
	for answer_option in answer_options:
		answer_option.disabled = true
	var choices: PackedStringArray = npc.get("answer_options")
	if is_correct:
		_points += POINTS_PER_CORRECT_ANSWER
		_coins += COINS_PER_CORRECT_ANSWER
		_update_score_display()
		question_feedback.text = "Benar! Jawabanmu tepat."
	else:
		var correct_index := int(npc.get("correct_answer_index"))
		question_feedback.text = "Belum tepat. Jawaban yang benar: %s." % choices[correct_index]


func _on_npc_dialogue_finished(npc: Node) -> void:
	if npc != _active_npc:
		return

	_active_npc = null
	_active_question_npc = null
	command_panel.hide()
	question_panel.hide()
	npc_panel.hide()
