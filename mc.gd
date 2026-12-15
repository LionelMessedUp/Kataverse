extends CharacterBody2D
## Kontrol karakter utama (mode top-down).
## Gerak pakai WASD atau tombol panah, animasi mengikuti arah gerak.

@export var speed: float = 320.0
@export var acceleration: float = 2400.0
@export var friction: float = 3200.0
@export var use_map_bounds: bool = false
@export var map_bounds: Rect2 = Rect2(0, 0, 2048, 768)
@export var contrast_animations: Array[StringName] = []

const ANIM_FRONT: StringName = &"walk_front"
const ANIM_BACK: StringName = &"walk_back"
const ANIM_LEFT: StringName = &"walk_left"
const ANIM_RIGHT: StringName = &"walk_right"

const ANIM_IDLE_FRONT: StringName = &"idle_front"
const ANIM_IDLE_BACK: StringName = &"idle_back"
const ANIM_IDLE_LEFT: StringName = &"idle_left"
const ANIM_IDLE_RIGHT: StringName = &"idle_right"

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var _last_walk_anim: StringName = ANIM_FRONT
var _last_flip_h := false


func _ready() -> void:
	_sync_contrast_shader()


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
		_update_idle_animation()
		return

	var animation: StringName
	var should_flip_h := false
	if absf(input_vector.x) > absf(input_vector.y):
		if input_vector.x > 0.0:
			if animated_sprite.sprite_frames.has_animation(ANIM_RIGHT):
				animation = ANIM_RIGHT
			else:
				animation = ANIM_LEFT
				should_flip_h = true
		else:
			animation = ANIM_LEFT
	else:
		animation = ANIM_FRONT if input_vector.y > 0.0 else ANIM_BACK

	if not animated_sprite.sprite_frames.has_animation(animation):
		return

	_last_walk_anim = animation
	_last_flip_h = should_flip_h
	animated_sprite.flip_h = should_flip_h

	if animated_sprite.animation != animation:
		animated_sprite.animation = animation

	_sync_contrast_shader()

	if not animated_sprite.is_playing():
		animated_sprite.play()


func _update_idle_animation() -> void:
	# Pindah ke animasi idle sesuai arah terakhir; kalau arah itu belum punya
	# animasi idle, beku di frame pertama animasi jalan (perilaku lama).
	var idle_anim: StringName
	match _last_walk_anim:
		ANIM_FRONT:
			idle_anim = ANIM_IDLE_FRONT
		ANIM_BACK:
			idle_anim = ANIM_IDLE_BACK
		ANIM_RIGHT:
			idle_anim = ANIM_IDLE_RIGHT
		_:
			idle_anim = ANIM_IDLE_LEFT

	if animated_sprite.sprite_frames.has_animation(idle_anim):
		animated_sprite.flip_h = _last_flip_h
		if animated_sprite.animation != idle_anim:
			animated_sprite.animation = idle_anim
		_sync_contrast_shader()
		if not animated_sprite.is_playing():
			animated_sprite.play()
	elif animated_sprite.is_playing():
		animated_sprite.pause()
		animated_sprite.frame = 0
		_sync_contrast_shader()


func _sync_contrast_shader() -> void:
	if contrast_animations.is_empty():
		return
	var shader_mat := animated_sprite.material as ShaderMaterial
	if shader_mat != null:
		shader_mat.set_shader_parameter("enabled", animated_sprite.animation in contrast_animations)
