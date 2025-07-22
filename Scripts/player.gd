extends CharacterBody3D


const FORWARD_SPEED = 10
const SIDE_SPEED = 10
const JUMP_VELOCITY = 4.5

var left_lane_center_position = -1.5
var right_lane_center_position = 1.5
var middle_lane_center_position = 0

signal hit


func _physics_process(delta: float) -> void:
	
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Code that controls and set the player side to side movement
	if Input.is_action_just_pressed("ui_right") and position.x != 4:
		if position.x == middle_lane_center_position:
			position.x = right_lane_center_position
		else:
			position.x = middle_lane_center_position
	elif Input.is_action_just_pressed("ui_left") and position.x != -4:
		if position.x == middle_lane_center_position:
			position.x = left_lane_center_position
		else:
			position.x = middle_lane_center_position

	# Code that moves the player forward
	velocity.z = -1 * FORWARD_SPEED
	
	move_and_slide()
	

func _on_area_3d_area_entered(area: Area3D) -> void:
	if area.name == "hitbox":
		hit.emit()
