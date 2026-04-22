extends Node2D

@onready var ray: Sprite2D = $Ray
@export var cost = 5

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var tw = create_tween().set_loops()
	
	tw.tween_property(self, "modulate:a", 0.75, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	$Header.text += str("   ", "+(", cost, ")")

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("interact"):
		for i in $shape_cast.get_collision_count():
			var collider = $shape_cast.get_collider(i) as Node
			if collider.is_in_group("player"):
				gift(collider)

func gift(body):
	State.gamage_bonus += cost
	body.health_component.take_damage(cost)
	body.health_component.take_damage(-cost)
	queue_free()
