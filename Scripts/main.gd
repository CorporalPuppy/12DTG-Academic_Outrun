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
var tiles_to_load = [-2, 0, 2]  # x positions of tiles that should be generated (not neccesailry complete)
var tiles = []  # contains z positions of all tiles

# Run Leaderboard Stats
var coins_collected = 0
var distance_travelled = 0

var spawn_distance = 30  # distance from the player the obstacles are spawned
var enemy_following_distance = 1.4  # distance of player from chaser - 1.4 (Close), 4 (Not Seen)

var time_elapsed = 0

var last_player_pos = Vector3.ZERO

var spawn_distance_conition = 5

func _ready() -> void:
	# set camera position
	$Player/Camera3D.position = Vector3(0, 7, -8)
	$Player/Camera3D.rotation = Vector3(-29,-180,0)
	
	print($Player/Camera3D.position)
	print($Player/Camera3D.rotation)
	# load initial tiles
	for i in range(len(tiles_to_load)):
		generate_terrain(0, tiles_to_load[i])
	
	Global.disable_current_lane.connect(on_hod_ability_released)
	
	if Global.current_phase > 1:
		for i in range(Global.current_phase - 1):
			increase_difficulty()
	else:
		Global.current_phase = 1  # sets the current phase to 1
	
	$UI/gameplayUI.visible = true
	$UI/pauseMenu.visible = false
	instance_enemy(teacher_scene)  #instance the enemy


func _process(delta: float) -> void:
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
			child.global_position.z = $Player.global_position.z - enemy_following_distance
	
	# update enemy following distance after initial show
	if time_elapsed > 3 and ($Player.global_position.z - get_child(-1).global_position.z) < 4:
		enemy_following_distance += 5 * delta
	else:
		$Player/Camera3D.position = Vector3(0, 3.5, -5.5)
		$Player/Camera3D.rotation = Vector3(-14,-180,0)

	# Fix camera to center lane
	$Player/Camera3D.global_position.x = 0
	
	# Update Current Run stats leaderboard
	distance_travelled = $Player.global_position.z * -1
	$UI/gameplayUI/DistanceTravelled.text = str(round(distance_travelled))
	$UI/gameplayUI/CoinsCollected.text = str(coins_collected)
	$UI/gameplayUI/HighestScore.text = str(Global.highest_score)
	
	delete_old_obstacles()
	check_loaded_terrains()


func check_loaded_terrains():
	var player_pos = get_node("Player").global_position
	var load_distance = 100
	var unload_distance = 10

	var max_num = tiles.max()
	var min_num = tiles.min()

	# generate tiles
	if player_pos.z > max_num - load_distance:
		for i in range(len(tiles_to_load)):
			generate_terrain(max_num + 5, tiles_to_load[i])
	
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
	var unload_distance = 5
	for obstacle in $Obstacles.get_children():
		if obstacle.global_position.z < $Player.global_position.z - unload_distance:
			obstacle.queue_free()


func toggle_tile_collider(tile):
	if tile:
		for mesh in tile.get_children():
			if mesh is MeshInstance3D:
				if mesh.disabled:
					mesh.disabled = false
				else:
					mesh.disabled = true


func indicate_hod_ability(x_value_tiles):
	#if x_value_tiles > 0:  # on the left
		#for tile in $Enviroment/leftLane.get_children():
			#if tile:
				#if tile.global_position.z < $Player.global_position.z and tile.global_position.z :
					#if tile:
						#tile.flicker(1)
						#await get_tree().create_timer(0.5).timeout
	#elif x_value_tiles < 0:
		#for tile in $Enviroment/rightLane.get_children():
			#if tile:
				#tile.flicker(1)
				#await get_tree().create_timer(0.5).timeout
	#else:
		#for tile in $Enviroment/middleLane.get_children():
			#if tile:
				#tile.flicker(1)
				#await get_tree().create_timer(0.5).timeout
	
	Global.finished_hod_ability.emit()


func on_hod_ability_released():
	var show_red_color = Color(255,0,0,255)
	var hide_red_color = Color(255,0,0,0)
	# find enemy node under main tree
	for child in get_children():
		if child.is_in_group("Enemies"):
			if child.global_position.x < 0:  # on the left
				$UI/hodIndication/leftScreen.color = show_red_color
				indicate_hod_ability(Global.global_tile_positions[0])
			elif child.global_position.x > 0:  # on the right
				$UI/hodIndication/rightScreen.color = show_red_color
				indicate_hod_ability(Global.global_tile_positions[2])
			else:  # at the middle
				$UI/hodIndication/middleScreen.color = show_red_color
				indicate_hod_ability(Global.global_tile_positions[1])


func increase_difficulty():
	# increasing by 50%
	$Player.speed += 4


func on_obstacle_collision() -> void:
	# clear immediate area around the player
	for obstacle in $Obstacles.get_children():
		obstacle.queue_free()
	for collectible in $Collectibles.get_children():
		collectible.queue_free()
	
	## old system
	## update highest score
	#if distance_travelled > Global.highest_score:
		#Global.highest_score = distance_travelled
	#
	#get_tree().reload_current_scene()


func _on_player_coin_collected() -> void:
	coins_collected += 1


func instance_enemy(cur_enemy):
	var initial_height_spawn = 10
	var enemy = cur_enemy.instantiate()
	var player_pos = $Player.global_position

	add_child(enemy)
	enemy.global_position = Vector3(player_pos.x , initial_height_spawn, (player_pos.z - enemy_following_distance))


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
	var max_row_capacity = len(tiles_to_load)
	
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
	var available_lanes = tiles_to_load.duplicate(true)
	available_lanes.shuffle()
	for i in range(len(local_entities)):
		local_entities[i].global_position = Vector3(available_lanes[i], standard_height_position, $Player.global_position.z + spawn_distance)


func _on_phase_timer_timeout() -> void:
	increase_difficulty()
