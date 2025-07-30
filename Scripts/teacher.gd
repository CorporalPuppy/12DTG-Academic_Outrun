extends CharacterBody3D


func _physics_process(delta: float) -> void:
	pass
	

func _on_area_3d_area_entered(area: Area3D) -> void:
	"""
	Currently this function deletes all obstacles when encountered by this entity
	"""
	if area.name == 'hitbox':
		area.get_parent().queue_free()
