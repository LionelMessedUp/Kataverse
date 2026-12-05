extends CharacterBody2D
## NPC sederhana: diam di tempat dan bisa diajak bicara dengan tombol E.
## Sprite saat ini memakai frame karakter utama sebagai placeholder.
## Ganti tekstur/animasi di node AnimatedSprite2D kalau aset NPC sudah ada.

signal player_nearby_changed(is_nearby: bool)
signal talked_to(npc: Node)

@export var npc_name: String = "NPC"
@export_multiline var dialogue: String = "Halo! Aku NPC. Senang bertemu denganmu!"
@export var dialogue_duration: float = 3.0
@export var tint: Color = Color(0.75, 0.88, 1.0, 1.0)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var name_label: Label = $NameLabel
@onready var prompt_label: Label = $PromptLabel
@onready var dialogue_label: Label = $DialogueLabel
@onready var interaction_area: Area2D = $InteractionArea

var _player_nearby := false
var _dialogue_time_left := 0.0


func _ready() -> void:
	name_label.text = npc_name
	sprite.modulate = tint
	prompt_label.hide()
	dialogue_label.hide()
	interaction_area.body_entered.connect(_on_interaction_body_entered)
	interaction_area.body_exited.connect(_on_interaction_body_exited)
	sprite.play(&"idle")


func _process(delta: float) -> void:
	if _dialogue_time_left > 0.0:
		_dialogue_time_left -= delta
		if _dialogue_time_left <= 0.0:
			dialogue_label.hide()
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
	dialogue_label.hide()
	_dialogue_time_left = 0.0
	player_nearby_changed.emit(false)


func _talk() -> void:
	dialogue_label.text = dialogue
	dialogue_label.show()
	prompt_label.hide()
	_dialogue_time_left = dialogue_duration
	talked_to.emit(self)
