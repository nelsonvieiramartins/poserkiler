class_name Enemy
extends FighterBase

signal enemy_damaged(enemy: Enemy)

enum State { IDLE, APPROACH, WINDUP, ATTACK, COOLDOWN, HURT, KNOCKDOWN, KO }

@export_group("Enemy AI")
@export var attack_range_x: float = 34.0
@export var attack_range_y: float = 12.0
@export var aggro_distance: float = 640.0
@export var windup_duration: float = 0.36
@export var attack_cooldown: float = 0.85
@export var attack_damage: int = 10

var state: State = State.IDLE
var target_player: Player

var _state_timer: float = 0.0
var _attack_elapsed: float = 0.0
var _attack_hitbox_on: bool = false
var _preferred_side: float = 1.0
var _ko_fade_timer: float = 1.2
var _attack_data: AttackData

@onready var hp_bar: ProgressBar = $MiniHPBar


func _ready() -> void:
	super._ready()

	_preferred_side = -1.0 if randf() < 0.5 else 1.0
	_attack_data = AttackData.create(attack_damage, 95.0, 0.0, 0.28, 0.04, 3.0, false, 16.0)
	_update_mini_bar()
	play_anim(&"idle")


func _physics_process(delta: float) -> void:
	_update_flash(delta)
	_find_player_if_needed()
	if hp_bar:
		hp_bar.position.y = -56.0 - z_height

	match state:
		State.IDLE:
			_process_idle(delta)
		State.APPROACH:
			_process_approach(delta)
		State.WINDUP:
			_process_windup(delta)
		State.ATTACK:
			_process_attack(delta)
		State.COOLDOWN:
			_process_cooldown(delta)
		State.HURT:
			_process_hurt(delta)
		State.KNOCKDOWN:
			_process_knockdown(delta)
		State.KO:
			_process_ko(delta)

	_clamp_to_stage()


func _find_player_if_needed() -> void:
	if is_instance_valid(target_player):
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		target_player = players[0] as Player


func _process_idle(_delta: float) -> void:
	velocity = Vector2.ZERO
	play_anim(&"idle")
	if not is_instance_valid(target_player) or target_player.is_dead:
		return
	if global_position.distance_to(target_player.global_position) <= aggro_distance:
		state = State.APPROACH


func _process_approach(_delta: float) -> void:
	if not is_instance_valid(target_player) or target_player.is_dead:
		state = State.IDLE
		return

	var to_player := target_player.global_position - global_position
	if absf(to_player.x) > 4.0:
		set_facing(1 if to_player.x > 0.0 else -1)

	# Switch flanking side if player crossed way past us
	if absf(to_player.x) > 70.0:
		_preferred_side = -1.0 if to_player.x > 0.0 else 1.0

	var desired_pos := Vector2(
		target_player.global_position.x + _preferred_side * (attack_range_x - 4.0),
		target_player.global_position.y
	)
	var delta_to_slot := desired_pos - global_position

	# Ready to strike if within X reach and Y lane depth
	if absf(to_player.x) <= attack_range_x and absf(to_player.y) <= attack_range_y:
		_enter_windup()
		return

	var move_dir := Vector2(
		clampf(delta_to_slot.x / 12.0, -1.0, 1.0),
		clampf(delta_to_slot.y / 8.0, -1.0, 1.0)
	)
	velocity = Vector2(move_dir.x * move_speed_x, move_dir.y * move_speed_y)
	move_and_slide()
	play_anim(&"walk")


func _enter_windup() -> void:
	state = State.WINDUP
	_state_timer = windup_duration
	velocity = Vector2.ZERO
	if is_instance_valid(target_player):
		set_facing(1 if target_player.global_position.x >= global_position.x else -1)
	play_anim(&"windup", true)


func _process_windup(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		state = State.ATTACK
		_attack_elapsed = 0.0
		_attack_hitbox_on = false
		play_anim(&"attack", true)


func _process_attack(delta: float) -> void:
	_attack_elapsed += delta
	if _attack_elapsed >= 0.07 and _attack_elapsed <= 0.17:
		if not _attack_hitbox_on:
			_attack_hitbox_on = true
			if hitbox:
				hitbox.activate(_attack_data)
		velocity = Vector2(float(facing) * 20.0, 0.0)
		move_and_slide()
	else:
		if _attack_hitbox_on:
			_attack_hitbox_on = false
			if hitbox:
				hitbox.deactivate()
		velocity = Vector2.ZERO

	if _attack_elapsed >= 0.30:
		if hitbox:
			hitbox.deactivate()
		state = State.COOLDOWN
		_state_timer = attack_cooldown + randf_range(-0.15, 0.25)
		play_anim(&"idle")


func _process_cooldown(delta: float) -> void:
	_state_timer -= delta
	velocity = Vector2.ZERO
	if _state_timer <= 0.0:
		state = State.APPROACH


func _process_hurt(delta: float) -> void:
	_state_timer -= delta
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 440.0 * delta)
	move_and_slide()
	_update_z_physics(delta)

	if _state_timer <= 0.0 and is_grounded():
		state = State.APPROACH


func _process_knockdown(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 240.0 * delta)
	move_and_slide()
	var landed := _update_z_physics(delta)

	if landed:
		_state_timer = 0.45
	if is_grounded():
		_state_timer -= delta
		if _state_timer <= 0.0:
			if hurtbox:
				hurtbox.invulnerable = false
			state = State.APPROACH


func _process_ko(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 220.0 * delta)
	move_and_slide()
	_update_z_physics(delta)

	if is_grounded():
		_ko_fade_timer -= delta
		if sprite:
			sprite.visible = int(_ko_fade_timer * 18.0) % 2 == 0
		if _ko_fade_timer <= 0.0:
			queue_free()


func _on_damage_received(attacker: FighterBase, data: AttackData) -> void:
	if hitbox:
		hitbox.deactivate()
	set_facing(1 if attacker.global_position.x >= global_position.x else -1)
	_update_mini_bar()
	enemy_damaged.emit(self)

	if hp <= 0:
		is_dead = true
		state = State.KO
		if hurtbox:
			hurtbox.invulnerable = true
		if z_height <= 0.01 and z_velocity <= 0.0:
			z_velocity = 115.0
			z_height = 1.0
		play_anim(&"ko", true)
		died.emit(self)
		return

	if data.causes_knockdown:
		state = State.KNOCKDOWN
		_state_timer = 0.55
		if hurtbox:
			hurtbox.invulnerable = true
		play_anim(&"ko", true)
	else:
		state = State.HURT
		_state_timer = data.hitstun
		play_anim(&"hurt", true)


func _update_mini_bar() -> void:
	if hp_bar == null:
		return
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	hp_bar.visible = hp < max_hp and hp > 0
