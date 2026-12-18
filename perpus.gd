extends "res://test_map.gd"
## Scene perpustakaan.
## Memakai seluruh logika test_map (gerak MC, dialog NPC, skor)
## dengan batas kamera dan area jalan sesuai peta perpustakaan
## (diatur lewat export camera_limits dan mc_map_bounds di scene).
## Soal di perpus berupa susun kata: tile kata diacak,
## pemain klik kata berurutan sampai membentuk kalimat yang benar.
## susun_words ditulis dalam urutan yang BENAR.

const SUSUN_HINT := "Susun kata-kata di bawah menjadi kalimat yang berhubungan dengan perpustakaan!"

@export var susun_words_text: String = ""

var susun_words: PackedStringArray = PackedStringArray()

@onready var susun_panel: TextureRect = $UI/SusunPanel
@onready var susun_banner: Label = $UI/SusunPanel/BannerLabel
@onready var susun_instruction: Label = $UI/SusunPanel/InstructionLabel
@onready var susun_words_row: HBoxContainer = $UI/SusunPanel/WordsRow
@onready var susun_slots_mask: ColorRect = $UI/SusunPanel/SlotsMask
@onready var susun_answer_label: Label = $UI/SusunPanel/AnswerLabel
@onready var susun_feedback: Label = $UI/SusunPanel/FeedbackLabel
@onready var susun_submit: Button = $UI/SusunPanel/SubmitButton

var _susun_answer := ""
var _word_buttons: Array[Button] = []


func _ready() -> void:
	super._ready()
	susun_words = _parse_susun_words(susun_words_text)
	susun_panel.hide()
	susun_slots_mask.hide()
	susun_banner.text = "PERTANYAAN"
	susun_instruction.text = SUSUN_HINT
	susun_submit.pressed.connect(_on_susun_submit)


func _unhandled_key_input(event: InputEvent) -> void:
	if susun_panel.visible:
		return
	super._unhandled_key_input(event)


func _on_npc_talked_to(npc: Node) -> void:
	super._on_npc_talked_to(npc)
	if str(npc.get("question")).is_empty():
		return

	_active_question_npc = npc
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
		susun_words_row.remove_child(button)
		button.queue_free()
	_word_buttons.clear()

	var words: Array = []
	for word in susun_words:
		words.append(str(word))
	if words.size() > 1:
		while _join_words(words) == _join_words(susun_words):
			words.shuffle()

	var use_slot_art := words.size() == 4
	susun_slots_mask.visible = not use_slot_art
	var longest := 0
	for word in words:
		longest = maxi(longest, str(word).length())

	var font_size := 18
	var normal_style: StyleBoxFlat
	var hover_style: StyleBoxFlat
	var pressed_style: StyleBoxFlat
	var disabled_style: StyleBoxFlat
	if use_slot_art:
		font_size = 16 if longest > 10 else 18
	else:
		font_size = 15 if words.size() > 4 or longest > 9 else 18
		normal_style = _make_word_style(Color(1, 0.96, 0.85, 1), Color(0.29, 0.14, 0.06, 1))
		hover_style = _make_word_style(Color(1, 0.98, 0.9, 1), Color(0.45, 0.22, 0.08, 1))
		pressed_style = _make_word_style(Color(0.98, 0.9, 0.72, 1), Color(0.45, 0.22, 0.08, 1))
		disabled_style = _make_word_style(Color(0.95, 0.9, 0.78, 1), Color(0.55, 0.42, 0.3, 1))

	for word in words:
		var button := Button.new()
		button.text = str(word)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_color_override("font_color", Color(0.18, 0.12, 0.08, 1))
		button.add_theme_color_override("font_hover_color", Color(0.45, 0.2, 0.08, 1))
		button.add_theme_color_override("font_pressed_color", Color(0.45, 0.2, 0.08, 1))
		button.add_theme_color_override("font_disabled_color", Color(0.55, 0.42, 0.3, 0.9))
		button.add_theme_font_size_override("font_size", font_size)
		if use_slot_art:
			button.flat = true
		else:
			button.add_theme_stylebox_override("normal", normal_style)
			button.add_theme_stylebox_override("hover", hover_style)
			button.add_theme_stylebox_override("pressed", pressed_style)
			button.add_theme_stylebox_override("disabled", disabled_style)
			button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.pressed.connect(_on_susun_word_pressed.bind(button))
		susun_words_row.add_child(button)
		_word_buttons.append(button)

	_update_susun_answer_label()


func _make_word_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(4)
	style.set_corner_radius_all(8)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


func _on_susun_word_pressed(button: Button) -> void:
	button.disabled = true
	if not _susun_answer.is_empty():
		_susun_answer += " "
	_susun_answer += button.text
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
		_reset_susun_words()
		_show_susun_status("Belum tepat, coba susun lagi!")
		return

	_susun_answer = ""
	_show_susun_status("Benar! Jawabanmu tepat.")
	_active_question_npc.call(
		"submit_answer", int(_active_question_npc.get("correct_answer_index"))
	)


func _parse_susun_words(text: String) -> PackedStringArray:
	var words := PackedStringArray()
	for part in text.split("|", false):
		words.append(part.strip_edges())
	return words


func _reset_susun_words() -> void:
	_susun_answer = ""
	for button in _word_buttons:
		button.disabled = false


func _show_susun_status(message: String) -> void:
	susun_answer_label.text = message
	susun_feedback.text = ""


func _join_words(words) -> String:
	var joined := ""
	for word in words:
		if not joined.is_empty():
			joined += " "
		joined += str(word)
	return joined


func _update_susun_answer_label() -> void:
	susun_answer_label.text = _susun_answer
