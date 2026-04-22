extends Node2D

var entry_point_pos : Vector2
var exit_point_pos : Vector2

var shape_cast : ShapeCast2D

var one_end = false

func _ready() -> void:
	if exit_point_pos == Vector2.ZERO:
		exit_point_pos = Vector2.ONE * -5000
	
	shape_cast = ShapeCast2D.new()
	var col_shape = CircleShape2D.new()
	col_shape.radius = 40.0
	shape_cast.shape = col_shape
	shape_cast.target_position = Vector2.ZERO # This is relative to the ShapeCast2D's origin.

	shape_cast.enabled = true 
	shape_cast.max_results = 4

	# Set collision properties
	shape_cast.collision_mask = 2
	shape_cast.collide_with_bodies = true

	add_child(shape_cast)
	
	
	var marker = get_parent()
	if marker is Marker2D: entry_point_pos = marker.global_position

func _physics_process(delta: float) -> void:
	if one_end: return
	
	if shape_cast.get_collision_count() > 0:
		for i in shape_cast.get_collision_count():
			var collider : PhysicsBody2D = shape_cast.get_collider(i)
			if collider.is_in_group("player"):
				if collider.has_method("walk_at"):
					collider.walk_at(entry_point_pos,exit_point_pos)
