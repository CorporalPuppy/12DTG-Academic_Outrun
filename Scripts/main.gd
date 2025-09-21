extends Node3D

# Obstacles Scenes
@export var student_scene: PackedScene
@export var box_scene: PackedScene
@export var desk_scene: PackedScene
# Collectibles Scenes
@export var coin_scene: PackedScene
@export var dragon_ball_scene: PackedScene
# Enemies
@export var hod_scene: PackedScene
@export var teacher_scene: PackedScene
# Enviroment
@export var floor_scene: PackedScene

# Enviroment Assignments
var lanes
var tile_position = [-2, 0, 2]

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
	generate_terrain(0)
	
	Global.hit.connect(on_enemy_shoot)
	
	lanes = [$Enviroment/leftLane, $Enviroment/centerLane, $Enviroment/rightLane]
	if Global.current_phase > 1:
		for i in range(Global.current_phase - 1):
			increase_difficulty()
	else:
		Global.current_phase = 1  # sets the current phase to 1
	
	$UI/gameplayUI.visible = true
	$UI/pauseMenu.visible = false
	instance_enemy(teacher_scene)  #instance the enemy


func _process(delta: float) -> void:
	print(len($Enviroment.get_children()))
	check_terrain_load()
	# handle pause menu
	if Input.is_action_just_pressed("pressed_escape"):
		show_pause_menu()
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
		instance_entities()
		last_player_pos = current_pos
		
	# update internal clock
	time_elapsed += delta

	# Keeps the teacher's position the same distance to the player
	if current_enemy:
		current_enemy.global_position.z = $Player.global_position.z + teacher_displacement

	## Move enviroment alongside player
	#for lane in $Enviroment.get_children():
		#lane.position.z = $Player.global_position.z
	# Fix camera to center lane
	$Player/Camera3D.global_position.x = 0
	
	# Update Current Run stats leaderboard
	distance_travelled = $Player.global_position.z * -1
	$UI/gameplayUI/DistanceTravelled.text = str(round(distance_travelled))
	$UI/gameplayUI/CoinsCollected.text = str(coins_collected)
	$UI/gameplayUI/HighestScore.text = str(Global.highest_score)
	delete_old_obstacles()


func check_terrain_load():
	var player_pos = get_node("Player").global_position
	var distance_to_load = 10
	var delete_useless_tiles_distance = 10
	var tiles = $Enviroment.get_children()

	# generate new_tiles
	if player_pos.z < tiles[len(tiles)-1].global_position.z + distance_to_load:
		# generate tile
		generate_terrain((tiles[len(tiles)-1].global_position.z - 1))
	
	# delete old tiles
	tiles = $Enviroment.get_children()
	player_pos = get_node("Player").global_position
	if player_pos.z < tiles[0].global_position.z - delete_useless_tiles_distance:
		tiles = $Enviroment.get_children()
		
		for i in range(0, len(tile_position), 1):
			tiles[i].queue_free()


func generate_terrain(z_position):
	for i in range(len(tile_position)):
		var generated_tile = floor_scene.instantiate()
		$Enviroment.add_child(generated_tile)
		generated_tile.global_position.x = tile_position[i]
		generated_tile.global_position.z = z_position
	

func show_pause_menu():
	pass


func delete_old_obstacles():
	for obstacle in $Obstacles.get_children():
		if obstacle.global_position.z > $Player.global_position.z + 10:
			obstacle.queue_free()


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
	set_lane_color(lane, Color.WHITE)
	
	Global.finished_shooting.emit()


func on_enemy_shoot():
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
	$Player.speed += 4


func _on_player_hit() -> void:
	# update highest score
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


func instance_entities():
	"""
	This function instaces entities into the scene
	"""
	var rng = RandomNumberGenerator.new()
	# create chances for every instances
	var coin_chances = rng.randi_range(1, 3)
	var dragon_ball_chances = rng.randi_range(1, 20)
	var obstacle_chances = rng.randi_range(1, 1)

	var standard_height_position = 0.8
	
	# Spawn based on chances
	var local_entities = []
	if obstacle_chances == 1 and len(local_entities) < 3:
		var desk_chances =rng.randi_range(1, 2)

		if desk_chances == 1:
			var new_desk = desk_scene.instantiate()
			$Obstacles.add_child(new_desk)
			local_entities.append(new_desk)
		else:
			var new_obstacle = [student_scene, box_scene].pick_random().instantiate()
			$Obstacles.add_child(new_obstacle)
			local_entities.append(new_obstacle)

	if coin_chances == 1 and len(local_entities) < 3:
		var new_coin = coin_scene.instantiate()
		$Collectibles.add_child(new_coin)
		local_entities.append(new_coin)

	if dragon_ball_chances == 1 and len(local_entities) < 3:
			var new_dragon_ball = dragon_ball_scene.instantiate()
			$Collectibles.add_child(new_dragon_ball)
			local_entities.append(new_dragon_ball)

	# Set lanes to each available lane
	var available_lanes = tile_position.duplicate(true)
	var lane_assignments = []
	for i in range(len(local_entities)):
		var assigned = available_lanes.pick_random()
		lane_assignments.append(assigned)
		available_lanes.erase(assigned)

	# Set the entities position to the lanes assigned
	for i in range(len(local_entities)):
		local_entities[i].global_position = Vector3(lane_assignments[i], standard_height_position, $Player.global_position.z - spawn_distance)


func _on_phase_timer_timeout() -> void:
	increase_difficulty()
