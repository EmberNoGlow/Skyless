extends Node2D

## ==========================================
## INSPECTOR PROPERTIES
## ==========================================

# --- Layout Generation ---
@export_group("Layout Generation")
@export var noise_texture: Texture2D
@export var noise_threshold: float = 0.5 : set = set_noise_threshold
@export var cell_size: float = 64.0 : set = set_cell_size

# --- Wall Assets ---
@export_group("Wall Assets")
@export var wall_top: Texture2D
@export var wall_top_offset: Vector2 = Vector2.ZERO
@export var wall_bottom: Texture2D
@export var wall_bottom_offset: Vector2 = Vector2.ZERO
@export var wall_side: Texture2D
@export var wall_side_offset: Vector2 = Vector2.ZERO
@export var wall_scale: Vector2 = Vector2.ONE
@export var wall_mul: float = 1.0;

# --- Generation Control ---
@export_group("Generation Control")
@export var generate_on_ready: bool = true

# --- Customization ---
@export_group("Customization")
@export var draw_top_walls: bool = true : set = set_draw_top_walls
@export var draw_bottom_walls: bool = true : set = set_draw_bottom_walls
@export var draw_side_walls: bool = true : set = set_draw_side_walls

## ==========================================
## INTERNAL VARIABLES
## ==========================================

var map_width: int = 0
var map_height: int = 0
var grid_data: Array = []

var img: Image

const FRONT_WALL_MAT : ShaderMaterial = preload("uid://c010qp3fybra5")
const SIDE_WALL_MAT : ShaderMaterial = preload("uid://caamssyf22rqn")


## ==========================================
## GODOT BUILT-IN FUNCTIONS
## ==========================================

func _ready():
	if generate_on_ready:
		generate_room()

func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_R:
			print("Regenerating room...")
			generate_room()

## ==========================================
## PROPERTY SETTERS
## ==========================================

func set_noise_threshold(value: float):
	noise_threshold = value
	if Engine.is_editor_hint():
		if get_tree() and get_tree().is_debugging_collision_enabled():
			generate_room()

func set_cell_size(value: float):
	cell_size = value
	if Engine.is_editor_hint():
		if get_tree() and get_tree().is_debugging_collision_enabled():
			generate_room()

func set_draw_top_walls(value: bool):
	draw_top_walls = value
	if Engine.is_editor_hint():
		if get_tree() and get_tree().is_debugging_collision_enabled():
			generate_room()

func set_draw_bottom_walls(value: bool):
	draw_bottom_walls = value
	if Engine.is_editor_hint():
		if get_tree() and get_tree().is_debugging_collision_enabled():
			generate_room()

func set_draw_side_walls(value: bool):
	draw_side_walls = value
	if Engine.is_editor_hint():
		if get_tree() and get_tree().is_debugging_collision_enabled():
			generate_room()

## ==========================================
## MAIN GENERATION LOGIC
## ==========================================

func generate_room():
	for child in get_children():
		child.queue_free()
	
	if not noise_texture:
		push_error("RoomGenerator: No noise texture assigned! Cannot generate room.")
		return
	if not wall_top and draw_top_walls:
		push_warning("RoomGenerator: 'Wall Top' asset is missing, but 'Draw Top Walls' is enabled.")
	if not wall_bottom and draw_bottom_walls:
		push_warning("RoomGenerator: 'Wall Bottom' asset is missing, but 'Draw Bottom Walls' is enabled.")
	if not wall_side and draw_side_walls:
		push_warning("RoomGenerator: 'Wall Side' asset is missing, but 'Draw Side Walls' is enabled.")

	if noise_texture is NoiseTexture2D:
		img = Image.create(noise_texture.width, noise_texture.height, false, Image.FORMAT_RGBA8)
		var noise: FastNoiseLite = noise_texture.noise
		for y in range(noise_texture.height):
			for x in range(noise_texture.width):
				var noise_value = noise.get_noise_2d(x, y)
				var normalized = (noise_value + 1.0) / 2.0
				var color = Color(normalized, normalized, normalized, 1.0)
				img.set_pixel(x, y, color)
	else:
		img = noise_texture.get_image()

	map_width = img.get_width()
	map_height = img.get_height()

	grid_data.resize(map_width)
	for x in range(map_width):
		grid_data[x] = []
		for y in range(map_height):
			var color = img.get_pixel(x, y)
			var value = color.r
			grid_data[x].append(1 if value > noise_threshold else 0)

	for x in range(map_width):
		for y in range(map_height):
			if grid_data[x][y] == 1:
				create_wall_pieces(x, y)

	print("Room generation complete. Grid size: ", map_width, "x", map_height)

