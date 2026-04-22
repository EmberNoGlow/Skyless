extends Control

@onready var camera_zoom_slider = %CameraZoom
var can_change_settings = false

var menu_active = false

func _ready() -> void:
	self.visible = menu_active
	SettingsManager.load_settings()

	camera_zoom_slider.min_value = 0.05
	camera_zoom_slider.max_value = 4.0
	camera_zoom_slider.step = 0.05

	camera_zoom_slider.value = SettingsManager.cam_zoom
	%cz_val.text = str(camera_zoom_slider.value)
	
	await get_tree().create_timer(0.1).timeout
	can_change_settings = true


func _on_camera_zoom_value_changed(value: float) -> void:
	if !can_change_settings:return
	%cz_val.text = str(value)
	SettingsManager.cam_zoom = value


func _on_apply_pressed() -> void:
	SettingsManager.save_settings()

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("esc"):
		menu_active = !menu_active
		get_tree().paused = menu_active
		self.visible = menu_active
