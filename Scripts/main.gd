extends Node3D

@export var student_scene: PackedScene
@export var box_scene: PackedScene

@export var coin: PackedScene

var time_elapsed = 0.0
var spawn_interval = 0.25

var coins_collected = 0


func _ready() -> void:
	start_spawning()
	

func _process(delta: float) -> void:
	$Control/Label.text = str(round($Player.global_position.z * -1))
	$Control/Label2.text = str(coins_collected)
	time_elapsed += delta
	
	# Move ground alongside player
	for lane in $Enviroment.get_children():
		lane.position.z = $Player.position.z
	
	$Player/Camera3D.global_position.x = 0
	


func start_spawning():
	instance_random_obstacle()
	await get_tree().create_timer(spawn_interval).timeout
	start_spawning()


func instance_random_obstacle():
	var new_obstacle = [student_scene, box_scene].pick_random().instantiate()
	var rng = RandomNumberGenerator.new()
	var random_number = rng.randi_range(1, 2)
	if random_number == 1:
		var coin = coin.instantiate()
		
		var coin_lane_assignment = [$"Enviroment/Left Lane", $"Enviroment/Center Lane", $"Enviroment/Right Lane"].pick_random()
		var lane_assignment = [$"Enviroment/Left Lane", $"Enviroment/Center Lane", $"Enviroment/Right Lane"].pick_random()
		
		while lane_assignment == coin_lane_assignment:
			lane_assignment = [$"Enviroment/Left Lane", $"Enviroment/Center Lane", $"Enviroment/Right Lane"].pick_random()
		
		#obstacles possiotinig
		new_obstacle.position.x = lane_assignment.position.x
		new_obstacle.position.y = 0.8
		new_obstacle.position.z = ($Player.position.z - 20)
		
		coin.position = Vector3(coin_lane_assignment.position.x, 0.8, ($Player.position.z - 20))
		$Obstacles.add_child(new_obstacle)
		$Obstacles.add_child(coin)
	else:
		var lane_assignment = [$"Enviroment/Left Lane", $"Enviroment/Center Lane", $"Enviroment/Right Lane"].pick_random()
	
		#obstacles possiotinig
		new_obstacle.position.x = lane_assignment.position.x
		new_obstacle.position.y = 0.8
		new_obstacle.position.z = ($Player.position.z - 20)
		
		$Obstacles.add_child(new_obstacle)
	
	
func reset_run():
	$teacher.global_position = Vector3(0, 0.8, 1.407)
	$Player.global_position = Vector3(0, 0.8 ,0)  # Reset player position back to start
	
	for obstacle in $Obstacles.get_children():  # delete all obstacles in the map
		obstacle.queue_free()
		
	for lane in $Enviroment.get_children():  # reset the lane's z position to 0
		lane.position.z = 0
	
	coins_collected = 0

	
func _on_player_hit() -> void:
	reset_run()


func _on_player_coin_collected() -> void:
	coins_collected += 1
