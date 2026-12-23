extends Node2D

const ENEMY_SCENE: PackedScene = preload("res://scenes/entities/enemy.tscn")

const LANE_MIN_Y: float = 152.0
const LANE_MAX_Y: float = 248.0
const STAGE_MIN_X: float = 24.0
const STAGE_MAX_X: float = 1240.0

@onready var entities: Node2D = $Entities
@onready var player: Player = $Entities/Player
@onready var camera: BeatEmUpCamera = $BeatEmUpCamera
@onready var hud: GameHUD = $HUD

var _wave_index: int = 1
var _wave_active: bool = true
var _wave_2_triggered: bool = false
var _stage_finished: bool = false
var _active_enemies: Array[Enemy] = []
var _hitstop_id: int = 0


func _ready() -> void:
	add_to_group("beat_em_up_stage")
	Engine.time_scale = 1.0

	player.health_changed.connect(_on_player_health_changed)
	player.combo_changed.connect(_on_player_combo_changed)
	player.died.connect(_on_player_died)
	hud.set_player_info(player.display_name, player.hp, player.max_hp)

	# Lock Wave 1 zone initially
	_apply_arena_bounds(24.0, 520.0)
	camera.set_horizontal_limits(240.0, 280.0)
	hud.set_wave_text("WAVE 1 / 2")

	_spawn_wave_1()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		Engine.time_scale = 1.0
		get_tree().reload_current_scene()
		return

	if not _wave_2_triggered and not _wave_active and player.global_position.x >= 680.0:
		_start_wave_2()


func _apply_arena_bounds(min_x: float, max_x: float) -> void:
	player.set_stage_bounds(min_x, max_x, LANE_MIN_Y, LANE_MAX_Y)
	for enemy in _active_enemies:
		if is_instance_valid(enemy):
			enemy.set_stage_bounds(min_x, max_x, LANE_MIN_Y, LANE_MAX_Y)


func _spawn_wave_1() -> void:
	_wave_index = 1
	_wave_active = true
	_spawn_enemy(Vector2(340.0, 185.0), "POSER GRUNT", 55, 1.0, Color.WHITE)
	_spawn_enemy(Vector2(420.0, 224.0), "POSER PUNK", 55, 1.0, Color(0.95, 0.85, 1.0))


func _start_wave_2() -> void:
	_wave_2_triggered = true
	_wave_index = 2
	_wave_active = true
	hud.set_go_prompt(false)
	hud.set_wave_text("WAVE 2 / 2")

	# Lock second arena zone
	_apply_arena_bounds(560.0, 1210.0)
	camera.set_horizontal_limits(800.0, 1000.0)

	_spawn_enemy(Vector2(1040.0, 175.0), "POSER GRUNT", 60, 1.0, Color.WHITE)
	_spawn_enemy(Vector2(1110.0, 232.0), "POSER PUNK", 60, 1.0, Color(0.9, 0.95, 1.0))
	_spawn_enemy(Vector2(1165.0, 200.0), "POSER BRUTE", 95, 1.18, Color(1.0, 0.78, 0.72))


func _spawn_enemy(pos: Vector2, e_name: String, e_hp: int, scale_mult: float, tint: Color) -> void:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.display_name = e_name
	enemy.max_hp = e_hp
	enemy.position = pos
	enemy.scale = Vector2(scale_mult, scale_mult)
	enemy.modulate = tint
	enemy.set_stage_bounds(player.stage_min_x, player.stage_max_x, LANE_MIN_Y, LANE_MAX_Y)
	enemy.enemy_damaged.connect(_on_enemy_damaged)
	enemy.died.connect(_on_enemy_died)
	entities.add_child(enemy)
	_active_enemies.append(enemy)


func on_hit_impact(hitstop_sec: float, shake_strength: float) -> void:
	if camera:
		camera.add_shake(shake_strength)
	if hitstop_sec > 0.0:
		_trigger_hitstop(hitstop_sec)


func _trigger_hitstop(duration: float) -> void:
	_hitstop_id += 1
	var current_id := _hitstop_id
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	if current_id == _hitstop_id and is_inside_tree():
		Engine.time_scale = 1.0


func _on_player_health_changed(current_hp: int, max_hp: int) -> void:
	hud.set_player_info(player.display_name, current_hp, max_hp)


func _on_player_combo_changed(count: int) -> void:
	hud.set_combo(count)


func _on_player_died(_fighter: FighterBase) -> void:
	_stage_finished = true
	hud.set_go_prompt(false)
	hud.show_end_screen(
		"GAME OVER",
		"Pressione R ou ENTER para tentar novamente",
		Color(1.0, 0.34, 0.38)
	)


func _on_enemy_damaged(enemy: Enemy) -> void:
	hud.show_enemy_info(enemy.display_name, enemy.hp, enemy.max_hp)


func _on_enemy_died(fighter: FighterBase) -> void:
	_active_enemies.erase(fighter as Enemy)
	if _active_enemies.is_empty() and not _stage_finished:
		_wave_active = false
		if _wave_index == 1:
			# Unlock scrolling to advance right to Wave 2!
			_apply_arena_bounds(STAGE_MIN_X, STAGE_MAX_X)
			camera.set_horizontal_limits(240.0, 1000.0)
			hud.set_go_prompt(true)
		else:
			_stage_finished = true
			hud.set_wave_text("CLEAR!")
			hud.show_end_screen(
				"STAGE CLEAR!",
				"Todos os posers derrotados! Pressione R ou ENTER para jogar de novo",
				Color(1.0, 0.88, 0.32)
			)
