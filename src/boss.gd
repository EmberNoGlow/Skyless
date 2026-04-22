extends CharacterBody2D

const SPEED = 400.0
const ACCELERATION_RATE = 3.0  # Higher = faster acceleration (tuned for delta scaling)

var area_size := 3200.0
var distance := 0.0
var target_point := Vector2.ZERO

var ray_attacking = false
var attack_timer := 0.0
var min_attack_interval := 6.0
var max_attack_interval := 15.0

signal died

func get_target_point() -> Vector2:
	var x = randi_range(-area_size/2.0, area_size/2.0)
	var y = randi_range(-area_size/2.0, area_size/2.0)
	return Vector2(x, y)

func _ready() -> void:
	randomize()
	target_point = get_target_point()
	distance = global_position.distance_to(target_point)
	# Set initial attack timer
	attack_timer = randf_range(min_attack_interval, max_attack_interval)
	died.connect(_on_died)


func _on_died():
	print("Boss died!")
	hide()
	set_process(false)
	await get_tree().create_timer(1.5).timeout
	
	var body = get_tree().get_first_node_in_group("player")
	if body:
		body.at()
	
	await get_tree().create_timer(1.5).timeout
	
	get_tree().change_scene_to_file("res://src/end.tscn")   
func handle_ray_attack():
	if ray_attacking:
		return
	var rects = [$ray_handle/rect, $ray_handle/rect2, $ray_handle/rect3, $ray_handle/rect4]
	for rect in rects:
		var rect_tween = create_tween()
		rect_tween.tween_property(rect,"color",Color(2.053, 0.0, 0.0, 1.0), 1.0)
	await get_tree().create_timer(1.0).timeout
	
	
	ray_attacking = true
	
	var tw = create_tween()
	tw.tween_property($ray_handle, "rotation", 5, 6.0).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_OUT)
	
	# Quick reset
	tw.tween_property($ray_handle, "rotation", 0.0, 0.01)
	
	await tw.finished
	ray_attacking = false
	
	for rect in rects:
		var rect_tween = create_tween()
		rect_tween.tween_property(rect,"color",Color(0.0, 0.0, 0.0, 0.0), 1.0)

func _physics_process(delta: float) -> void:
	# Decrease attack timer
	attack_timer -= delta
	if attack_timer <= 0.0 and not ray_attacking:
		handle_ray_attack()
		attack_timer = randf_range(min_attack_interval, max_attack_interval)  # Reset timer

	if ray_attacking:
		for ray in $ray_handle.get_children():
			if ray is RayCast2D:
				var collider = ray.get_collider()
				if collider != null:
					if collider.is_in_group("player"):
						collider.health_component.take_damage(1.0)
		
		velocity = Vector2.ZERO  # Stop moving during attack
		move_and_slide()
		return
	
	# Update target if close enough
	if global_position.distance_to(target_point) < distance / 2.0:
		target_point = get_target_point()
		distance = global_position.distance_to(target_point)

	# Calculate direction and target velocity
	var direction := global_position.direction_to(target_point)
	var target_velocity := direction * SPEED

	# Smooth acceleration using lerp (delta-corrected)
	velocity = velocity.lerp(target_velocity, ACCELERATION_RATE * delta)

	# Clamp velocity to max speed to prevent overshoot
	if velocity.length() > SPEED:
		velocity = velocity.normalized() * SPEED

	move_and_slide()   
