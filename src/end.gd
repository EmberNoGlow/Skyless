extends Control

@onready var color_rect: ColorRect = $ColorRect
@onready var end_label: Label = $End
@onready var thanks_label: Label = $Thanks
@onready var about_labels: Array[Label] = [
	$About,
	$About2,
	$About3,
	$About4,
	$About5,
	$bye
]

var transition_duration: float = 0.5 # Duration of each label's fade-in

func _ready() -> void:
	# Hide all labels initially (if not done in Inspector)
	end_label.hide()
	thanks_label.hide()
	for label in about_labels:
		label.hide()

	# Initial fade-in of the ColorRect
	var color_tw = create_tween()
	color_tw.tween_property(color_rect, "color", Color.BLACK, 1.0)
	await color_tw.finished

	# Now, start transitioning in the labels one by one
	await show_label_with_fade(end_label)
	await show_label_with_fade(thanks_label)

	# Transition in the 'About' labels sequentially
	for label in about_labels:
		await show_label_with_fade(label)
		await get_tree().create_timer(0.2).timeout # Small delay between 'About' labels

	await get_tree().create_timer(5.5).timeout
	get_tree().change_scene_to_file("res://src/start_room.tscn")


# Helper function to fade in a label
func show_label_with_fade(label: Label):
	label.show() # Make the label visible but transparent
	label.modulate.a = 0.0 # Start fully transparent

	var fade_tween = create_tween()
	fade_tween.tween_property(label, "modulate:a", 1.0, transition_duration)
	await fade_tween.finished
	await get_tree().create_timer(2.0).timeout
	var fade_tween2 = create_tween()
	fade_tween2.tween_property(label, "modulate:a", 0.0, transition_duration)
	return true
