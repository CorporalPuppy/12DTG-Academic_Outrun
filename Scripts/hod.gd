extends CharacterBody3D

@export var marker_scene : PackedScene

var speed = 9
var goal_direction = 0

var current_player_lane

var increment_speed = 0.1


func _ready() -> void:
	current_player_lane = get_parent().get_child(0).global_position.x
	$abilityTimer.start()
	Global.finished_shooting.connect(start_shooting)


func _physics_process(delta: float) -> void:
	# Shift lane when player has moved to another lane
	if current_player_lane != get_parent().get_child(0).global_position.x:  # checks if the player lanes has changed
		current_player_lane = get_parent().get_child(0).global_position.x  # update the current player lane 
		goal_direction = current_player_lane
		change_lane(goal_direction)

	if (global_position.x > (goal_direction-0.1)) and (global_position.x < (goal_direction+0.05)):
		velocity.x = 0

	# maintain hod y position
	if not is_on_floor() and global_position.y < -3:
		global_position.y = 2.5
		
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	move_and_slide()


func change_lane(target_lane):
	var player_pos = get_parent().get_child(0).global_position.x
	var direction 
	
	# change velocity direction towards the target lane 
	if target_lane < 0:  # player is at the left
		velocity.x = -1 * speed
	elif target_lane > 0:  # player is at at right
		velocity.x = 1 * speed
	elif target_lane == 0:  # player is at the center
		if global_position.x < 0:
			velocity.x = 1 * speed
		else:
			velocity.x = -1 * speed



func start_shooting():
	$abilityTimer.start()
	

func _on_timer_timeout() -> void:
	shoot()
	$abilityTimer.stop()


func shoot():
	Global.hit.emit()


func _on_area_3d_body_entered(body: Node3D) -> void:
	if body.is_in_group("Obstacles"):
		body.queue_free()
