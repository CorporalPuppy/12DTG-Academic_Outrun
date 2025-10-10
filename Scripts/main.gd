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
@export var window_wall_scene: PackedScene
@export var plain_wall_scene: PackedScene
# camera works
@export var camera_displacement: float = 8.0
@export var camera_height: float = 7

# Enviroment Assignments
var tiles_to_load = [-2, 0, 2]  # x positions of tiles that should be generated (not neccesailry complete)
var tiles = []  # contains z positions of all tiles

# Run Leaderboard Stats
var coins_collected = 0
var distance_travelled = 0   # 10 000 should be hard limit

# following distance variables
var enemy_following_distance = 1.4  # the current distance of player from chaser - 1.4 (Close), 4 (Not Seen)
var target_following_distance = 1.4  # the target following distance
var finished_initial_transition = false  # initial up view condition

# object instancing variables
var last_player_pos = Vector3.ZERO
var spawn_distance_condition = 10
var spawn_distance = 100  # distance from the player the obstacles are spawned, 30 -> default
var enviroments: Dictionary  # dictionary of enviroments
var current_enviroment = 0  # 0 -> corridors, 1 -> both windows, 2 -> window & plain, 3-> window & classroom

# camera works
var camera_x_position: float = 0.0  # current camera x position
var target_x_position: float = 0.0  # the intended and required x position of camera

# misc
var is_paused = false
var time_elapsed = 0  # in seconds
var game_length = 300  # in seconds

# audio
var music_volume = -80.0
var target_music_volume = 0.0
var pause_music = false

# stop making distance
var end_game = false


func _ready() -> void:
	# set phase timer length
	$"Timers/Phase Timer".wait_time = game_length / 7
	# assign enviroments
	enviroments = {"corridor": [plain_wall_scene, plain_wall_scene],
					"building": [window_wall_scene, window_wall_scene],
					"window&plain": [plain_wall_scene, window_wall_scene],
					"window&open": [null, window_wall_scene],
					"5th": [plain_wall_scene, window_wall_scene],
					"6th": [window_wall_scene, window_wall_scene],
					"7th": [null, null],
					"8th": [window_wall_scene, window_wall_scene],
					"9th": [plain_wall_scene, plain_wall_scene]}

	# load initial tiles
	for i in range(len(tiles_to_load)):
		generate_terrain(0, tiles_to_load[i])
	
	# signals
	Global.disable_current_lane.connect(on_hod_ability_released)
	
	# overrided phase controls
	if Global.current_phase > 1:
		for i in range(Global.current_phase - 1):
			increase_difficulty()
	else:
		Global.current_phase = 1  # sets the current phase to 1

	# UI initial setups
	$UI/gameplayUI.visible = true
	$UI/pauseMenu.visible = false
	$UI/gameOver.visible = false

	instance_enemy(teacher_scene)  #instance the enemy


