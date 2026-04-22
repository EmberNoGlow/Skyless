extends CharacterBody2D

enum State { PATROL, CHASE, STUNNED }

@export var PATROL_SPEED := 50.0
@export var CHASE_SPEED := 150.0
@export var DAMAGE := 10.0
@export var ATTACK_INTERVAL := 1.0
@export var ATTACK_WINDUP := 0.1  # Time before attack lands (telegraph window)
@export var DETECTION_RADIUS := 450.0
@export var LOSE_INTEREST_RADIUS := 850.0
@export var STUN_DURATION := 0.5
@export var KNOCKBACK_FORCE := 700.0
@export var KNOCKBACK_FRICTION := 1500.0  # How quickly knockback decelerates

@export var PREDICTION_DISTANCE := 100.0  # Look-ahead for player movement
@export var FLANKING_CHANCE := 0.3  # 30% chance to attempt flanking
@export var PATROL_INTEREST_TIME := 3.0  # Time to spend at patrol points
@export var AGGRESSION_RAMP := 2.0  # Speed multiplier when very close

@export var ATTACK_RANGE := 130.0  # Enemies attack from this distance
@export var STOP_DISTANCE := 120.0  # Enemies stop moving at this distance (prevents pushing)


var last_player_position := Vector2.ZERO
var flanking_target := Vector2.ZERO
var is_flanking := false


@onready var player = get_tree().get_first_node_in_group("player")
@onready var health_component: HealthComponent = $HealthComponent
@onready var sprite: Sprite2D = $Sprite2D

var current_state := State.PATROL
var attack_timer := 0.0
var stun_timer := 0.0
var attack_windup_timer := 0.0
var patrol_target := Vector2.ZERO
var patrol_timer := 0.0

# Visual feedback
var base_scale := Vector2.ONE
var attack_landed := false  # CHANGED: Track if attack has landed separately
var knockback_velocity := Vector2.ZERO

const SOUL = preload("uid://mb0afm73niwd")

signal died

func _ready() -> void:
	died.connect(_on_died)
	base_scale = scale
	if sprite:
		sprite.modulate = Color.WHITE
	_pick_new_patrol_target()

func _on_died():
	print("Enemy died!")
	gift()
	queue_free()

func _physics_process(delta: float) -> void:
	if not player:
		return

	# Update timers
	stun_timer -= delta
	attack_timer -= delta
	attack_windup_timer -= delta

	_update_state()

	match current_state:
		State.PATROL:
			_handle_patrol(delta)
		State.CHASE:
			_handle_chase()
		State.STUNNED:
			_handle_stunned()

	# Apply knockback with friction (decay over time)
	if knockback_velocity.length() > 10.0:
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, KNOCKBACK_FRICTION * delta)
		velocity = knockback_velocity
	else:
		knockback_velocity = Vector2.ZERO

	move_and_slide()

	# IMPORTANT: Check for collisions *after* move_and_slide()
	_handle_collisions(delta) # Call the new collision handler

	# Update visuals
	_update_visuals(delta)

func _update_state() -> void:
	if stun_timer > 0:
		current_state = State.STUNNED
		return
	
	# FIXED: If stun timer expires, transition back to PATROL
	if current_state == State.STUNNED and stun_timer <= 0:
		current_state = State.PATROL
		_pick_new_patrol_target()
		return

	var dist = global_position.distance_to(player.global_position)

	if current_state == State.PATROL and dist <= DETECTION_RADIUS:
		if _has_line_of_sight():
			current_state = State.CHASE
	elif current_state == State.CHASE and dist > LOSE_INTEREST_RADIUS:
		current_state = State.PATROL
		_pick_new_patrol_target()

func _pick_new_patrol_target() -> void:
	var random_offset = Vector2(randf_range(-150, 150), randf_range(-150, 150))
	patrol_target = global_position + random_offset
	patrol_timer = randf_range(1.0, 3.0)

func _has_line_of_sight() -> bool:
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(global_position, player.global_position)
	query.exclude = [self]
	var result = space_state.intersect_ray(query)
	return result.is_empty() or result.collider == player

func _handle_patrol(delta: float) -> void:
	if global_position.distance_to(patrol_target) < 10.0:
		velocity = Vector2.ZERO
		patrol_timer -= delta
		if patrol_timer <= 0:
			_pick_new_patrol_target()
	else:
		velocity = global_position.direction_to(patrol_target) * PATROL_SPEED

