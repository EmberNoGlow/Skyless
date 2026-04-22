extends Node2D

signal room_cleared

@export var enemy_scenes: Array[PackedScene]
@export var waves: Array[int] = [3, 5, 2]
@export var time_between_waves: float = 1.5

var current_wave_index: int = 0
var active_enemies: int = 0
var is_cleared: bool = false
var encounter_started: bool = false

# SpawnPoints node should be a child of the room and contain spawn point nodes.
@onready var spawn_points: Node = $SpawnPoints
@onready var room_trigger: Area2D = $RoomTrigger

func _ready() -> void:
	randomize()
	if waves.is_empty() or enemy_scenes.is_empty():
		is_cleared = true

	if room_trigger:
		room_trigger.body_entered.connect(_on_room_trigger_body_entered)
	else:
		push_error("%s: RoomTrigger not found!" % name)

# Called when player enters the room trigger
func _on_room_trigger_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		start_encounter()

func start_encounter() -> void:
	if is_cleared or encounter_started:
		return
	encounter_started = true
	print("%s: Encounter started!" % name)
	# ensure spawn points are valid and transforms are up-to-date
	await get_tree().process_frame
	spawn_wave()

func spawn_wave() -> void:
	if current_wave_index >= waves.size():
		finish_encounter()
		return

	var enemies_to_spawn = waves[current_wave_index]
	active_enemies = enemies_to_spawn

	var points = _get_spawn_point_nodes()
	if points.is_empty():
		push_error("%s: No spawn points found!" % name)
		finish_encounter()
		return

	for i in range(enemies_to_spawn):
		# spawn with a small deferred call so multiple instantiations don't block
		call_deferred("_create_enemy", points)

# Create an enemy and place it relative to the room (use local position)
func _create_enemy(points: Array) -> void:
	if enemy_scenes.is_empty():
		return

	var enemy_scene = enemy_scenes[randi() % enemy_scenes.size()]
	var enemy_instance = enemy_scene.instantiate() as Node2D

	# pick a random spawn point node (these are children of this room)
	var random_point = points[randi() % points.size()]

	# Add enemy as a child of the room so it inherits room transform
	add_child(enemy_instance)
	# set local position to the spawn point's local position
	# this avoids any global coordinate mismatch
	enemy_instance.position = random_point.position

	# connect to enemy death signal (assumes enemy has 'died' signal)
	if enemy_instance.has_signal("died"):
		enemy_instance.died.connect(_on_enemy_died)
	else:
		# fallback: if enemy has a health node or custom API, adapt here
		push_warning("%s: Spawned enemy has no 'died' signal." % name)

	print("%s: Spawned enemy at local %s (global %s)" % [name, str(enemy_instance.position), str(enemy_instance.global_position)])

func _get_spawn_point_nodes() -> Array:
	# spawn points should be in group "spawn_point" and be children of this room
	var points: Array = []
	if not spawn_points:
		return points
	for child in spawn_points.get_children():
		if child is Node2D and child.is_in_group("spawn_point"):
			points.append(child)
	# fallback: if none in group, take all Node2D children
	if points.is_empty():
		for child in spawn_points.get_children():
			if child is Node2D:
				points.append(child)
	return points

func _on_enemy_died() -> void:
	active_enemies -= 1
	print("%s: Enemy died. Active: %d" % [name, active_enemies])

	if active_enemies <= 0:
		current_wave_index += 1
		if current_wave_index < waves.size():
			await get_tree().create_timer(time_between_waves).timeout
			spawn_wave()
		else:
			finish_encounter()

func finish_encounter() -> void:
	is_cleared = true
	emit_signal("room_cleared")
	print("%s: Room cleared!" % name)
