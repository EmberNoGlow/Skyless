extends Node2D

@onready var mat = $Water.material as ShaderMaterial

@onready var lab_maxscoreper: Label = $maxscoreper
@onready var lab_timeper: Label = $timeper
@onready var lab_maxscoregame: Label = $maxscoregame
@onready var lab_timegame: Label = $timegame
@onready var lab_killsrun: Label = $killsrun
@onready var lab_killsgame: Label = $killsgame

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mat.set_shader_parameter("hdri_intensity", 0.0)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	mat.set_shader_parameter("hdri_intensity", lerp(mat.get_shader_parameter("hdri_intensity"), 1.0, delta) )
	State.maxscoregame = max(State.maxscoregame, State.maxscoreper)
	lab_maxscoreper.text = "Maximum score per run: " + str(State.maxscoreper) + " souls"
	lab_maxscoregame.text = "Maximum score per game: " + str(State.maxscoregame) + " souls"
	lab_timeper.text = "Time per run: " + str(round(State.timeper)) + " sec."
	lab_timegame.text = "Time in game: " + str(round(State.timegame)) + " sec."
	lab_killsrun.text = "Enemies killed during the run: " + str(State.enemies_deaded) 
	lab_killsgame.text = "Enemies killed during the Game: " + str(State.enemies_deaded_max) 
