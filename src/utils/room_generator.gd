# room_generator.gd
extends Node2D

@export var room_templates: Array[PackedScene]
@export var start_room_index: int = 0
@export var max_rooms: int = 10

var generated_rooms: Array = []
var current_room: Node2D
var room_connection_map: Dictionary = {}
var next_room_id: int = 0

signal room_generated(room_node)
signal player_entered_room(room_node)

func _ready():
	randomize()
	generate_level()

func generate_level():
	if room_templates.is_empty():
		push_error("No room templates assigned!")
		return

	var start_room_scene = room_templates[start_room_index]
	if not start_room_scene:
		push_error("Invalid start_room_index!")
		return

	var start_room_instance = start_room_scene.instantiate()
	start_room_instance.name = "Room_" + str(next_room_id)
	add_child(start_room_instance)
	generated_rooms.append(start_room_instance)
	room_connection_map[next_room_id] = {}
	current_room = start_room_instance
	emit_signal("room_generated", start_room_instance)
	next_room_id += 1

	var rooms_to_process: Array = [start_room_instance]

	while rooms_to_process.size() > 0 and generated_rooms.size() < max_rooms:
		var room_to_connect_from = rooms_to_process.pop_front()
		var room_to_connect_from_id = int(room_to_connect_from.name.split("_")[1])

		var exit_markers = room_to_connect_from.find_children("", "Marker2D")
		var available_exits = []
		
		for marker in exit_markers:
			if marker.name.begins_with("Exit_"):
				available_exits.append(marker)

		for exit_marker in available_exits:
			if generated_rooms.size() >= max_rooms:
				break

			var next_room_template = get_random_room_template(room_to_connect_from)
			if next_room_template:
				var new_room_instance = next_room_template.instantiate()
				new_room_instance.name = "Room_" + str(next_room_id)

				var entry_markers = new_room_instance.find_children("", "Marker2D")
				var available_entry_points = []
				
				for marker in entry_markers:
					if not marker.name.begins_with("Exit_"):
						available_entry_points.append(marker)

				if not available_entry_points.is_empty():
					var chosen_entry_marker = available_entry_points[randi() % available_entry_points.size()]

					# Position the new room
					add_child(new_room_instance)
					new_room_instance.force_update_transform()

					var offset = exit_marker.global_position - chosen_entry_marker.global_position
					new_room_instance.global_position += offset
					generated_rooms.append(new_room_instance)
					rooms_to_process.append(new_room_instance)
					room_connection_map[next_room_id] = {}

					# Handle door connections
					_setup_door_connections(exit_marker, chosen_entry_marker)

					# Record connection
					var new_room_id = next_room_id
					room_connection_map[room_to_connect_from_id][exit_marker.name] = new_room_id

					emit_signal("room_generated", new_room_instance)
					next_room_id += 1
				else:
					new_room_instance.queue_free()
					push_warning("Room has no entry points.")

	print("Generated ", generated_rooms.size(), " rooms.")

func _setup_door_connections(exit_marker: Marker2D, entry_marker: Marker2D):
	# Exit side door
	if exit_marker.has_node("Door"):
		var exit_door = exit_marker.get_node("Door")
		if entry_marker.has_node("Door"):
			var entry_door = entry_marker.get_node("Door")
			exit_door.exit_point_pos = entry_door.global_position
		exit_door.one_end = false

	# Entry side door
	if entry_marker.has_node("Door"):
		var entry_door = entry_marker.get_node("Door")
		entry_door.entry_point_pos = entry_marker.global_position
		if exit_marker.has_node("Door"):
			var exit_door = exit_marker.get_node("Door")
			entry_door.exit_point_pos = exit_door.global_position
		entry_door.one_end = false

func get_random_room_template(current_room_node: Node2D) -> PackedScene:
	return room_templates[randi() % room_templates.size()]
