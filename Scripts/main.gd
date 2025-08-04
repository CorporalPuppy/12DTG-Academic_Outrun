extends Node3D

# Obstacles Scenes
@export var student_scene: PackedScene
@export var box_scene: PackedScene

# Collectibles Scenes
@export var coin_scene: PackedScene

# Enemies
@export var hod_scene: PackedScene
@export var teacher_scene: PackedScene

# Run Leaderboard Stats
var coins_collected = 0
var distance_travelled = 0

var spawn_interval = 0.75
var spawn_distance = 30

var phase_interval = 5

var teacher_displacement = 1.4

var time_elapsed = 0

var current_enemy

var last_player_pos = Vector3.ZERO


func _ready() -> void:
	$"Timers/Phase Timer".wait_time = phase_interval
	
	Global.current_phase = 1  # sets the current phase to 1
	instance_enemy(hod_scene)  #instance the enemy

var ran = false

func _process(delta: float) -> void:
	# handle spawning
	var current_pos = $Player.global_position
	if abs(current_pos.z - last_player_pos.z) > 10 and ran == false:
		ran = true
		increase_difficulty()
		print(last_player_pos)
		last_player_pos = current_pos
	
	# update internal clock
	time_elapsed += delta
	
	# Handles increase in difficulty
	#Engine.time_scale = 1 + (distance_travelled/600)
	
	# Keeps the teacher's position the same distance to the player
	current_enemy.global_position.z = $Player.global_position.z + teacher_displacement
	# Move enviroment alongside player
	for lane in $Enviroment.get_children():
		lane.position.z = $Player.global_position.z
	# Fix camera to center lane
	$Player/Camera3D.global_position.x = 0
	
	# Update Current Run stats leaderboard
	distance_travelled = $Player.global_position.z * -1
	$UI/Label.text = str(round(distance_travelled))
	$UI/Label2.text = str(coins_collected)
	$UI/Label3.text = str(Global.highest_score)


	
func increase_difficulty():
	# increasing by 50%
	print('dificulty increased')
	$Player.speed += ($Player.speed)


func _on_player_hit() -> void:
	if distance_travelled > Global.highest_score:
		Global.highest_score = distance_travelled
	get_tree().reload_current_scene()


func _on_player_coin_collected() -> void:
	coins_collected += 1


func instance_enemy(cur_enemy):
	var enemy = cur_enemy.instantiate()
	var player_node = get_node("Player").global_position
	
	enemy.global_position = Vector3(player_node.x, 5, (player_node.z + teacher_displacement))

	add_child(enemy)
	current_enemy = enemy


func instance_obstacles():
	# Instance obstacles
	var new_obstacle = [student_scene, box_scene].pick_random().instantiate()
	var rng = RandomNumberGenerator.new()
	var random_number = rng.randi_range(1, 2)
	
	var standard_height_position = 0.8
	
	if random_number == 1:
		var coin = coin_scene.instantiate()
		
		var coin_lane_assignment = [$"Enviroment/Left Lane", $"Enviroment/Center Lane", $"Enviroment/Right Lane"].pick_random()
		var lane_assignment = [$"Enviroment/Left Lane", $"Enviroment/Center Lane", $"Enviroment/Right Lane"].pick_random()
		
		while lane_assignment == coin_lane_assignment:
			lane_assignment = [$"Enviroment/Left Lane", $"Enviroment/Center Lane", $"Enviroment/Right Lane"].pick_random()
		
		#obstacles possiotinig
		new_obstacle.position.x = lane_assignment.position.x
		new_obstacle.position.y = standard_height_position
		new_obstacle.position.z = ($Player.position.z - spawn_distance)

		coin.position = Vector3(coin_lane_assignment.position.x, standard_height_position, ($Player.position.z - spawn_distance))
		$Obstacles.add_child(new_obstacle)
		$Obstacles.add_child(coin)
	else:
		var lane_assignment = [$"Enviroment/Left Lane", $"Enviroment/Center Lane", $"Enviroment/Right Lane"].pick_random()
	
		#obstacles possiotinig
		new_obstacle.position.x = lane_assignment.position.x
		new_obstacle.position.y = standard_height_position
		new_obstacle.position.z = ($Player.position.z - spawn_distance)
		
		$Obstacles.add_child(new_obstacle)


func _on_phase_timer_timeout() -> void:
	increase_difficulty()
