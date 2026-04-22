# --- CharacterBody2D Script for "Kamikaze Fireball" ---
extends CharacterBody2D

# --- Export Variables (Adjustable in Inspector) ---

@export var DAMAGE: float = 5.0  # Amount of damage the fireball deals on impact.
@export var SPEED: float = 650.0  # Base movement speed of the fireball.
@export var FOLLOW_SPEED_LERP: float = 0.1  # Smoothing factor for following player/enemy.
@export var DETECTION_RADIUS: float = 150.0 # Radius for the ShapeCast2D to detect enemies.
@export var LIFETIME: float = 10.0 # How long the fireball lives before disappearing.

# --- Internal Variables ---

var target_enemy: CharacterBody2D = null # The enemy this fireball is currently pursuing.
var player_node: CharacterBody2D = null # Reference to the player node.
@onready var detection_cast: ShapeCast2D = $ShapeCast2D # Reference to the detection ShapeCast2D.
var time_alive: float = 0.0 # Timer to track fireball's lifetime.
var index : int

# --- Built-in Godot Functions ---

func _ready():
	player_node = get_tree().get_first_node_in_group("player") # Or get_node("/root/YourScene/Player")
	start_juice()

func start_juice():
	var tw = create_tween().set_loops() # infinite looping tween

	# Scale pulse
	tw.tween_property(self, "scale", Vector2(1.2, 1.2), 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "scale", Vector2(0.8, 0.8), 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func fade_and_die():
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)


func _physics_process(delta):
	# Increment lifetime timer.
	time_alive += delta
	if time_alive >= LIFETIME:
		if time_alive >= LIFETIME:
			player_node.unsummon(index)
			fade_and_die()
			return


	# --- Target Detection ---
	update_target_enemy()

	# --- Movement Logic ---
	var current_target_position = Vector2.ZERO

	if target_enemy and is_instance_valid(target_enemy):
		# If we have a valid enemy target, move towards it.
		current_target_position = target_enemy.global_position
	elif player_node and is_instance_valid(player_node):
		# If no enemy, move towards the player.
		current_target_position = player_node.global_position
	else:
		# No target found, move in a default direction or stop.
		# For now, let's stop to avoid unpredictable movement.
		velocity = Vector2.ZERO
		move_and_slide()
		return

	# Smoothly move towards the target position using Lerp.
	velocity = velocity.lerp(get_direction_to(current_target_position) * SPEED, FOLLOW_SPEED_LERP)

	if self.global_position.distance_to(player_node.global_position) > 1200:
		self.global_position = player_node.global_position - (self.global_position.direction_to(player_node.global_position)+Vector2(randf_range(0.0,1.0),randf_range(0.0,1.0))).normalized()*500.0

	# Apply movement.
	move_and_slide()

	# --- Collision Handling (Kamikaze Attack) ---
	# Check if the ShapeCast has collided with anything.
	if detection_cast.get_collision_count() > 0:
		for i in range(detection_cast.get_collision_count()):
			var collider = detection_cast.get_collider(i)
			
			# Check if the collider is an enemy with a HealthComponent.
			if collider and collider.has_node("HealthComponent") and collider != player_node:
				# Apply damage to the enemy's HealthComponent.
				collider.get_node("HealthComponent").take_damage(DAMAGE)
				
				# Destroy this fireball on impact.
				player_node.unsummon(index)
				queue_free()
				return # Exit early after attacking.
			
			# Optional: If the collider is the player and we are supposed to attack enemies,
			# you might want to ignore player collision or handle it differently.
			# For kamikaze, we usually want it to explode on first enemy hit.


func get_direction_to(target_position: Vector2) -> Vector2:
	"""Calculates the normalized direction vector from the fireball to the target."""
	var direction = target_position - global_position
	if direction.length_squared() > 0: # Avoid division by zero if already at target.
		var sign = 1
		if global_position.distance_to(player_node.global_position) < randi_range(60, 140): sign = -1
		return sign*(direction.normalized()+Vector2( randf_range(-1.0,1.0),randf_range(-1.0,1.0) ) ).normalized()
	return Vector2.ZERO


func update_target_enemy():
	"""Scans for nearby enemies and sets one as the target."""
	# Force the ShapeCast to update its collisions.
	detection_cast.force_shapecast_update()
	
	var detected_colliders = []
	for i in range(detection_cast.get_collision_count()):
		var collider = detection_cast.get_collider(i)
		# Add checks to ensure the collider is an enemy and not the player.
		# You might want to use groups or specific node types for this.
		if collider and collider != player_node and collider.has_node("HealthComponent"):
			detected_colliders.append(collider)

	if not detected_colliders.is_empty():
		# If we found enemies, pick a random one to target.
		# You could also pick the closest one if that's more desirable.
		target_enemy = detected_colliders.pick_random()
	else:
		# No enemies detected, clear the target.
		target_enemy = null
