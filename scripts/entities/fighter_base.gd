class_name FighterBase
extends CharacterBody2D

signal health_changed(current_hp: int, max_hp: int)
signal died(fighter: FighterBase)
signal hit_confirmed(target: FighterBase, data: AttackData, hit_pos: Vector2)

const HIT_SPARK_SCENE: PackedScene = preload("res://scenes/vfx/hit_spark.tscn")

@export_group("Stats")
@export var display_name: String = "FIGHTER"
@export var max_hp: int = 100
@export var move_speed_x: float = 120.0
@export var move_speed_y: float = 72.0
@export var gravity_z: float = 640.0

@export_group("Stage Bounds")
@export var stage_min_x: float = 20.0
@export var stage_max_x: float = 1260.0
@export var lane_min_y: float = 148.0
@export var lane_max_y: float = 250.0

var hp: int = 100
var facing: int = 1
var z_height: float = 0.0
var z_velocity: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
var is_dead: bool = false

var _flash_timer: float = 0.0

@onready var visual_pivot: Node2D = $VisualPivot
@onready var sprite: AnimatedSprite2D = $VisualPivot/AnimatedSprite2D
@onready var shadow: Sprite2D = $Shadow
@onready var hitbox: Hitbox = $VisualPivot/Hitbox
@onready var hurtbox: Hurtbox = $VisualPivot/Hurtbox


func _ready() -> void:
	hp = max_hp
	if hitbox:
		hitbox.hit_landed.connect(_on_hitbox_hit_landed)
	_update_visual_transform()


func is_grounded() -> bool:
	return z_height <= 0.01 and z_velocity <= 0.0


func set_facing(dir: int) -> void:
	if dir == 0:
		return
	facing = 1 if dir > 0 else -1
	if visual_pivot:
		visual_pivot.scale.x = float(facing)


func set_stage_bounds(min_x: float, max_x: float, min_y: float, max_y: float) -> void:
	stage_min_x = min_x
	stage_max_x = max_x
	lane_min_y = min_y
	lane_max_y = max_y


func play_anim(anim_name: StringName, force_restart: bool = false) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	if force_restart or sprite.animation != anim_name:
		sprite.play(anim_name)


func _update_z_physics(delta: float) -> bool:
	var landed := false
	if z_height > 0.0 or z_velocity > 0.0:
		z_height += z_velocity * delta
		z_velocity -= gravity_z * delta
		if z_height <= 0.0:
			z_height = 0.0
			z_velocity = 0.0
			landed = true
	_update_visual_transform()
	return landed


func _update_visual_transform() -> void:
	if visual_pivot:
		visual_pivot.position.y = -z_height
	if shadow:
		var scale_factor := clampf(1.0 - (z_height / 140.0), 0.45, 1.0)
		shadow.scale = Vector2(scale_factor, scale_factor)
		shadow.modulate.a = clampf(0.95 - (z_height / 180.0), 0.3, 0.95)


func _update_flash(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and sprite:
			sprite.modulate = Color.WHITE


func trigger_hit_flash(duration: float = 0.1) -> void:
	_flash_timer = duration
	if sprite:
		sprite.modulate = Color(2.4, 2.4, 2.4, 1.0)


func _clamp_to_stage() -> void:
	global_position.x = clampf(global_position.x, stage_min_x, stage_max_x)
	global_position.y = clampf(global_position.y, lane_min_y, lane_max_y)


func take_hit(attacker: FighterBase, data: AttackData, hit_pos: Vector2) -> bool:
	if is_dead:
		return false

	hp = maxi(0, hp - data.damage)
	health_changed.emit(hp, max_hp)
	trigger_hit_flash(0.11)

	var push_dir := 1.0 if global_position.x >= attacker.global_position.x else -1.0
	if is_zero_approx(global_position.x - attacker.global_position.x):
		push_dir = float(attacker.facing)
	knockback_velocity = Vector2(push_dir * data.knockback, 0.0)
	if data.launch_velocity > 0.0:
		z_velocity = data.launch_velocity
		z_height = maxf(z_height, 1.0)

	_spawn_hit_spark(hit_pos, data.damage, data.causes_knockdown)
	get_tree().call_group("beat_em_up_stage", "on_hit_impact", data.hitstop, data.screen_shake)

	_on_damage_received(attacker, data)
	return true


func _on_damage_received(_attacker: FighterBase, _data: AttackData) -> void:
	pass


func _on_hitbox_hit_landed(target: Node, hit_pos: Vector2, data: AttackData) -> void:
	var target_fighter := target as FighterBase
	if target_fighter:
		hit_confirmed.emit(target_fighter, data, hit_pos)


func _spawn_hit_spark(hit_pos: Vector2, damage: int, is_heavy: bool) -> void:
	if HIT_SPARK_SCENE == null:
		return
	var spark := HIT_SPARK_SCENE.instantiate()
	var parent := get_tree().current_scene
	if parent:
		parent.add_child(spark)
		spark.global_position = hit_pos
		if spark.has_method("setup"):
			spark.setup(damage, is_heavy)
