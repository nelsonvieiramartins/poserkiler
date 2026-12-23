class_name Hurtbox
extends Area2D

@export var owner_fighter_path: NodePath = NodePath("../..")

var owner_fighter: FighterBase
var invulnerable: bool = false


func _ready() -> void:
	owner_fighter = get_node_or_null(owner_fighter_path) as FighterBase
	monitoring = false
	monitorable = true


func receive_hit(attacker: FighterBase, data: AttackData, hit_pos: Vector2) -> bool:
	if invulnerable or owner_fighter == null:
		return false
	return owner_fighter.take_hit(attacker, data, hit_pos)
