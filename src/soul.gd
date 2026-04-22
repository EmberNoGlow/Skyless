extends Node2D

@export var gift = 15.0

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
			body.health_component.current_health += gift
			$Area2D.queue_free()
			$GPUParticles2D.emitting = false
			$GPUParticles2D.speed_scale = 3.0
			await get_tree().create_timer(3.0).timeout
			queue_free()
