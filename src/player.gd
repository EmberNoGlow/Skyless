extends CharacterBody2D

# --- Movement Parameters ---
@export_group("Movement")
@export var MAX_SPEED := 400.0
@export var ACCEL := 3000.0  # Acceleration per second (snappier)
@export var FRICTION := 2500.0  # Deceleration per second (responsive braking)
@export var STOP_THRESHOLD := 5.0

# --- Dash Parameters ---
@export_group("Dash")
@export var DASH_FORCE := 1100.0
@export var DASH_DURATION := 0.18
@export var DASH_PAUSE_TIME := 0.35
@export var MAX_DASH_COUNT := 3

# --- Internal State ---
var current_dash_count := 0
var dash_active_timer := 0.0
var dash_cooldown_timer := 0.0
var is_dashing := false
var locked_dash_direction := Vector2.ZERO

var last_input_direction := Vector2.DOWN

var chromatic_aberration_strength = 0.0

var can_attack = true
var is_attacking = false
var attack_timer = 0.0
var is_attack_freeze_timer = 0.0
var ATTACK_COOLDOWN_TIMER = 0.75

var block_input_move = false
var target_modula = Color.WHITE

var is_walk_at = false
var walk_at_check : Vector2
var walk_at_exit : Vector2

@onready var wispi = preload("res://src/wisp.tscn")
var wisps = []
var summon_time = 0.0
var max_summo_amo : int = 25

@onready var attack_area: ShapeCast2D = $AttackArea
@export var ATTACK_DAMAGE := 25.0
@export var LUNGE_DAMAGE := 40.0

@onready var camera: Camera2D = preload("res://src/camera.tscn").instantiate()
@onready var health_component: HealthComponent = $HealthComponent
@onready var svc: SubViewportContainer = $Control/SVC
@onready var ost_player: Node = $OSTplayer

const PROJECTILE = preload("uid://dxcwuglqmga4j")
@export var proj_lunge = true

var TIME = 0.0

func _ready() -> void:
	health_component.health_changed.connect(_damaged)
	get_parent().call_deferred("add_child", camera)
	ATTACK_DAMAGE += State.gamage_bonus
	LUNGE_DAMAGE += State.gamage_bonus

func _damaged(amount):
	camera.add_trauma(amount)
	chromatic_aberration_strength = 0.015

var max_score = 0.0

func _physics_process(delta: float) -> void:
	TIME += delta
	max_score = max(health_component.current_health, max_score)
	
	if has_node("CanvasLayer/Label"):
		$CanvasLayer/Label.text = "FPS: %d" % Engine.get_frames_per_second() + " " + str(global_position)

	summon_time -= delta
	summon_time = max(summon_time, 0.0)
	if Input.is_action_pressed("summon"):
		if summon_time == 0 and wisps.size() < max_summo_amo:
			summon_time = 0.1
			summon_wisp()
	
	$CanvasLayer/Control/SoulsBalls.text = str(wisps.size(), "/", max_summo_amo, "⚾")

	# --- Camera Handling ---
	if not is_walk_at:
		camera.target_pos = self.position
	else:
		if camera.global_position.distance_to(walk_at_check) <= 100.0:
			camera.target_pos = walk_at_exit
			var dir = walk_at_check.direction_to(walk_at_exit)
			global_position = walk_at_exit + (dir * 400.0)
			last_input_direction = dir 
			block_input_move = true
		if camera.global_position.distance_to(walk_at_exit) <= 100.0:
			is_walk_at = false
			block_input_move = false

	# --- Timers ---
	dash_active_timer -= delta
	dash_cooldown_timer -= delta
	attack_timer -= delta
	is_attack_freeze_timer -= delta

	# --- Input Handling ---
	var horizontal = Input.get_action_strength("right") - Input.get_action_strength("left")
	var vertical = Input.get_action_strength("forward") - Input.get_action_strength("backward")
	var input_dir = Vector2(horizontal, -vertical).normalized()

	if block_input_move:
		input_dir = Vector2.ZERO

	# Update facing direction (can always look around, even during attack)
	if input_dir != Vector2.ZERO:
		last_input_direction = input_dir

	# --- Dash Handling ---
	handle_dash_input(input_dir)

	# --- Movement ---
	if dash_active_timer > 0:
		toogle_physics_layer_mask(2, false)
		velocity = locked_dash_direction * DASH_FORCE
	else:
		toogle_physics_layer_mask(2, true)
		is_dashing = false
		apply_normal_physics(input_dir, delta)

	# --- Rotation ---
	%SlashAnimControl.rotation = atan2(-last_input_direction.x, last_input_direction.y)
	%LungeAnimControl.rotation = atan2(-last_input_direction.x, last_input_direction.y)

	# --- Attack Handling ---
	if can_attack and Input.is_action_just_pressed("attack"):
		execute_attack()
	
	# Reset attack state when timer finishes
	if attack_timer <= 0 and is_attacking:
		is_attacking = false
		attack_area.enabled = false
		can_attack = true
	
	# Reset movement lock when timer finishes
	if is_attack_freeze_timer <= 0:
		block_input_move = false

	# --- VFX ---
	set_chromatic_aberration_params(delta)
	set_motion_blur_shader_params(delta)
	
	svc.turn = last_input_direction
	svc.vel_len = velocity.normalized().length()
	svc.modulate = lerp(svc.modulate, target_modula, 3.0 * delta)

	move_and_slide()

