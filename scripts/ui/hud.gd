class_name GameHUD
extends CanvasLayer

@onready var player_name_label: Label = $Root/TopLeft/PlayerName
@onready var player_hp_bar: ProgressBar = $Root/TopLeft/PlayerHPBar
@onready var enemy_panel: VBoxContainer = $Root/TopRight
@onready var enemy_name_label: Label = $Root/TopRight/EnemyName
@onready var enemy_hp_bar: ProgressBar = $Root/TopRight/EnemyHPBar
@onready var combo_label: Label = $Root/ComboLabel
@onready var go_label: Label = $Root/GoLabel
@onready var wave_label: Label = $Root/WaveLabel
@onready var overlay_panel: PanelContainer = $Root/Overlay
@onready var overlay_title: Label = $Root/Overlay/VBox/Title
@onready var overlay_subtitle: Label = $Root/Overlay/VBox/Subtitle

var _enemy_hide_timer: float = 0.0
var _go_blink_time: float = 0.0
var _show_go: bool = false


func _ready() -> void:
	enemy_panel.visible = false
	combo_label.visible = false
	go_label.visible = false
	overlay_panel.visible = false


func _process(delta: float) -> void:
	if _enemy_hide_timer > 0.0:
		_enemy_hide_timer -= delta
		if _enemy_hide_timer <= 0.0:
			enemy_panel.visible = false

	if _show_go:
		_go_blink_time += delta
		go_label.visible = fmod(_go_blink_time, 0.7) < 0.45


func set_player_info(p_name: String, current_hp: int, max_hp: int) -> void:
	player_name_label.text = p_name
	player_hp_bar.max_value = max_hp
	player_hp_bar.value = current_hp


func show_enemy_info(e_name: String, current_hp: int, max_hp: int) -> void:
	enemy_name_label.text = e_name
	enemy_hp_bar.max_value = max_hp
	enemy_hp_bar.value = current_hp
	enemy_panel.visible = true
	_enemy_hide_timer = 3.0


func set_combo(count: int) -> void:
	if count >= 2:
		combo_label.text = "%d HITS!" % count
		combo_label.visible = true
	else:
		combo_label.visible = false


func set_wave_text(text: String) -> void:
	wave_label.text = text


func set_go_prompt(active: bool) -> void:
	_show_go = active
	_go_blink_time = 0.0
	go_label.visible = active


func show_end_screen(title: String, subtitle: String, title_color: Color) -> void:
	overlay_title.text = title
	overlay_title.modulate = title_color
	overlay_subtitle.text = subtitle
	overlay_panel.visible = true
