extends CharacterBody3D

var vertical_speed = 9
var goal_direction = 0
var current_player_lane
var increment_speed = 0.1

func _ready() -> void:
	for child in get_parent().get_children():
		if child is CharacterBody3D:
			current_player_lane = child.global_position.x


func _physics_process(delta: float) -> void:
	if current_player_lane != get_parent().get_child(0).global_position.x:
		current_player_lane = get_parent().get_child(0).global_position.x
		goal_direction = current_player_lane
		change_lane(goal_direction)
	
	if (global_position.x > (goal_direction-0.1)) and (global_position.x < (goal_direction+0.05)):
		velocity.x = 0

	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	move_and_slide()


func change_lane(target_lane):
	# change velocity direction towards the target lane 
	if target_lane < 0:  # player is at the left
		velocity.x = -1 * vertical_speed
	elif target_lane > 0:  # player is at at right
		velocity.x = 1 * vertical_speed
	elif target_lane == 0:  # player is at the center
		if global_position.x < 0:
			velocity.x = 1 * vertical_speed
		else:
			velocity.x = -1 * vertical_speed


func _on_area_3d_area_entered(area: Area3D) -> void:
	"""
	Currently this function deletes all obstacles when encountered by this entity
	"""
	if area.name == 'hitbox':
		area.get_parent().queue_free()
