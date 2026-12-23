class_name Player
extends FighterBase

signal combo_changed(combo_count: int)

enum State { IDLE, MOVE, JUMP, ATTACK, JUMP_ATTACK, HURT, KO }

@export_group("Player Combat")
@export var jump_velocity: float = 240.0
@export var combo_reset_time: float = 2.2
@export var invuln_after_hit: float = 0.25

var state: State = State.IDLE
var combo_step: int = 0
var combo_queued: bool = false
var combo_count: int = 0

var _state_timer: float = 0.0
var _attack_elapsed: float = 0.0
var _attack_hitbox_on: bool = false
var _combo_decay_timer: float = 0.0
var _invuln_timer: float = 0.0

# 3-hit combo timing & hit definitions: [duration, active_start, active_end, anim_name, AttackData]
var _combo_attacks: Array[Dictionary] = []
var _jump_attack_data: AttackData


func _ready() -> void:
	super._ready()

	_combo_attacks = [
		{
			"anim": &"attack_1",
			"duration": 0.22,
			"active_start": 0.06,
			"active_end": 0.14,
			"lunge": 24.0,
			"data": AttackData.create(10, 75.0, 0.0, 0.24, 0.035, 1.8, false),
		},
		{
			"anim": &"attack_2",
			"duration": 0.24,
			"active_start": 0.07,
			"active_end": 0.16,
			"lunge": 32.0,
			"data": AttackData.create(12, 95.0, 0.0, 0.28, 0.045, 2.6, false),
		},
		{
			"anim": &"attack_3",
			"duration": 0.34,
			"active_start": 0.09,
			"active_end": 0.21,
			"lunge": 46.0,
			"data": AttackData.create(22, 175.0, 145.0, 0.45, 0.075, 5.2, true),
		},
	]
	_jump_attack_data = AttackData.create(15, 130.0, 70.0, 0.32, 0.055, 3.6, true, 20.0)

	hit_confirmed.connect(_on_player_hit_confirmed)
	play_anim(&"idle")


func _physics_process(delta: float) -> void:
	_update_flash(delta)
	_update_timers(delta)

	match state:
		State.IDLE, State.MOVE:
			_process_ground_movement(delta)
		State.JUMP:
			_process_air_movement(delta, false)
		State.JUMP_ATTACK:
			_process_air_movement(delta, true)
		State.ATTACK:
			_process_attack(delta)
		State.HURT:
			_process_hurt(delta)
		State.KO:
			_process_ko(delta)

	_clamp_to_stage()


func _update_timers(delta: float) -> void:
	if _combo_decay_timer > 0.0:
		_combo_decay_timer -= delta
		if _combo_decay_timer <= 0.0 and combo_count > 0:
			combo_count = 0
			combo_changed.emit(combo_count)

	if _invuln_timer > 0.0:
		_invuln_timer -= delta
		if hurtbox:
			hurtbox.invulnerable = _invuln_timer > 0.0
		if _invuln_timer <= 0.0 and sprite:
			sprite.visible = true
		elif sprite and state != State.KO:
			sprite.visible = int(_invuln_timer * 24.0) % 2 == 0


func _get_move_input() -> Vector2:
	return Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)


func _process_ground_movement(_delta: float) -> void:
	if Input.is_action_just_pressed("attack"):
		_start_combo_attack(0)
		return

	if Input.is_action_just_pressed("jump"):
		_start_jump()
		return

	var input_vec := _get_move_input()
	if input_vec.length() > 0.05:
		if absf(input_vec.x) > 0.1:
			set_facing(1 if input_vec.x > 0.0 else -1)
		velocity = Vector2(input_vec.x * move_speed_x, input_vec.y * move_speed_y)
		move_and_slide()
		state = State.MOVE
		play_anim(&"walk")
	else:
		velocity = Vector2.ZERO
		state = State.IDLE
		play_anim(&"idle")