func toogle_physics_layer_mask(i: int, value: bool):
	self.set_collision_mask_value(i, value)
	self.set_collision_layer_value(i, value)

func handle_dash_input(input_dir: Vector2):
	if block_input_move:
		return
	
	if Input.is_action_pressed("dash"):
		if dash_cooldown_timer <= 0 and current_dash_count < MAX_DASH_COUNT:
			if current_dash_count == 0:
				locked_dash_direction = input_dir.normalized() if input_dir != Vector2.ZERO else last_input_direction
			execute_single_dash()

	if dash_cooldown_timer <= 0 and not Input.is_action_pressed("dash"):
		current_dash_count = 0

func execute_single_dash():
	is_dashing = true
	current_dash_count += 1
	dash_active_timer = DASH_DURATION
	dash_cooldown_timer = DASH_PAUSE_TIME
	velocity = locked_dash_direction * DASH_FORCE

func apply_normal_physics(input_dir: Vector2, delta: float):
	"""Apply acceleration/friction using physics-based approach."""
	
	if input_dir != Vector2.ZERO:
		# Accelerate towards target velocity
		var target_velocity = input_dir * MAX_SPEED
		velocity = velocity.move_toward(target_velocity, ACCEL * delta)
	else:
		# Decelerate to stop
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
		
		# Snap to zero when very slow
		if velocity.length() < STOP_THRESHOLD:
			velocity = Vector2.ZERO

func execute_attack():
	svc.start_attack()
	var lunge = false
	
	if dash_cooldown_timer >= DASH_PAUSE_TIME / 2.0:
		lunge = true
	
	if lunge:
		%LungeAnim.slash()
		var proj = PROJECTILE.instantiate()
		proj.dir = last_input_direction
		get_parent().add_child(proj)
		proj.global_position = global_position + (last_input_direction * 50)
	else:
		%SlashAnim.slash()
	
	is_attacking = true
	can_attack = false
	block_input_move = true
	is_attack_freeze_timer = 0.6
	attack_timer = ATTACK_COOLDOWN_TIMER
	
	# Enable attack hitbox
	attack_area.enabled = true
	attack_area.force_shapecast_update()
	
	# Check for enemies
	var bodies_amount = attack_area.get_collision_count()
	var knockback_dir = last_input_direction.normalized()
	
	for i in range(bodies_amount):
		var body = attack_area.get_collider(i)
		var health_comp = body.get_node_or_null("HealthComponent")
		
		if health_comp and body.has_method("take_stun"):  # Enemy check
			var damage_amount = LUNGE_DAMAGE if lunge else ATTACK_DAMAGE
			
			health_comp.take_damage(damage_amount)
			body.take_stun(0.6)  # Stun for 0.6 seconds
			body.take_knockback(knockback_dir)  # Knockback

func set_chromatic_aberration_params(delta: float):
	var param = %ChromAbb.get_instance_shader_parameter("spread")
	if param == null:
		param = 0.0

	param = lerp(param, chromatic_aberration_strength, delta * 15.0)
	%ChromAbb.set_instance_shader_parameter("spread", param)

	if chromatic_aberration_strength > 0:
		chromatic_aberration_strength = lerp(chromatic_aberration_strength, 0.0, delta * 3.0)

func set_motion_blur_shader_params(delta: float):
	var param = svc.get_instance_shader_parameter("dir")
	if param == null:
		param = Vector2.ZERO

	var target_val = Vector2.ZERO
	if is_dashing and velocity.length() > 0:
		target_val = velocity.normalized()

	param = lerp(param, target_val * 0.2, delta * 15.0)
	svc.set_instance_shader_parameter("dir", param)
	svc.position = -param * 64

var diening = false

func die():
	if diening: return
	diening = true # Beee!
	
	$OSTplayer/Die.playing = false
	State.maxscoreper = max_score
	State.timeper = TIME
	State.timegame += TIME
	State.enemies_deaded_max += State.enemies_deaded
	
	State.player_current_health = 0.0 
	
	block_input_move = true
	var crect = ColorRect.new()
	crect.size = Vector2(99999, 99999)
	crect.position = Vector2(-49999, -49999)
	crect.color = Color.BLACK

	var parent = get_parent()
	parent.add_child(crect)
	parent.move_child(self, parent.get_child_count() - 1)

	svc.start_die()
	health_component.divine = true
	ost_player.get_node("Die").play()
	
	Engine.time_scale = 0.5
	await get_tree().create_timer(0.25).timeout
	Engine.time_scale = 1.0
	await get_tree().create_timer(1.75).timeout
	target_modula = Color.BLACK
	
	await get_tree().create_timer(2.0).timeout
	get_tree().change_scene_to_file("res://src/start_room.tscn")

func walk_at(check: Vector2, exit: Vector2):
	if is_walk_at:
		return
	print(check, "      ", exit)
	is_walk_at = true
	camera.target_pos = check
	walk_at_check = check
	walk_at_exit = exit

func at():
	var tw = create_tween()

	tw.tween_property($CanvasLayer/ColorRect, "color:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property($CanvasLayer/ColorRect, "color:a", 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)



func summon_wisp():
	var wisp = wispi.instantiate()
	get_parent().add_child(wisp)
	wisps.append(wisp)
	wisp.global_position = global_position + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 90.0
	wisp.index = wisps.size() - 1
	health_component.take_damage(1.0)

func unsummon(index: int):
	wisps.remove_at(index)
	var ind = 0
	for i in wisps:
		i.index = ind
		ind += 1
