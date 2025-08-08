extends CharacterBody3D

@export var marker_scene : PackedScene


func _ready() -> void:
	$abilityTimer.start()
	Global.finished_shooting.connect(start_shooting)


func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	move_and_slide()


func start_shooting():
	$abilityTimer.start()
	

func _on_timer_timeout() -> void:
	shoot()
	$abilityTimer.stop()


func shoot():
	Global.hit.emit()


func _on_area_3d_body_entered(body: Node3D) -> void:
	if body.is_in_group("Obstacles"):
		body.queue_free()
