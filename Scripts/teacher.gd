extends CharacterBody3D


const SPEED = 12.5
const JUMP_VELOCITY = 4.5


func _physics_process(delta: float) -> void:
	# Keeps the teacher's position the same distance to the player
	global_position.z = get_parent().get_node("Player").global_position.z + 1.4
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	velocity.z = -1 * SPEED
	move_and_slide()


func _on_area_3d_area_entered(area: Area3D) -> void:
	if area.name == 'hitbox':
		area.get_parent().queue_free()
