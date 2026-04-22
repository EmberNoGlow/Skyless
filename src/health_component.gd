extends Node
class_name HealthComponent

@export var max_health := 100.0
var current_health: float
var divine := false # immortality
var gamage_bonus = 1.0

signal health_changed(new_health: float)
signal died

func _ready() -> void:
	if not State.player_max_health == 0.0:
		max_health = State.player_max_health
	if State.player_current_health == 0.0:
		current_health = max_health
	else:
		current_health = State.player_current_health

func take_damage(amount: float) -> void:
	if divine : return
	
	current_health -= amount*gamage_bonus
	health_changed.emit(current_health)
	
	if current_health <= 0:
		die()

func die() -> void:
	died.emit()
	if get_parent().has_method("die"):
		get_parent().die()
	else:
		State.enemies_deaded += 1
		get_parent().died.emit()
