extends Area2D
## Konektor antar map: saat player masuk area ini, scene berpindah
## ke target_scene dan MC di scene tujuan muncul di spawn_position
## (kalau spawn_position tidak di (0, 0)).

@export_file("*.tscn") var target_scene: String = ""
@export var spawn_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or target_scene.is_empty():
		return
	Game.next_spawn_position = spawn_position
	Game.has_next_spawn = spawn_position != Vector2.ZERO
	get_tree().change_scene_to_file.call_deferred(target_scene)
