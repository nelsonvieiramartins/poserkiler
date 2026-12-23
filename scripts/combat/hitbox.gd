class_name Hitbox
extends Area2D

signal hit_landed(target: Node, hit_position: Vector2, data: AttackData)

@export var owner_fighter_path: NodePath = NodePath("../..")

var owner_fighter: FighterBase
var active_attack: AttackData
var _hit_targets: Array[Node] = []

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	owner_fighter = get_node_or_null(owner_fighter_path) as FighterBase
	monitoring = false
	monitorable = false
	if _shape:
		_shape.disabled = true
	area_entered.connect(_on_area_entered)


func activate(data: AttackData) -> void:
	active_attack = data
	_hit_targets.clear()
	if _shape:
		_shape.disabled = false
	monitoring = true
	# Also check targets already overlapping on activation frame
	call_deferred("_check_existing_overlaps")


func deactivate() -> void:
	monitoring = false
	if _shape:
		_shape.disabled = true
	active_attack = null
	_hit_targets.clear()


func _check_existing_overlaps() -> void:
	if not monitoring or active_attack == null:
		return
	for area in get_overlapping_areas():
		_try_hit(area)


func _on_area_entered(area: Area2D) -> void:
	if not monitoring or active_attack == null:
		return
	_try_hit(area)


func _try_hit(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null or hurtbox.owner_fighter == null or owner_fighter == null:
		return
	var target: FighterBase = hurtbox.owner_fighter
	if target == owner_fighter or _hit_targets.has(target):
		return

	# Classic 2.5D beat 'em up depth (Y-lane) check
	var depth_diff := absf(owner_fighter.global_position.y - target.global_position.y)
	if depth_diff > active_attack.depth_tolerance:
		return

	# Height (Z-axis) check so jumping over attacks works cleanly
	var height_diff := absf(owner_fighter.z_height - target.z_height)
	if height_diff > active_attack.height_tolerance:
		return

	var hit_pos := (global_position + hurtbox.global_position) * 0.5
	if hurtbox.receive_hit(owner_fighter, active_attack, hit_pos):
		_hit_targets.append(target)
		hit_landed.emit(target, hit_pos, active_attack)
