extends Node

var settings = ConfigFile.new()
var settings_file_path = "user://settings.cfg" # Use "user://" for persistent storage

var cam_zoom: float = 0.8 # Example: a default volume setting

func _ready():
	# Load settings when the game starts
	load_settings()

# Saves the current settings to the file
func save_settings():
	settings.set_value("graphics", "camera_zoom", cam_zoom)
	settings.save(settings_file_path)
	print("Settings saved to: ", settings_file_path)

# Loads settings from the file
func load_settings():
	var error = settings.load(settings_file_path)
	if error != OK:
		print("Error loading settings: ", error)
		# If the file doesn't exist or there's an error, we'll use defaults
		cam_zoom = 1.0 # Set default value if file is not found
		return

	# Retrieve values, providing a default if the key doesn't exist
	cam_zoom = settings.get_value("graphics", "camera_zoom", 1.0)
	print("Settings loaded.")

# Connect to the window closing signal to save settings automatically
func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_settings()
		# Optional: Quit the game after saving
		get_tree().quit()
