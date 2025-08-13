extends CharacterBody3D

const JUMP_VELOCITY = 4.5

var speed = 9

var left_lane_x_position = -1.5
var right_lane_x_position = 1.5
var middle_lane_x_position = 0

signal hit
signal coin_collected
signal dragon_ball_collected

var status_effects = {
	"Speed": 1
}


func _physics_process(delta: float) -> void:
	## update effects taken
	#for i in range(len(status_effects)):
		#if status_effects[i] > 0:
			#pass
		
	#admin privilages
	if Input.is_action_pressed("pressed_v"):
		for obstacle in get_tree().get_nodes_in_group("Obstacles"):
			for node in obstacle.get_children():
				if node is CollisionShape3D:
					node.disabled = true
	else:
		for obstacle in get_tree().get_nodes_in_group("Obstacles"):
			for node in obstacle.get_children():
				if node is CollisionShape3D:
					node.disabled = false

	# Add the gravity.
	if not is_on_floor():
		velocity.y += -9.8 * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY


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
	move_and_slide()


func effect_taken(effect):
	status_effects[effect] += 1


func _on_area_3d_area_entered(area: Area3D) -> void:
	if area.name == "hitbox":
		hit.emit()

	elif area.name == "coin_hitbox":
		coin_collected.emit()
		area.get_parent().queue_free()

	elif area.get_parent().is_in_group("Collectibles"):
		dragon_ball_collected.emit()
		area.get_parent().queue_free()
