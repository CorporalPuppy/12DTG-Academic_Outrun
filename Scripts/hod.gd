extends CharacterBody3D

@export var marker_scene : PackedScene


func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	move_and_slide()
	


func _on_timer_timeout() -> void:
	shoot()


func shoot():
	var new_projectile = marker_scene.instantiate()
	var position = global_position
	position.x = get_parent().get_node("Player").global_position.x 
	
	new_projectile.global_position = global_position
	
	$Projectiles.add_child(new_projectile)


func _on_area_3d_body_entered(body: Node3D) -> void:
	if body.is_in_group("Obstacles"):
		body.queue_free()
		print('deleted')