## ==========================================
## WALL PLACEMENT LOGIC
## ==========================================

func create_wall_pieces(x: int, y: int):
	var base_world_pos = Vector2(x * cell_size, y * cell_size)
	
	var has_top_neighbor = (y > 0 and grid_data[x][y-1] == 1)
	var has_bottom_neighbor = (y < map_height - 1 and grid_data[x][y+1] == 1)
	var has_left_neighbor = (x > 0 and grid_data[x-1][y] == 1)
	var has_right_neighbor = (x < map_width - 1 and grid_data[x+1][y] == 1)

	# --- Draw Wall Segments ---

	# Create sprites and set common properties
	var top_sprite = Sprite2D.new() if draw_top_walls and not has_top_neighbor else null
	var bottom_sprite = Sprite2D.new() if draw_bottom_walls and not has_bottom_neighbor else null
	var left_sprite = Sprite2D.new() if draw_side_walls and not has_left_neighbor else null
	var right_sprite = Sprite2D.new() if draw_side_walls and not has_right_neighbor else null

	# --- Assign Textures and Apply Offsets ---

	# Top Wall
	if top_sprite and wall_top:
		top_sprite.texture = wall_top
		top_sprite.material = FRONT_WALL_MAT
		top_sprite.position = base_world_pos + wall_top_offset
		top_sprite.scale = wall_scale*wall_mul
		top_sprite.z_index = 1 # Ensure top walls are visually on top of sides if they overlap
		add_child(top_sprite)
	elif draw_top_walls and not has_top_neighbor:
		push_warning("RoomGenerator: 'Wall Top' asset is missing. Cannot draw top wall at (%d, %d)." % [x, y])

	# Bottom Wall
	if bottom_sprite and wall_bottom:
		bottom_sprite.texture = wall_bottom
		bottom_sprite.material = FRONT_WALL_MAT
		bottom_sprite.position = base_world_pos + wall_bottom_offset
		bottom_sprite.scale = wall_scale*wall_mul
		bottom_sprite.z_index = 1 # Ensure bottom walls are visually on top of sides if they overlap
		add_child(bottom_sprite)
	elif draw_bottom_walls and not has_bottom_neighbor:
		push_warning("RoomGenerator: 'Wall Bottom' asset is missing. Cannot draw bottom wall at (%d, %d)." % [x, y])

	# Side Walls (Left and Right)
	# Calculate applied offset for sides, inverting X for the right side.
	var applied_side_offset = wall_side_offset
	var applied_side_scale = wall_scale*wall_mul

	# Left Wall
	if left_sprite and wall_side:
		left_sprite.texture = wall_side
		left_sprite.material = SIDE_WALL_MAT
		# Apply the standard side offset for the left wall.
		left_sprite.position = base_world_pos + applied_side_offset
		left_sprite.scale = applied_side_scale
		left_sprite.flip_h = true # No horizontal flip for left
		left_sprite.z_index = 0 # Side walls behind top/bottom
		add_child(left_sprite)
	elif draw_side_walls and not has_left_neighbor:
		push_warning("RoomGenerator: 'Wall Side' asset is missing. Cannot draw left wall at (%d, %d)." % [x, y])

	# Right Wall
	if right_sprite and wall_side:
		right_sprite.texture = wall_side
		right_sprite.material = SIDE_WALL_MAT
		# Apply the standard side offset, but invert its X component for the right side.
		# This ensures the offset behaves symmetrically (e.g., if offset is (5,0), left moves 5 right, right moves 5 left).
		var right_offset = Vector2(-wall_side_offset.x, wall_side_offset.y)
		right_sprite.position = base_world_pos + right_offset
		right_sprite.scale = applied_side_scale
		right_sprite.flip_h = false # Horizontal flip for right
		right_sprite.z_index = 0 # Side walls behind top/bottom
		add_child(right_sprite)
	elif draw_side_walls and not has_right_neighbor:
		push_warning("RoomGenerator: 'Wall Side' asset is missing. Cannot draw right wall at (%d, %d)." % [x, y])
