extends SubViewportContainer

var turn : Vector2
var vel_len : float

@onready var body: Node3D = $SubViewport/mixamo_base
@onready var at: AnimationTree = $SubViewport/mixamo_base/AnimationTree
@onready var sm: AnimationNodeStateMachinePlayback = at.get("parameters/playback")
@onready var bt: AnimationNodeBlendTree = at.tree_root.get_node("BlendTree") as AnimationNodeBlendTree

@onready var bt_str = "parameters/BlendTree/"

var target_i2a = 0.0
var target_i2d = 0.0

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	body.rotation.y = lerp_angle(body.rotation.y, atan2(turn.x,turn.y),delta*5.0)
	at.set(bt_str+"RunWalkIdle/blend_position", 
		lerp(at.get(bt_str+"RunWalkIdle/blend_position"), vel_len, delta*10.0)
	)
	
	at.set(bt_str+"Idle2Attack/blend_amount",
		lerp(at.get(bt_str+"Idle2Attack/blend_amount"), target_i2a, delta*10.0)
	)
	
	at.set(bt_str+"Idle2Death/blend_amount",
		lerp(at.get(bt_str+"Idle2Death/blend_amount"), target_i2d, delta*10.0)
	)

func start_attack():
	target_i2a = 1.0
	at.set(bt_str+"AttackSeek/seek_request", 0.0)
	await get_tree().create_timer(0.75).timeout
	target_i2a = 0.0

func start_die():
	target_i2d = 1.0
	at.set(bt_str+"DieTimeSeek/seek_request", 0.0)
	await get_tree().create_timer(5.0).timeout
	target_i2d = 0.0
