extends CharacterBody3D


func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	move_and_slide()


func _on_area_3d_area_entered(area: Area3D) -> void:
	"""
	Currently this function deletes all obstacles when encountered by this entity
	"""
	if area.name == 'hitbox':
		area.get_parent().queue_free()
