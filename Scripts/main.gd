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
var tiles_to_load = [-2, 0, 2]
var tiles = []

# Run Leaderboard Stats
var coins_collected = 0
var distance_travelled = 0

var spawn_distance = 30  # distance from the player the obstacles are spawned
var teacher_displacement = 1.4  # distance of player from chaser

var time_elapsed = 0

var last_player_pos = Vector3.ZERO

var spawn_distance_conition = 5


func _ready() -> void:
	for i in range(len(tiles_to_load)):
		generate_terrain(0, tiles_to_load[i])
	
	Global.disable_current_lane.connect(on_hod_ability)
	
	if Global.current_phase > 1:
		for i in range(Global.current_phase - 1):
			increase_difficulty()
	else:
		Global.current_phase = 1  # sets the current phase to 1
	
	$UI/gameplayUI.visible = true
	$UI/pauseMenu.visible = false
	instance_enemy(teacher_scene)  #instance the enemy


func _process(delta: float) -> void:
	check_loaded_terrains()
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
	for child in get_children():
		if child.is_in_group("Enemies"):
			child.global_position.z = $Player.global_position.z - teacher_displacement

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


func check_loaded_terrains():
	var player_pos = get_node("Player").global_position
	var load_distance = 5
	var unload_distance = 5

	var max_num = tiles.max()
	var min_num = tiles.min()

	# generate tiles
	if player_pos.z > max_num - load_distance:
		for i in range(len(tiles_to_load)):
			generate_terrain(max_num + 1, tiles_to_load[i])
	
	# delete tiles
	if min_num < player_pos.z - unload_distance:
		for lane in $Enviroment.get_children():
			for tile in lane.get_children():
				if tile.global_position.z == min_num:
					tiles.erase(tile.global_position.z)
					tile.queue_free()


func generate_terrain(z_position, x_position):
	var generated_tile = floor_scene.instantiate()
	if x_position < 0:
		$Enviroment/leftLane.add_child(generated_tile)
	elif x_position > 0:
		$Enviroment/rightLane.add_child(generated_tile)
	else:
		$Enviroment/middleLane.add_child(generated_tile)
	generated_tile.global_position.x = x_position
	generated_tile.global_position.z = z_position
	tiles.append(generated_tile.global_position.z)


func show_pause_menu():
	pass


func delete_old_obstacles():
	for obstacle in $Obstacles.get_children():
		if obstacle.global_position.z > $Player.global_position.z + 10:
			obstacle.queue_free()


func toggle_tile_collider(tile):
	if tile:
		for mesh in tile.get_children():
			if mesh is MeshInstance3D:
				if mesh.disabled:
					mesh.disabled = false
				else:
					mesh.disabled = true


func flicker_tile(target_tile):
	var flicker_length = 0.25
	var duration = 2
	
	# turns everything else to white
	for tile in $Enviroment.get_children():
		if target_tile && tile:
			print(tile.global_position.x)
			print(target_tile.global_position.x)
			if tile.global_position.x != target_tile.global_position.x:  # meaning not the lane
				toggle_tile_color(tile, false)
			# create flicker effect
			else:
				for i in range(3):
					toggle_tile_color(tile, true)
					await get_tree().create_timer(flicker_length).timeout
					toggle_tile_color(tile, false)
					await get_tree().create_timer(flicker_length).timeout
		
	# disable lane
	toggle_tile_color(target_tile, true)
	toggle_tile_collider(target_tile)
	
	await get_tree().create_timer(duration).timeout
	toggle_tile_collider(target_tile)
	toggle_tile_color(target_tile, false)
	
	Global.finished_shooting.emit()


func on_hod_ability():
	# find enemy node under main tree
	for child in get_children():
		if child.is_in_group("Enemies"):
			if child.global_position.x < 0:
				for tile in $Enviroment.get_children():
					if tile.global_position.x < 0:
						flicker_tile(tile)


			elif child.global_position.x > 0:
				for tile in $Enviroment.get_children():
					if tile.global_position.x > 0:
						flicker_tile(tile)


			else:
				for tile in $Enviroment.get_children():
					if tile.global_position.x == 0:
						flicker_tile(tile)


func toggle_tile_color(tile, turn_red):
	"""
	This function will set the surface material color of the lane given
	lane: the root node of the lane (staticbody)
	color: the color we will set it at 
	"""
	if tile:
		if turn_red:  # meaning turn red
			tile.get_child(0).visible = true
			tile.get_child(1).visible = false
		else:
			tile.get_child(0).visible = false
			tile.get_child(1).visible = true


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
	var player_pos = $Player.global_position
	add_child(enemy)
	enemy.global_position = Vector3(player_pos.x , 5, (player_pos.z - teacher_displacement))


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
	var max_row_capacity = 3
	
	# Spawn based on chances
	var local_entities = []
	if obstacle_chances == 1 and len(local_entities) < max_row_capacity:
		var desk_chances = rng.randi_range(1, 2)
		if desk_chances == 1:
			var new_desk = desk_scene.instantiate()
			$Obstacles.add_child(new_desk)
			local_entities.append(new_desk)
		else:
			var new_obstacle = [student_scene, box_scene].pick_random().instantiate()
			$Obstacles.add_child(new_obstacle)
			local_entities.append(new_obstacle)

	if coin_chances == 1 and len(local_entities) < max_row_capacity:
		var new_coin = coin_scene.instantiate()
		$Collectibles.add_child(new_coin)
		local_entities.append(new_coin)

	if dragon_ball_chances == 1 and len(local_entities) < max_row_capacity:
			var new_dragon_ball = dragon_ball_scene.instantiate()
			$Collectibles.add_child(new_dragon_ball)
			local_entities.append(new_dragon_ball)


	# Set lanes to each available lane
	var available_lanes = Global.global_tile_positions.duplicate(true)
	var lane_assignments = []
	for i in range(len(local_entities)):
		var assigned = available_lanes.pick_random()
		lane_assignments.append(assigned)
		available_lanes.erase(assigned)

	# Set the entities position to the lanes assigned
	for i in range(len(local_entities)):
		local_entities[i].global_position = Vector3(lane_assignments[i], standard_height_position, $Player.global_position.z + spawn_distance)


func _on_phase_timer_timeout() -> void:
	increase_difficulty()
