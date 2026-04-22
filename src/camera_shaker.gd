# Extends Camera2D for camera shake functionality.
extends Camera2D

## How quickly shaking will stop. A value between 0 (instant stop) and 1 (slow fade).
@export var decay: float = 0.8
## Maximum displacement of the camera in pixels.
@export var max_offset: Vector2 = Vector2(100, 75)
## Maximum rotation of the camera in radians.
@export var max_roll: float = 0.1
## The source of random values for shaking. Must be a FastNoiseLite resource.
@export var noise: FastNoiseLite

## Powers the trauma to control shake intensity over time. Higher values make the shake decay faster.
@export var trauma_power: float = 3.0

## The current level of shake trauma, from 0 (no shake) to 1 (maximum shake).
var _trauma: float = 0.0
## Internal counter for noise sampling.
var _noise_sampler_y: int = 0
## Tracks if the camera is currently shaking.
var _is_shaking: bool = false

# --- Optional: Advanced Noise Control ---
## Controls the "frequency" or "zoom" of the noise pattern. Higher values mean more detail/faster changes.
@export var noise_scale: float = 1.0
## A separate noise instance for rotation to allow independent control.
@export var rotation_noise: FastNoiseLite
## A separate noise instance for X-axis offset.
@export var x_offset_noise: FastNoiseLite
## A separate noise instance for Y-axis offset.
@export var y_offset_noise: FastNoiseLite
## Control the speed of the noise sampling.
@export var noise_speed: float = 1.0

## The initial lerp factor for returning to the default camera position.
@export var reset_lerp_speed: float = 10.0 # Higher means faster reset

var target_pos := Vector2.ZERO

func _ready():
	# Ensure a noise resource is assigned. If not, create a default one.
	if noise == null:
		noise = FastNoiseLite.new()
		noise.seed = randi_range(0, 1000000) # Assign a random seed on creation

	# Optionally create default noise resources for rotation and offsets if not provided.
	if rotation_noise == null:
		rotation_noise = FastNoiseLite.new()
		rotation_noise.seed = noise.seed + 1 # Offset seed from main noise
	if x_offset_noise == null:
		x_offset_noise = FastNoiseLite.new()
		x_offset_noise.seed = noise.seed + 2
	if y_offset_noise == null:
		y_offset_noise = FastNoiseLite.new()
		y_offset_noise.seed = noise.seed + 3

## Adds a specified amount of trauma to the camera shake.
## Trauma is clamped between 0.0 and 1.0.
func add_trauma(amount: float):
	_trauma = min(_trauma + amount, 1.0)
	_is_shaking = true # Ensure shaking starts or continues

## Stops all camera shake immediately.
func stop_shake():
	_trauma = 0.0
	_is_shaking = false
	# Immediately reset camera offset and rotation if they are not already at zero.
	offset = Vector2.ZERO
	rotation = 0.0

func _process(delta):
	if _is_shaking:
		# Decay trauma over time.
		_trauma = max(_trauma - decay * delta, 0.0)
		# Apply the shake effect based on the current trauma level.
		apply_shake_effect(delta)

		if _trauma <= 0.001: # Use a small epsilon to account for float inaccuracies
			_is_shaking = false
			# Smoothly return to the original camera position if shake has fully depleted.
			reset_camera_smoothly(delta)
	else:
		# If not shaking, ensure the camera is at its default position and rotation.
		# This handles cases where stop_shake might not have been called explicitly
		# or if trauma naturally decayed to zero.
		reset_camera_smoothly(delta)

	zoom = Vector2.ONE * SettingsManager.cam_zoom

func apply_shake_effect(delta: float):
	# Calculate the effective shake amount based on trauma and power.
	var shake_amount = pow(_trauma, trauma_power)

	# Advance the noise sampler.
	_noise_sampler_y += 1
	var noise_sample_time = float(_noise_sampler_y) * noise_speed

	# Generate random values for offset and rotation using different noise sources.
	# We use noise_scale to control the complexity of the noise pattern.
	var noise_x_val = noise.get_noise_2d(noise.seed, noise_sample_time * noise_scale)
	var noise_y_val = noise.get_noise_2d(noise.seed + 1, noise_sample_time * noise_scale) # Use different seed for Y
	var noise_rot_val = rotation_noise.get_noise_2d(rotation_noise.seed, noise_sample_time * noise_scale)

	# Apply the calculated shake to the camera's offset and rotation.
	# The shake amount is multiplied by the maximum values and the noise output.
	offset.x = max_offset.x * shake_amount * noise_x_val
	offset.y = max_offset.y * shake_amount * noise_y_val
	rotation = max_roll * shake_amount * noise_rot_val

func reset_camera_smoothly(delta: float):
	# Lerp the camera offset and rotation back to zero smoothly.
	offset.x = lerp(offset.x, 0.0, reset_lerp_speed * delta)
	offset.y = lerp(offset.y, 0.0, reset_lerp_speed * delta)
	rotation = lerp(rotation, 0.0, reset_lerp_speed * delta)

	# If we're very close to zero, snap to it to prevent floating point inaccuracies.
	if offset.length_squared() < 0.01 and abs(rotation) < 0.001:
		offset = Vector2.ZERO
		rotation = 0.0


func _physics_process(delta: float) -> void:
	position = position.lerp(target_pos, delta * 5.0)   