func _start_jump() -> void:
	z_velocity = jump_velocity
	z_height = 1.0
	state = State.JUMP
	play_anim(&"jump", true)


func _process_air_movement(delta: float, is_attacking: bool) -> void:
	if not is_attacking and Input.is_action_just_pressed("attack"):
		state = State.JUMP_ATTACK
		play_anim(&"jump_attack", true)
		if hitbox:
			hitbox.activate(_jump_attack_data)

	var input_vec := _get_move_input()
	if not is_attacking and absf(input_vec.x) > 0.1:
		set_facing(1 if input_vec.x > 0.0 else -1)

	velocity = Vector2(input_vec.x * move_speed_x * 0.92, input_vec.y * move_speed_y * 0.75)
	move_and_slide()

	var landed := _update_z_physics(delta)
	if landed:
		if hitbox:
			hitbox.deactivate()
		state = State.IDLE
		play_anim(&"idle")


func _start_combo_attack(step: int) -> void:
	combo_step = step
	combo_queued = false
	_attack_elapsed = 0.0
	_attack_hitbox_on = false
	state = State.ATTACK

	var cfg: Dictionary = _combo_attacks[combo_step]
	play_anim(cfg["anim"], true)

	# Allow directional pivot before combo step starts
	var input_x := Input.get_axis("move_left", "move_right")
	if absf(input_x) > 0.15:
		set_facing(1 if input_x > 0.0 else -1)


func _process_attack(delta: float) -> void:
	var cfg: Dictionary = _combo_attacks[combo_step]
	_attack_elapsed += delta

	# Buffer next combo hit during attack window
	if combo_step < _combo_attacks.size() - 1 and _attack_elapsed >= 0.06:
		if Input.is_action_just_pressed("attack"):
			combo_queued = true

	var active_start: float = cfg["active_start"]
	var active_end: float = cfg["active_end"]
	var duration: float = cfg["duration"]

	if _attack_elapsed >= active_start and _attack_elapsed <= active_end:
		if not _attack_hitbox_on:
			_attack_hitbox_on = true
			if hitbox:
				hitbox.activate(cfg["data"])
		# Subtle forward step on strike
		velocity = Vector2(float(facing) * float(cfg["lunge"]), 0.0)
		move_and_slide()
	else:
		if _attack_hitbox_on:
			_attack_hitbox_on = false
			if hitbox:
				hitbox.deactivate()
		velocity = Vector2.ZERO

	if _attack_elapsed >= duration:
		if hitbox:
			hitbox.deactivate()
		if combo_queued and combo_step < _combo_attacks.size() - 1:
			_start_combo_attack(combo_step + 1)
		else:
			combo_step = 0
			state = State.IDLE
			play_anim(&"idle")


func _process_hurt(delta: float) -> void:
	_state_timer -= delta
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 420.0 * delta)
	move_and_slide()
	_update_z_physics(delta)

	if _state_timer <= 0.0 and is_grounded():
		state = State.IDLE
		play_anim(&"idle")


func _process_ko(delta: float) -> void:
	velocity = knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 260.0 * delta)
	move_and_slide()
	_update_z_physics(delta)


func _on_damage_received(_attacker: FighterBase, data: AttackData) -> void:
	if hitbox:
		hitbox.deactivate()
	combo_queued = false
	combo_step = 0

	if hp <= 0:
		is_dead = true
		state = State.KO
		if hurtbox:
			hurtbox.invulnerable = true
		play_anim(&"ko", true)
		died.emit(self)
		return

	state = State.HURT
	_state_timer = data.hitstun
	_invuln_timer = invuln_after_hit + data.hitstun
	if hurtbox:
		hurtbox.invulnerable = true
	play_anim(&"hurt", true)


func _on_player_hit_confirmed(_target: FighterBase, _data: AttackData, _hit_pos: Vector2) -> void:
	combo_count += 1
	_combo_decay_timer = combo_reset_time
	combo_changed.emit(combo_count)
