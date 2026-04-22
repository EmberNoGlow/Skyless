extends SubViewportContainer

@onready var meet_area: Area2D = $MeetArea
@onready var col_shape: CollisionShape2D = $MeetArea/CollisionShape2D
@onready var animation_player: AnimationPlayer = $SubViewport/George2/AnimationPlayer

var can_hi = true

func _ready() -> void:
	var shape = col_shape.shape
	shape.radius = self.size.x*2.0
	meet_area.position = ( self.size/2.0 )


func _on_meet_area_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		if can_hi:
			hi()

func hi():
	can_hi = false
	animation_player.play("Hello")
	await animation_player.animation_finished
	animation_player.play("Idle")
	await get_tree().create_timer(6.0).timeout
	can_hi = true
