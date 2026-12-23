extends Node2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var damage_label: Label = $DamageLabel

var _elapsed: float = 0.0
var _duration: float = 0.32


func setup(damage: int, is_heavy: bool = false) -> void:
	if damage_label:
		damage_label.text = str(damage)
		damage_label.modulate = Color(1.0, 0.38, 0.35) if is_heavy else Color(1.0, 0.94, 0.55)
	if sprite:
		var s := 1.4 if is_heavy else 0.95
		sprite.scale = Vector2(s, s)
		sprite.rotation = randf_range(-0.6, 0.6)


func _process(delta: float) -> void:
	_elapsed += delta
	var t := clampf(_elapsed / _duration, 0.0, 1.0)
	if sprite:
		sprite.scale = sprite.scale.lerp(Vector2(0.2, 0.2), delta * 12.0)
		sprite.modulate.a = 1.0 - t
	if damage_label:
		damage_label.position.y -= 28.0 * delta
		damage_label.modulate.a = 1.0 - maxf(0.0, (t - 0.35) / 0.65)
	if _elapsed >= _duration:
		queue_free()
