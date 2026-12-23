class_name BeatEmUpCamera
extends Camera2D

@export var target_path: NodePath
@export var follow_speed: float = 7.0
@export var min_x: float = 240.0
@export var max_x: float = 1040.0
@export var fixed_y: float = 135.0
@export var shake_decay: float = 24.0

var _target: Node2D
var _shake_strength: float = 0.0


func _ready() -> void:
	_target = get_node_or_null(target_path) as Node2D
	global_position = Vector2(min_x, fixed_y)


func set_horizontal_limits(new_min_x: float, new_max_x: float) -> void:
	min_x = new_min_x
	max_x = new_max_x


func add_shake(amount: float) -> void:
	_shake_strength = maxf(_shake_strength, amount)


func _process(delta: float) -> void:
	if is_instance_valid(_target):
		var desired_x := clampf(_target.global_position.x, min_x, max_x)
		global_position.x = lerpf(global_position.x, desired_x, clampf(follow_speed * delta, 0.0, 1.0))
	global_position.y = fixed_y

	if _shake_strength > 0.05:
		offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		_shake_strength = maxf(0.0, _shake_strength - shake_decay * delta)
	else:
		_shake_strength = 0.0
		offset = Vector2.ZERO
