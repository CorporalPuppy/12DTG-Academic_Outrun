extends Node3D

@export var student_scene: PackedScene

var time_elapsed = 0.0
var interlude = 2
var lanes = [
	$"Enviroment/Center Lane",
	$"Enviroment/Left Lane",
	$"Enviroment/Right Lane"
]


func _ready() -> void:
	instance_random_obstacle()
	start_spawning()

func _process(delta: float) -> void:
	time_elapsed += delta
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func start_spawning():
	print('start')
	instance_random_obstacle()
	await get_tree().create_timer(interlude).timeout
	start_spawning()


func instance_random_obstacle():
	var new_obstacle = student_scene.instantiate()
	var lane_assignment = [$"Enviroment/Left Lane", $"Enviroment/Center Lane", $"Enviroment/Right Lane"].pick_random()
	new_obstacle.position.x = lane_assignment.position.x
	new_obstacle.position.y = 0.8
	new_obstacle.position.z = ($Player.position.z - 5)

	print(new_obstacle.position)
	$Obstacles.add_child(new_obstacle)
