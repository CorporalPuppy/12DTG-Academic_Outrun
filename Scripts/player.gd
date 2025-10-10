extends CharacterBody3D

const JUMP_VELOCITY = 4.5

@export var particleSystem: PackedScene

var speed = 9.0 #defualt 9
var target_speed = 9.0

signal obstacle_collided
signal coin_collected
# movement signals
signal pressed_left(new_position: float)
signal pressed_right(new_position: float)

var can_slide = true
var is_regenerating = false

var max_health = 2
var health = 1  # contains the health

var is_cheating = false


func _ready() -> void:
	$tutorialLabels/movement.visible = true
	$tutorialLabels/goal.visible = false


func _physics_process(delta: float) -> void:
	# handle tutorial
	for label in $tutorialLabels.get_children():
		label.global_position.x = 0
	if get_parent().time_elapsed > 8:
		$tutorialLabels/movement.visible = false
		$tutorialLabels/goal.visible = true
	if get_parent().time_elapsed > 16:
		$tutorialLabels/movement.visible = false
		$tutorialLabels/goal.visible = false
	if get_parent().coins_collected > 99:
		$tutorialLabels/win.visible = true

	# handle overrides
	if Input.is_action_just_pressed("pressed_v"):
		is_cheating = !is_cheating

	# handle speed updates
	speed = lerp(speed, target_speed, 1*delta)

	# handle health regeneration
	if health < max_health and health != 0 and is_regenerating == false:
		is_regenerating = true
		$healthRegeneration.start()

	# Add the gravity.
	if not is_on_floor():
		velocity.y += -9.8 * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	# handle slide
	if Input.is_action_just_pressed("pressed_down") and can_slide:
		slide()

	# Code that controls and set the player side to side movement
	if Input.is_action_just_pressed("ui_right") and position.x != Global.global_tile_positions[2]:
		if position.x == Global.global_tile_positions[1]:
			position.x = Global.global_tile_positions[2]
		else:
			position.x = Global.global_tile_positions[1]
		emit_particles(position, -1)
		emit_signal('pressed_right', position.x)
		
	elif Input.is_action_just_pressed("ui_left") and position.x != Global.global_tile_positions[0]:
		if position.x == Global.global_tile_positions[1]:
			position.x = Global.global_tile_positions[0]
		else:
			position.x = Global.global_tile_positions[1]
		emit_particles(position, 1)
		emit_signal('pressed_left', position.x)

	#Code that moves the player forward
	velocity.z = 1 * speed
	
	move_and_slide()


func slide():
	can_slide = false
	$Pivot/player.scale.y = 0.5
	$CollisionShape3D.scale.y = 0.5
	$Area3D/CollisionShape3D.scale.y = 0.5
	await get_tree().create_timer(1).timeout
	$Pivot/player.scale.y = 1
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
		if not is_cheating:
			area.get_parent().queue_free()
			obstacle_collided.emit()       

	elif area.name == "coin_hitbox" and area.get_parent().is_in_group("Collectibles"):
		coin_collected.emit()
		area.get_parent().queue_free()

	elif area.name == "dragonBallHitbox" and area.get_parent().is_in_group("Collectibles"):
		dragonBallCollected()
		area.get_parent().queue_free()


func _on_health_regeneration_timeout() -> void:
	is_regenerating = false
	health += 1
	for child in get_parent().get_children():
		if child is AnimationPlayer:
			child.play("move_camera_low")
	get_parent().target_following_distance = 4.0


func emit_particles(position, direction):
	var new_particles = particleSystem.instantiate()
	var particle_node = new_particles.get_child(0)
	add_child(new_particles)
	new_particles.global_position = position
	new_particles.global_position.y = 0
	particle_node.process_material.direction = Vector3(-direction, 0, 0)
	particle_node.speed_scale = speed / 4
	particle_node.emitting = true