func _process(delta: float) -> void:
	# handle win condition
	if Input.is_action_just_pressed("ui_accept") and coins_collected > 99:
		$UI/winMenu.visible = true
		is_paused = true
	
	# handle audio volume
	$AudioPlayers/bgMusic.volume_db = music_volume
	music_volume = lerp(music_volume, target_music_volume, 1*delta)
	if pause_music:
		target_music_volume = -80.0
	else:
		target_music_volume = 0.0
	
	if target_music_volume < -50 and pause_music:
		$AudioPlayers/bgMusic.stream_paused = true
	else:
		$AudioPlayers/bgMusic.stream_paused = false
	
	# handle camera positions
	camera_x_position = lerp(camera_x_position, target_x_position, 5*delta)
	$Camera3D.position.z = $Player.global_position.z - camera_displacement
	$Camera3D.position.y = camera_height
	$Camera3D.position.x = camera_x_position
	
	# handle pause menu logics
	if Input.is_action_just_pressed("pressed_escape"):
		$UI/pauseMenu.visible = !$UI/pauseMenu.visible
		is_paused = !is_paused
	if is_paused:
		pause_music = true
		$Player.process_mode = Node.PROCESS_MODE_DISABLED
		$"Timers/Phase Timer".paused = true
	else:
		pause_music = false
		$Player.process_mode = Node.PROCESS_MODE_INHERIT
		$"Timers/Phase Timer".paused = false

	# Handle player death by fall
	if $Player.global_position.y < -10 and is_paused == false:
		$GPUParticles3D.global_position = $Player.global_position
		$GPUParticles3D.emitting = true
		
		$UI/gameOver.visible = !$UI/gameOver.visible
		is_paused = true
	
	## Handle Temporary Phase Changes
	#var inputs = ["pressed_1", "pressed_2", "pressed_3", "pressed_4",
				#"pressed_5"]
	#for i in range(len(inputs)):
		#if Input.is_action_just_pressed(inputs[i]):
			#Global.current_phase = i + 1
			#get_tree().reload_current_scene()
	
	# handle spawning
	var current_pos = $Player.global_position
	if abs(current_pos.z - last_player_pos.z) > spawn_distance_condition and not end_game:
		instance_entities()
		last_player_pos = current_pos
	
	# update internal clock
	if not is_paused:
		time_elapsed += delta

	# Keeps the teacher's position the same distance to the player
	for child in get_children():
		if child.is_in_group("Enemies"):
			child.global_position.z = $Player.global_position.z - enemy_following_distance
	
	# update enemy following distance after initial show
	if time_elapsed > 3 and finished_initial_transition == false:
		target_following_distance = 4.0
		$AnimationPlayer.play("move_camera_low")
		finished_initial_transition = true

	# Update Current Run stats leaderboard
	distance_travelled = $Player.global_position.z
	$UI/gameplayUI/distanceTravelled.text = "Score: " + str(round(distance_travelled))
	$UI/gameplayUI/coinsCollected.text = "Coins Collected: " + str(coins_collected)
	$UI/gameplayUI/highestScore.text = "Highest Score: " + str(Global.highest_score)
	$UI/gameplayUI/currentHealth.text = "Health: " + str($Player.health)
	
	delete_old_obstacles()
	if not end_game:
		check_loaded_terrains()
	update_enemy_following_distance(delta)

func update_enemy_following_distance(delta):
	"""
	This function 'interpolates' (slowly inches towards the set value) towards the set following distance
	"""
	var transition_speed  # speed at which the animation will be playing at
	if target_following_distance < enemy_following_distance:
		transition_speed = 20
	else:
		transition_speed = 1
	enemy_following_distance = lerp(enemy_following_distance, target_following_distance, transition_speed * delta)


func check_loaded_terrains():
	"""
	This function generates the terrain depending on the distance relative is also deletes previous terrain in order to save memory
	"""
	var player_pos = get_node("Player").global_position
	var load_distance = 100
	var unload_distance = 10
	# max and min z.position values of the tiles on hand
	var max_num = tiles.max()
	var min_num = tiles.min()
	# check if I should stop
	if max_num > 10000:
		end_game = true
	# generate tiles
	if player_pos.z > max_num - load_distance:
		for i in range(len(tiles_to_load)):
			generate_terrain(max_num + 5, tiles_to_load[i])
	
	# delete tiles
	if min_num < player_pos.z - unload_distance:
		for lane in $Enviroment/tileFloors.get_children():
			for tile in lane.get_children():
				if tile.global_position.z == min_num:
					tiles.erase(tile.global_position.z)
					tile.queue_free()
		for wall in $Enviroment/walls.get_children():
			if wall.global_position.z == min_num:
				wall.queue_free()


