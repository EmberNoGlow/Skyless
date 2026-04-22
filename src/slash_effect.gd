extends ColorRect

var mat : ShaderMaterial = self.material
var target_anim = 0.0
var current_anim = 0.0
@export var speed = 5.0
@export var dur = 0.1

func slash():
	await get_tree().create_timer(dur).timeout
	current_anim = 0.0
	target_anim = 1.0

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	current_anim = lerp(current_anim,target_anim,delta*speed)
	mat.set_shader_parameter("animation_progress", current_anim)