func _handle_chase() -> void:
	var dist_to_player = global_position.distance_to(player.global_position)
	var direction_to_player = global_position.direction_to(player.global_position)

	# Predict player movement for better interception
	var predicted_player_pos = player.global_position + player.velocity.normalized() * PREDICTION_DISTANCE

	# Flanking AI: occasionally try to circle around the player
	if randf() < FLANKING_CHANCE * 0.01 and dist_to_player > ATTACK_RANGE * 2:
		is_flanking = true
		flanking_target = predicted_player_pos + Vector2(randf_range(-100, 100), randf_range(-100, 100)).normalized() * 150.0

	if is_flanking and global_position.distance_to(flanking_target) < 20.0:
		is_flanking = false

	# Movement logic with aggression scaling
	if dist_to_player <= STOP_DISTANCE:
		velocity = Vector2.ZERO
	elif is_flanking:
		velocity = global_position.direction_to(flanking_target) * CHASE_SPEED
	else:
		# Aggression ramp: faster when very close
		var aggression_multiplier = 1.0 if dist_to_player > ATTACK_RANGE * 3 else AGGRESSION_RAMP
		velocity = direction_to_player * CHASE_SPEED * aggression_multiplier

	# Attack if in range
	if attack_timer <= 0 and dist_to_player <= ATTACK_RANGE:
		_start_attack()

	last_player_position = player.global_position

func _handle_stunned() -> void:
	velocity = Vector2.ZERO

func _start_attack() -> void:
	attack_windup_timer = ATTACK_WINDUP
	attack_landed = false  # FIXED: Reset attack_landed flag
	# Set attack_timer to a value greater than ATTACK_WINDUP to prevent
	# immediate re-triggering after windup. This timer essentially controls
	# the cooldown between *finished* attacks.
	attack_timer = ATTACK_INTERVAL + ATTACK_WINDUP

func _update_visuals(delta: float) -> void:
	if not sprite:
		return

	# Telegraph: compress sprite during windup
	if attack_windup_timer > 0:
		var windup_progress = 1.0 - (attack_windup_timer / ATTACK_WINDUP)
		var compress_amount = 0.7 + (0.3 * windup_progress)  # Scales from 0.7 to 1.0
		sprite.scale = base_scale * Vector2(compress_amount, compress_amount)

		# Fade to red to show danger
		sprite.modulate = Color.WHITE.lerp(Color.RED, windup_progress * 0.5)

	# Stun: flash white and shrink slightly
	elif stun_timer > 0:
		var stun_progress = stun_timer / STUN_DURATION
		sprite.modulate = Color.WHITE if int(stun_progress * 10) % 2 == 0 else Color.YELLOW
		sprite.scale = base_scale * 0.9

	# Normal state
	else:
		sprite.scale = base_scale
		sprite.modulate = Color.WHITE

func _handle_collisions(delta: float) -> void:
	# RANGED ATTACK: Deal damage if player is in attack range (no collision needed)
	if attack_windup_timer <= 0 and not attack_landed:
		var dist_to_player = global_position.distance_to(player.global_position)
		
		if dist_to_player <= ATTACK_RANGE:  # Attack range is 120.0 by default
			_deal_damage_to_player()
			attack_landed = true
			attack_timer = ATTACK_INTERVAL
			return

func _deal_damage_to_player() -> void:
	"""Centralized damage dealing logic"""
	if player and player.has_node("HealthComponent"):
		player.get_node("HealthComponent").take_damage(DAMAGE)
		print("Enemy attacked player for ", DAMAGE, " damage!")

		# Knockback the player away
		var knockback_dir = (player.global_position - global_position).normalized()
		if player.has_method("take_knockback"):
			player.take_knockback(knockback_dir, KNOCKBACK_FORCE)
		else:
			player.velocity += knockback_dir * KNOCKBACK_FORCE

func take_stun(duration: float = STUN_DURATION) -> void:
	"""Call this when the enemy is hit"""
	stun_timer = duration
	current_state = State.STUNNED
	attack_windup_timer = 0.0
	attack_timer = ATTACK_INTERVAL # Reset attack timer when stunned

func take_knockback(direction: Vector2, force: float = KNOCKBACK_FORCE) -> void:
	"""Apply knockback when hit"""
	knockback_velocity = direction.normalized() * force
	# If the enemy is in CHASE state, temporarily revert to PATROL to stop chasing during knockback
	if current_state == State.CHASE:
		current_state = State.PATROL
		_pick_new_patrol_target()


func gift() -> void:
	var soul = SOUL.instantiate()
	get_parent().add_child(soul)
	soul.gift = 10.0
	soul.global_position = self.global_position