func generate_terrain(z_position, x_position):
	"""
	Generates all the terrain required for an amount (5 meters)
	"""
	# generate tiles
	var generated_tile = floor_scene.instantiate()
	if x_position < 0:
		$Enviroment/tileFloors/leftLane.add_child(generated_tile)
	elif x_position > 0:
		$Enviroment/tileFloors/rightLane.add_child(generated_tile)
	else:
		$Enviroment/tileFloors/middleLane.add_child(generated_tile)
	generated_tile.global_position.x = x_position
	generated_tile.global_position.z = z_position
	tiles.append(generated_tile.global_position.z)  # update local list

	# generate walls
	var wall_pos = [2.85, -2.85]
	var env_keys = enviroments.keys()
	var gen_instruct = enviroments[env_keys[current_enviroment]]
	for i in range(len(gen_instruct)):
		if gen_instruct[i]:
			var generate_wall = gen_instruct[i].instantiate()
			$Enviroment/walls.add_child(generate_wall)
			generate_wall.global_position.x = wall_pos[i]
			generate_wall.global_position.z = z_position


func delete_old_obstacles():
	"""
	Deletes past obstacles to save performance and memory relative to the player's position
	"""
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
	"""
	function that icnreases difficulty by one degree
	"""
	# increasing by 50%
	#$Player.speed += 10  # defaults to 4
	# 29 max speed for avg. ppl
	# 4 phases
	
	print(Global.current_phase)
	print(time_elapsed)
	current_enviroment += 1
	Global.current_phase += 1
	$Player.target_speed += 20.0   # default 5


func on_obstacle_collision() -> void:
	"""
	Handles what happens on a collision with an obstacle
	"""
	$Player.health -= 1
	if $Player.health > 0:  # runs if user has more health
		$AudioPlayers/damagedEffect.play()
		target_following_distance = 1.4
		$AnimationPlayer.play("move_camera_high", -1, 5)
	else:  # runs if user is finished or game over
		$AudioPlayers/deathEffect.play()
		# update highest score
		if distance_travelled > Global.highest_score:
			Global.highest_score = distance_travelled
		$GPUParticles3D.global_position = $Player.global_position
		$GPUParticles3D.emitting = true
		
		$UI/gameOver.visible = !$UI/gameOver.visible
		is_paused = true


func _on_player_coin_collected() -> void:
	"""
	connceted to the player's collider
	"""
	coins_collected += 1
	$AudioPlayers/coinEffect.play()


func instance_enemy(cur_enemy):
	"""
	Spawns the set enemy in the parameter
	"""
	var initial_height_spawn = 3
	var enemy = cur_enemy.instantiate()
	var player_pos = $Player.global_position

	add_child(enemy)
	enemy.global_position = Vector3(player_pos.x , initial_height_spawn, (player_pos.z - enemy_following_distance))


func instance_preloaded_entites():
	var meshes = [box_scene, desk_scene, student_scene, coin_scene]
	var prefab1_meshes = [0, 0, null]
	var prefab2_meshes = [null, 0, 0]
	
	var current_prefab = prefab2_meshes
	var tile_pos = tiles_to_load.duplicate(true)
	tile_pos.reverse()

	for i in range(len(current_prefab)):
		if current_prefab[i] == null:
			pass
		else:
			var new_mesh = meshes[current_prefab[i]].instantiate()
			$Obstacles.add_child(new_mesh)
			new_mesh.global_position = Vector3(tile_pos[i], 0.8, $Player.global_position.z + spawn_distance)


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


func _on_player_pressed_left(new_position: float) -> void:
	target_x_position = new_position


func _on_player_pressed_right(new_position: float) -> void:
	target_x_position = new_position


# BUTTON ACTIONS
func _on_play_button_pressed() -> void:
	$AudioPlayers/buttonPressed.play()
	$UI/gameplayUI.visible = true
	$UI/pauseMenu.visible = false
	is_paused = false


func _on_pause_button_pressed() -> void:
	$AudioPlayers/buttonPressed.play()
	$UI/gameplayUI.visible = false
	$UI/pauseMenu.visible = true
	is_paused = true
	

func _on_restart_button_pressed() -> void:
	$AudioPlayers/buttonPressed.play()
	Global.current_phase = 0
	get_tree().reload_current_scene()


func _on_menu_button_pressed() -> void:
	$AudioPlayers/buttonPressed.play()
	get_tree().change_scene_to_file("res://Scenes/mainMenu.tscn")


func on_mouse_entered_and_exited() -> void:
	$AudioPlayers/buttonHovering.play()
