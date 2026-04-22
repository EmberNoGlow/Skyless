extends ProgressBar

@export var HealthComponent : Node
@onready var hp_label: Label = $"../hpLabel"

const BAR = preload("uid://brih183lo1314")
const OVERBAR = preload("uid://ds1s35wm3pm0j")

func _process(delta: float) -> void:
	max_value = HealthComponent.max_health
	value = lerp(value, HealthComponent.current_health, delta*15.0)
	if hp_label:
		hp_label.text = str(max(HealthComponent.current_health,0.0), "/", max_value)
	if HealthComponent.current_health>HealthComponent.max_health:
		add_theme_stylebox_override("fill", OVERBAR)
		HealthComponent.gamage_bonus = 2.0
	else:
		add_theme_stylebox_override("fill", BAR)
		HealthComponent.gamage_bonus = 1.0
