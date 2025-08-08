extends Node3D

# Obstacles Scenes
@export var student_scene: PackedScene
@export var box_scene: PackedScene

# Collectibles Scenes
@export var coin_scene: PackedScene

# Enemies
@export var hod_scene: PackedScene
@export var teacher_scene: PackedScene

# Enviroment Assignments
var lanes

# Run Leaderboard Stats
var coins_collected = 0
var distance_travelled = 0

var spawn_distance = 30  # distance from the player the obstacles are spawned
var teacher_displacement = 1.4  # distance of player from chaser

var time_elapsed = 0

var current_enemy  # contains the root node of the chaser 

var last_player_pos = Vector3.ZERO

var spawn_distance_conition = 5


func _ready() -> void:
	Global.hit.connect(on_enemy_shoot)
	lanes = [$Enviroment/leftLane, $Enviroment/centerLane, $Enviroment/rightLane]
	if Global.current_phase > 1:
		for i in range(Global.current_phase - 1):
			increase_difficulty()
	else:
		Global.current_phase = 1  # sets the current phase to 1
	instance_enemy(hod_scene)  #instance the enemy


func _process(delta: float) -> void:
	# Handle player death by fall
	if $Player.global_position.y < -10:
		get_tree().reload_current_scene()
	
	# Handle Temporary Phase Changes
	var inputs = ["pressed_1", "pressed_2", "pressed_3", "pressed_4",
				"pressed_5"]
	for i in range(len(inputs)):
		if Input.is_action_just_pressed(inputs[i]):
			Global.current_phase = i + 1
			get_tree().reload_current_scene()
	
	# handle spawning
	var current_pos = $Player.global_position
	if abs(current_pos.z - last_player_pos.z) > spawn_distance_conition:
		instance_obstacles()
		last_player_pos = current_pos
	
	# update internal clock
	time_elapsed += delta

	# Keeps the teacher's position the same distance to the player
	current_enemy.global_position.z = $Player.global_position.z + teacher_displacement
	current_enemy.global_position.x = $Player.global_position.x
	# Move enviroment alongside player
	for lane in $Enviroment.get_children():
		lane.position.z = $Player.global_position.z
	# Fix camera to center lane
	$Player/Camera3D.global_position.x = 0
	
	# Update Current Run stats leaderboard
	distance_travelled = $Player.global_position.z * -1
	$UI/DistanceTravelled.text = str(round(distance_travelled))
	$UI/CoinsCollected.text = str(coins_collected)
	$UI/HighestScore.text = str(Global.highest_score)


func toggle_lane_collision(lane):
	var lanes_mesh = lane.get_child(0)
	if lanes_mesh.disabled:
		lanes_mesh.disabled = false
	else:
		lanes_mesh.disabled = true


func flicker_lane(lane, color):
	var flicker_length = 0.25
	
	for global_lane in lanes:
		if global_lane != lane:
			set_lane_color(global_lane, Color.WHITE)
			
	for i in range(3):
		set_lane_color(lane, color)
		await get_tree().create_timer(flicker_length).timeout
		set_lane_color(lane, Color.WHITE)
		await get_tree().create_timer(flicker_length).timeout
	
	# disable lane
	set_lane_color(lane, color)
	toggle_lane_collision(lane)
	
	await get_tree().create_timer(2).timeout
	toggle_lane_collision(lane)
	
	Global.finished_shooting.emit()
	


func on_enemy_shoot():
	print('shooting')
	for child in get_children():
		if child.is_in_group("Enemies"):
			if child.global_position.x < 0:
				flicker_lane($Enviroment/leftLane, Color.RED)
			elif child.global_position.x > 0:
				flicker_lane($Enviroment/rightLane, Color.RED)
			else:
				flicker_lane($Enviroment/centerLane, Color.RED)


func set_lane_color(lane, color):
	"""
	This function will set the surface material color of the lane given
	lane: the root node of the lane (staticbody)
	color: the color we will set it at 
	"""
	var material = lane.get_child(1).get_active_material(0)
	material = material.duplicate()
	material.albedo_color = color
	lane.get_child(1).set_surface_override_material(0, material)


func increase_difficulty():
	# increasing by 50%
	$Player.speed += 3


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
		
		var coin_lane_assignment = lanes.pick_random()
		var lane_assignment = lanes.pick_random()
		
		while lane_assignment == coin_lane_assignment:
			lane_assignment = lanes.pick_random()
		
		#obstacles possiotinig
		new_obstacle.position.x = lane_assignment.position.x
		new_obstacle.position.y = standard_height_position
		new_obstacle.position.z = ($Player.position.z - spawn_distance)

		coin.position = Vector3(coin_lane_assignment.position.x, standard_height_position, ($Player.position.z - spawn_distance))
		$Obstacles.add_child(new_obstacle)
		$Obstacles.add_child(coin)
	else:
		var lane_assignment = lanes.pick_random()
	
		#obstacles possiotinig
		new_obstacle.position.x = lane_assignment.position.x
		new_obstacle.position.y = standard_height_position
		new_obstacle.position.z = ($Player.position.z - spawn_distance)
		
		$Obstacles.add_child(new_obstacle)


func _on_phase_timer_timeout() -> void:
	increase_difficulty()
