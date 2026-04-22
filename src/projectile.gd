extends Node2D

@export var DAMAGE = 30.0
@export var SPEED = 300.0

var dir := Vector2.ZERO

var die = false

var detected = null

func _ready() -> void:
	await get_tree().create_timer(3.0).timeout
	die = true
	await get_tree().create_timer(2.0).timeout
	queue_free()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		if body.has_node("HealthComponent"):
			if body.is_in_group("player"):return
			body.get_node("HealthComponent").take_damage(DAMAGE)
			die = true
			await get_tree().create_timer(2.0).timeout
			queue_free()

func _on_detect_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		if body.has_node("HealthComponent"):
			if body.is_in_group("player"):return
			detected = body


func _physics_process(delta: float) -> void:
	if die:
		if $Area2D:
			dir = Vector2.ZERO
			$Area2D.queue_free()
		$CPUParticles2D.color = $CPUParticles2D.color.lerp(Color(0.0,0.0,0.0,0.0), delta*5.0)
		$CPUParticles2D.scale_amount_max = lerp($CPUParticles2D.scale_amount_max, 3.0, delta*5.0)
		$CPUParticles2D.scale_amount_min = lerp($CPUParticles2D.scale_amount_min, 3.0, delta*5.0)
	position += dir*SPEED*delta*10.0
	if detected != null:
		dir = lerp(dir, global_position.direction_to(detected.global_position), delta)
