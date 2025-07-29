extends CharacterBody3D


var speed = 12.5
const JUMP_VELOCITY = 4.5

var left_lane_x_position = -1.5
var right_lane_x_position = 1.5
var middle_lane_x_position = 0

signal hit
signal coin_collected


func _physics_process(delta: float) -> void:
	#admin privilages
	if Input.is_action_pressed("pressed_v"):
		$Area3D.process_mode = Node.PROCESS_MODE_DISABLED
		$CollisionShape3D.disabled = true
	else:
		$Area3D.process_mode = Node.PROCESS_MODE_INHERIT
		$CollisionShape3D.disabled = false
		
		
	## Add the gravity.
	#if not is_on_floor():
		#velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	#var direction = Vector3.ZERO
	#if Input.is_action_pressed("ui_right"):
		#direction.x += 1
	#elif Input.is_action_pressed("ui_left"):
		#direction.x -= 1
#
	#velocity.x = direction.x * speed
	
	
	# Code that controls and set the player side to side movement
	if Input.is_action_just_pressed("ui_right") and position.x != right_lane_x_position:
		if position.x == middle_lane_x_position:
			position.x = right_lane_x_position
		else:
			position.x = middle_lane_x_position
	elif Input.is_action_just_pressed("ui_left") and position.x != left_lane_x_position:
		if position.x == middle_lane_x_position:
			position.x = left_lane_x_position
		else:
			position.x = middle_lane_x_position

	#Code that moves the player forward
	velocity.z = -1 * speed
	print(velocity.z)
	move_and_slide()
	

func _on_area_3d_area_entered(area: Area3D) -> void:
	if area.name == "hitbox":
		hit.emit()
	elif area.name == "coin_hitbox":
		coin_collected.emit()
		area.get_parent().queue_free()
