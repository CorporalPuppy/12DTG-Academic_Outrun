extends CharacterBody3D

const JUMP_VELOCITY = 4.5

var speed = 9

var lane_positions = [0,0,0]

signal hit
signal coin_collected

var can_slide = true


func _ready() -> void:
	var enviroment_lanes = get_parent().get_node("Enviroment").get_children()
	for i in range(len(enviroment_lanes)):
		lane_positions[i] = enviroment_lanes[i].global_position.x


func _physics_process(delta: float) -> void:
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
	if Input.is_action_just_pressed("ui_right") and position.x != lane_positions[2]:
		if position.x == lane_positions[1]:
			position.x = lane_positions[2]
		else:
			position.x = lane_positions[1]
	elif Input.is_action_just_pressed("ui_left") and position.x != lane_positions[0]:
		if position.x == lane_positions[1]:
			position.x = lane_positions[0]
		else:
			position.x = lane_positions[1]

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
	await get_tree().create_timer(1).timeout
	speed -= 8


func _on_area_3d_area_entered(area: Area3D) -> void:
	if area.get_parent().is_in_group("Obstacles"):
		hit.emit()

	elif area.name == "coin_hitbox" and area.get_parent().is_in_group("Collectibles"):
		coin_collected.emit()
		area.get_parent().queue_free()

	elif area.name == "dragonBallHitbox" and area.get_parent().is_in_group("Collectibles"):
		dragonBallCollected()
		area.get_parent().queue_free()
