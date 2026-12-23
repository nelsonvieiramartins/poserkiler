class_name AttackData
extends Resource

@export var damage: int = 10
@export var knockback: float = 95.0
@export var launch_velocity: float = 0.0
@export var hitstun: float = 0.24
@export var depth_tolerance: float = 18.0
@export var height_tolerance: float = 34.0
@export var hitstop: float = 0.045
@export var screen_shake: float = 2.5
@export var causes_knockdown: bool = false


static func create(
	p_damage: int,
	p_knockback: float = 95.0,
	p_launch: float = 0.0,
	p_hitstun: float = 0.24,
	p_hitstop: float = 0.045,
	p_shake: float = 2.5,
	p_knockdown: bool = false,
	p_depth_tol: float = 18.0
) -> AttackData:
	var data := AttackData.new()
	data.damage = p_damage
	data.knockback = p_knockback
	data.launch_velocity = p_launch
	data.hitstun = p_hitstun
	data.hitstop = p_hitstop
	data.screen_shake = p_shake
	data.causes_knockdown = p_knockdown
	data.depth_tolerance = p_depth_tol
	return data
