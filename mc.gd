extends CharacterBody2D
## Kontrol karakter utama (mode top-down).
## Gerak pakai WASD atau tombol panah, animasi mengikuti arah gerak.

@export var speed: float = 320.0
@export var acceleration: float = 2400.0
@export var friction: float = 3200.0
@export var use_map_bounds: bool = false
@export var map_bounds: Rect2 = Rect2(0, 0, 2048, 768)

const ANIM_FRONT: StringName = &"walk_front"
const ANIM_BACK: StringName = &"walk_back"
const ANIM_LEFT: StringName = &"walk_left"
const ANIM_RIGHT: StringName = &"walk_right"

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var target_velocity := input_vector * speed

	if input_vector != Vector2.ZERO:
		velocity = velocity.move_toward(target_velocity, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()
	if use_map_bounds:
		global_position.x = clampf(global_position.x, map_bounds.position.x, map_bounds.end.x)
		global_position.y = clampf(global_position.y, map_bounds.position.y, map_bounds.end.y)
	_update_animation(input_vector)


func _update_animation(input_vector: Vector2) -> void:
	if input_vector == Vector2.ZERO:
		if animated_sprite.is_playing():
			animated_sprite.pause()
			animated_sprite.frame = 0
		return

	var animation: StringName
	if absf(input_vector.x) > absf(input_vector.y):
		animation = ANIM_RIGHT if input_vector.x > 0.0 else ANIM_LEFT
	else:
		animation = ANIM_FRONT if input_vector.y > 0.0 else ANIM_BACK

	if not animated_sprite.sprite_frames.has_animation(animation):
		return

	if animated_sprite.animation != animation:
		animated_sprite.animation = animation

	if not animated_sprite.is_playing():
		animated_sprite.play()
