extends CharacterBody3D

const JUMP_VELOCITY = 4.5

var speed = 9

var left_lane_x_position = -1.5
var right_lane_x_position = 1.5
var middle_lane_x_position = 0

signal hit
signal coin_collected

var can_slide = true

var has_dragon_ball_effect = false

func _physics_process(delta: float) -> void:
	print($timers/dragonBallEffect.wait_time)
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

	if Input.is_action_just_pressed("pressed_down") and can_slide:
		slide()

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


func slide():
	can_slide = false
	$Pivot/MeshInstance3D.scale.y = 0.5
	$CollisionShape3D.scale.y = 0.5
	$Area3D/CollisionShape3D.scale.y = 0.5
	await get_tree().create_timer(1).timeout
	$Pivot/MeshInstance3D.scale.y = 1
	$CollisionShape3D.scale.y = 1
	$Area3D/CollisionShape3D.scale.y = 1
	can_slide = true


func dragonBallCollected():
	# currently increases speed and reduces it after cooldown
	speed += 8
	await get_tree().create_timer(0.5).timeout
	speed -= 8
	
	## optional other option
	#if not has_dragon_ball_effect:
		#speed += 8
		#$timers/dragonBallEffect.wait_time = 1
		#$timers/dragonBallEffect.start()
		#has_dragon_ball_effect = true
	#else:
		#$timers/dragonBallEffect.wait_time += 1


func _on_area_3d_area_entered(area: Area3D) -> void:
	if area.get_parent().is_in_group("Obstacles"):
		hit.emit()

	elif area.name == "coin_hitbox" and area.get_parent().is_in_group("Collectibles"):
		coin_collected.emit()
		area.get_parent().queue_free()

	elif area.name == "dragonBallHitbox" and area.get_parent().is_in_group("Collectibles"):
		#dragonBallCollected()
		area.get_parent().queue_free()


func _on_dragon_ball_effect_timeout() -> void:
	speed -= 8
	has_dragon_ball_effect = false
