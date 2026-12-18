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
const IDLE_FRONT_DELAY := 1.5

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var _idle_time := IDLE_FRONT_DELAY
var _frame_metrics: Dictionary = {}
var _base_sprite_scale := Vector2.ONE
var _base_sprite_position := Vector2.ZERO
var _feet_baseline_y := 0.0
var _reference_height := 0.0
var _idle_horizontal_scale := 1.0
var _normalization_ready := false


func _ready() -> void:
	_sync_contrast_shader()
	animated_sprite.frame_changed.connect(_on_sprite_frame_changed)
	animated_sprite.animation_changed.connect(_on_sprite_frame_changed)
	_initialize_frame_normalization.call_deferred()


static func measure_frame(texture: Texture2D) -> Dictionary:
	if texture == null:
		return {"height": 0.0, "feet_offset": 0.0, "width": 0.0}
	var image := texture.get_image()
	if image == null:
		return {
			"height": float(texture.get_height()),
			"feet_offset": 0.0,
			"width": float(texture.get_width()),
		}
	if image.is_compressed():
		image.decompress()

	var used := image.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return {
			"height": float(texture.get_height()),
			"feet_offset": 0.0,
			"width": float(texture.get_width()),
		}

	var left := used.position.x
	var top := used.position.y
	var right := used.position.x + used.size.x - 1
	var bottom := used.position.y + used.size.y - 1
	while top <= bottom and not _row_has_visible(image, top, left, right):
		top += 1
	while bottom >= top and not _row_has_visible(image, bottom, left, right):
		bottom -= 1
	while left <= right and not _column_has_visible(image, left, top, bottom):
		left += 1
	while right >= left and not _column_has_visible(image, right, top, bottom):
		right -= 1
	if bottom < top or right < left:
		return {
			"height": float(texture.get_height()),
			"feet_offset": 0.0,
			"width": float(texture.get_width()),
		}

	var frame_height := float(texture.get_height())
	return {
		"height": float(bottom - top + 1),
		"feet_offset": float(bottom) + 0.5 - frame_height * 0.5,
		"width": float(right - left + 1),
	}


static func _row_has_visible(image: Image, y: int, x_start: int, x_end: int) -> bool:
	for x in range(x_start, x_end + 1):
		if image.get_pixel(x, y).a > 0.1:
			return true
	return false


static func _column_has_visible(image: Image, x: int, y_start: int, y_end: int) -> bool:
	for y in range(y_start, y_end + 1):
		if image.get_pixel(x, y).a > 0.1:
			return true
	return false


func _initialize_frame_normalization() -> void:
	if _normalization_ready or not is_inside_tree():
		return
	var reference := _reference_frame_texture()
	if reference == null:
		return
	var reference_metrics := _frame_metrics_for(reference)
	if reference_metrics.height <= 0.0:
		return

	_base_sprite_scale = animated_sprite.scale
	_base_sprite_position = animated_sprite.position
	_reference_height = reference_metrics.height
	_idle_horizontal_scale = _compute_idle_horizontal_scale(reference_metrics.width)
	_feet_baseline_y = _base_sprite_position.y + reference_metrics.feet_offset * _base_sprite_scale.y
	_normalization_ready = true
	_apply_frame_normalization()


func _compute_idle_horizontal_scale(reference_width: float) -> float:
	if reference_width <= 0.0 or not animated_sprite.sprite_frames.has_animation(ANIM_IDLE_FRONT):
		return 1.0
	var walk_front := _frame_texture_for_animation(ANIM_FRONT)
	if walk_front == null:
		return 1.0
	var walk_metrics := _frame_metrics_for(walk_front)
	if walk_metrics.width <= 0.0:
		return 1.0
	return walk_metrics.width / reference_width


func _on_sprite_frame_changed() -> void:
	if _normalization_ready:
		_apply_frame_normalization()


func _apply_frame_normalization() -> void:
	var frames := animated_sprite.sprite_frames
	if frames == null:
		return
	var animation := animated_sprite.animation
	if not frames.has_animation(animation):
		return
	var frame_count := frames.get_frame_count(animation)
	if frame_count <= 0:
		return
	var frame_index := clampi(animated_sprite.frame, 0, frame_count - 1)
	var texture := frames.get_frame_texture(animation, frame_index)
	if texture == null:
		return

	var metrics := _frame_metrics_for(texture)
	if metrics.height <= 0.0:
		return
	var scale_x: float = _base_sprite_scale.x
	if animation == ANIM_IDLE_FRONT:
		scale_x *= _idle_horizontal_scale
	var scale_y: float = _base_sprite_scale.y * (_reference_height / metrics.height)
	animated_sprite.scale = Vector2(scale_x, scale_y)
	animated_sprite.position = Vector2(
		_base_sprite_position.x,
		_feet_baseline_y - metrics.feet_offset * scale_y
	)


func _frame_texture_for_animation(animation: StringName) -> Texture2D:
	var frames := animated_sprite.sprite_frames
	if frames == null or not frames.has_animation(animation):
		return null
	if frames.get_frame_count(animation) <= 0:
		return null
	return frames.get_frame_texture(animation, 0)


func _reference_frame_texture() -> Texture2D:
	var frames := animated_sprite.sprite_frames
	if frames == null:
		return null
	var animation := ANIM_IDLE_FRONT
	if not frames.has_animation(animation):
		var names := frames.get_animation_names()
		if names.is_empty():
			return null
		animation = StringName(names[0])
	return _frame_texture_for_animation(animation)


func _frame_metrics_for(texture: Texture2D) -> Dictionary:
	var key := texture.get_instance_id()
	if not _frame_metrics.has(key):
		_frame_metrics[key] = measure_frame(texture)
	return _frame_metrics[key]


func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_vector == Vector2.ZERO:
		_idle_time += delta
	else:
		_idle_time = 0.0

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

	animated_sprite.flip_h = should_flip_h

	if animated_sprite.animation != animation:
		animated_sprite.animation = animation

	_sync_contrast_shader()

	if not animated_sprite.is_playing():
		animated_sprite.play()


func _update_idle_animation() -> void:
	if _idle_time < IDLE_FRONT_DELAY:
		if animated_sprite.is_playing():
			animated_sprite.pause()
			animated_sprite.frame = 0
			_sync_contrast_shader()
		return

	if animated_sprite.sprite_frames.has_animation(ANIM_IDLE_FRONT):
		animated_sprite.flip_h = false
		if animated_sprite.animation != ANIM_IDLE_FRONT:
			animated_sprite.animation = ANIM_IDLE_FRONT
		_sync_contrast_shader()
		if not animated_sprite.is_playing():
			animated_sprite.play()


func _sync_contrast_shader() -> void:
	if contrast_animations.is_empty():
		return
	var shader_mat := animated_sprite.material as ShaderMaterial
	if shader_mat != null:
		shader_mat.set_shader_parameter("enabled", animated_sprite.animation in contrast_animations)
