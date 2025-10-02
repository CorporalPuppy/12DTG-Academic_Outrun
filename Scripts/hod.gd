extends CharacterBody3D

@export var marker_scene : PackedScene

var speed = 9
var goal_direction = 0

var current_player_lane
var increment_speed = 0.1


func _ready() -> void:
	current_player_lane = get_parent().get_child(0).global_position.x
	$abilityTimer.start()
	Global.finished_hod_ability.connect(start_shooting)


func _physics_process(delta: float) -> void:
	# Shift lane when player has moved to another lane
	if current_player_lane != get_parent().get_child(0).global_position.x:  # checks if the player lanes has changed
		current_player_lane = get_parent().get_child(0).global_position.x  # update the current player lane 
		goal_direction = current_player_lane
		change_lane(goal_direction)

	if (global_position.x > (goal_direction-increment_speed)) and (global_position.x < (goal_direction+0.05)):
		velocity.x = 0

	if not is_on_floor():
		velocity.y += get_gravity().y + delta

	# maintain hod y position
	if global_position.y < -3:
		global_position.y = 5
		
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	move_and_slide()


func change_lane(target_lane):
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
	Global.disable_current_lane.emit()
	$abilityTimer.stop()


func _on_area_3d_body_entered(body: Node3D) -> void:
	print(body.name)
	if body.get_parent().is_in_group("Obstacles"):
		print(body)
		body.queue_free()
