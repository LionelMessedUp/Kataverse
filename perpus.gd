extends "res://test_map.gd"
## Scene perpustakaan.
## Memakai seluruh logika test_map (gerak MC, dialog NPC, skor)
## dengan batas kamera dan area jalan sesuai peta perpustakaan
## (diatur lewat export camera_limits dan mc_map_bounds di scene).
## Soal di perpus berupa susun kata: tile kata diacak,
## pemain klik kata berurutan sampai membentuk kalimat yang benar.
## susun_words ditulis dalam urutan yang BENAR.

const SUSUN_HINT := "Susun kata-kata di bawah menjadi kalimat yang berhubungan dengan perpustakaan!"

@export var susun_words: PackedStringArray = [
	"guru",
	"membaca",
	"buku",
	"di",
	"perpustakaan",
]

@onready var susun_panel: TextureRect = $UI/SusunPanel
@onready var susun_banner: Label = $UI/SusunPanel/BannerLabel
@onready var susun_instruction: Label = $UI/SusunPanel/InstructionLabel
@onready var susun_words_row: HBoxContainer = $UI/SusunPanel/WordsRow
@onready var susun_answer_label: Label = $UI/SusunPanel/AnswerLabel
@onready var susun_feedback: Label = $UI/SusunPanel/FeedbackLabel
@onready var susun_submit: Button = $UI/SusunPanel/SubmitButton
@onready var susun_clear: Button = $UI/SusunPanel/ClearButton

var _susun_answer := ""
var _word_buttons: Array[Button] = []


func _ready() -> void:
	super._ready()
	susun_panel.hide()
	susun_banner.text = "PERTANYAAN"
	susun_instruction.text = SUSUN_HINT
	susun_submit.pressed.connect(_on_susun_submit)
	susun_clear.pressed.connect(_on_susun_clear)


func _unhandled_key_input(event: InputEvent) -> void:
	if susun_panel.visible:
		return
	super._unhandled_key_input(event)


func _on_npc_talked_to(npc: Node) -> void:
	super._on_npc_talked_to(npc)
	if str(npc.get("question")).is_empty():
		return

	question_panel.hide()
	_susun_answer = ""
	susun_feedback.text = ""
	_build_susun_words()
	susun_panel.show()


func _on_npc_dialogue_finished(npc: Node) -> void:
	super._on_npc_dialogue_finished(npc)
	susun_panel.hide()


func _build_susun_words() -> void:
	for button in _word_buttons:
		button.queue_free()
	_word_buttons.clear()

	var words: Array = []
	for word in susun_words:
		words.append(str(word))
	if words.size() > 1:
		while _join_words(words) == _join_words(susun_words):
			words.shuffle()

	for word in words:
		var button := Button.new()
		button.text = str(word)
		button.custom_minimum_size = Vector2(72, 36)
		button.add_theme_font_size_override("font_size", 15)
		button.pressed.connect(_on_susun_word_pressed.bind(button))
		susun_words_row.add_child(button)
		_word_buttons.append(button)

	_update_susun_answer_label()


func _on_susun_word_pressed(button: Button) -> void:
	button.disabled = true
	if not _susun_answer.is_empty():
		_susun_answer += " "
	_susun_answer += button.text
	_update_susun_answer_label()


func _on_susun_clear() -> void:
	_susun_answer = ""
	for button in _word_buttons:
		button.disabled = false
	_update_susun_answer_label()


func _on_susun_submit() -> void:
	if _active_question_npc == null or _susun_answer.is_empty():
		return
	if _energy < ENERGY_COST_PER_ANSWER:
		susun_feedback.text = "Energi habis! Kamu tidak bisa menjawab soal."
		return

	_energy -= ENERGY_COST_PER_ANSWER
	_update_score_display()
	if _susun_answer != _join_words(susun_words):
		susun_feedback.text = "Belum tepat, coba susun lagi!"
		return

	susun_feedback.text = "Benar! Jawabanmu tepat."
	_susun_answer = ""
	_update_susun_answer_label()
	_active_question_npc.call(
		"submit_answer", int(_active_question_npc.get("correct_answer_index"))
	)


func _join_words(words) -> String:
	var joined := ""
	for word in words:
		if not joined.is_empty():
			joined += " "
		joined += str(word)
	return joined


func _update_susun_answer_label() -> void:
	susun_answer_label.text = _susun_answer
