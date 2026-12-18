extends CharacterBody2D
## NPC sederhana: diam di tempat dan bisa diajak bicara dengan tombol E.
## Sprite saat ini memakai frame karakter utama sebagai placeholder.
## Ganti tekstur/animasi di node AnimatedSprite2D kalau aset NPC sudah ada.

signal player_nearby_changed(is_nearby: bool)
signal talked_to(npc: Node)
signal dialogue_finished(npc: Node)
signal answer_submitted(npc: Node, is_correct: bool)

@export var npc_name: String = "NPC"
@export_multiline var dialogue: String = "Halo! Aku NPC. Senang bertemu denganmu!"
@export var dialogue_duration: float = 3.0
@export_multiline var question: String = ""
@export_multiline var question_intro: String = "Pilih jawaban yang paling tepat."
@export var answer_options_text: String = ""
@export_range(0, 3) var correct_answer_index: int = 0
@export var tint: Color = Color(0.75, 0.88, 1.0, 1.0)

var answer_options: PackedStringArray = PackedStringArray()

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var name_label: Label = $NameLabel
@onready var prompt_label: Label = $PromptLabel
@onready var question_indicator: Sprite2D = $QuestionIndicator
@onready var interaction_area: Area2D = $InteractionArea

var _player_nearby := false
var _dialogue_time_left := 0.0
var _waiting_for_answer := false


func _ready() -> void:
	answer_options = _parse_answer_options(answer_options_text)
	name_label.text = npc_name
	name_label.hide()
	sprite.modulate = tint
	prompt_label.hide()
	question_indicator.visible = not question.is_empty()
	interaction_area.body_entered.connect(_on_interaction_body_entered)
	interaction_area.body_exited.connect(_on_interaction_body_exited)
	sprite.play(&"idle")


func _process(delta: float) -> void:
	if _dialogue_time_left > 0.0:
		_dialogue_time_left -= delta
		if _dialogue_time_left <= 0.0:
			_dialogue_time_left = 0.0
			dialogue_finished.emit(self)
			if _player_nearby:
				prompt_label.show()

	if _player_nearby and Input.is_action_just_pressed("interact"):
		_talk()


func _on_interaction_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	_player_nearby = true
	prompt_label.show()
	player_nearby_changed.emit(true)


func _on_interaction_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	_player_nearby = false
	prompt_label.hide()
	if _waiting_for_answer:
		_waiting_for_answer = false
		dialogue_finished.emit(self)
	elif _dialogue_time_left > 0.0:
		_dialogue_time_left = 0.0
		dialogue_finished.emit(self)
	player_nearby_changed.emit(false)


func _talk() -> void:
	prompt_label.hide()
	_waiting_for_answer = not question.is_empty()
	_dialogue_time_left = 0.0 if _waiting_for_answer else dialogue_duration
	talked_to.emit(self)


func _parse_answer_options(text: String) -> PackedStringArray:
	var options := PackedStringArray()
	for part in text.split("|", false):
		options.append(part.strip_edges())
	return options


func submit_answer(answer_index: int) -> void:
	if not _waiting_for_answer:
		return
	if not answer_options.is_empty() and (answer_index < 0 or answer_index >= answer_options.size()):
		return

	_waiting_for_answer = false
	_dialogue_time_left = dialogue_duration
	var is_correct := answer_options.is_empty() or answer_index == correct_answer_index
	answer_submitted.emit(self, is_correct)
