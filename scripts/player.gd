class_name PVZPlayer
extends CharacterBody3D

signal prompt_changed(text: String)
signal held_changed(text: String)
signal health_changed(value: int, maximum: int)

var game: Node3D
var camera: Camera3D
var hold_point: Node3D
var ray: RayCast3D
var held_parcel: RigidBody3D
var controls_active := false
var sensitivity := 0.0022
var speed := 4.2
var sprint_speed := 6.2
var jump_speed := 7.0
var max_health := 100
var health := 100
var invulnerability_timer := 0.0
var bob_phase := 0.0
var attack_cooldown := 0.0
var swing_time := 0.0
var current_prompt := ""
var last_collider: Object

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.72
	collider.shape = capsule
	collider.position.y = 0.86
	add_child(collider)
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.58, 0)
	camera.fov = 76
	camera.near = 0.06
	camera.current = true
	add_child(camera)
	hold_point = Node3D.new()
	hold_point.position = Vector3(0.43, -0.38, -0.92)
	camera.add_child(hold_point)
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -3.0)
	ray.collision_mask = 1 | 4 | 8
	ray.collide_with_areas = false
	camera.add_child(ray)
	# Compact scanner in the left hand.
	var scanner := PVZArt.box(camera, Vector3(0.16, 0.12, 0.28), Vector3(-0.43, -0.34, -0.65), Color("24202e"), false, "HandScanner")
	scanner.rotation_degrees = Vector3(-12, 10, -8)
	PVZArt.box(scanner, Vector3(0.10, 0.018, 0.07), Vector3(0, 0.067, -0.06), Color("ef405c"), false, "ScannerLED")

func set_active(value: bool) -> void:
	controls_active = value
	if value:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		velocity.x = 0.0
		velocity.z = 0.0

func _input(event: InputEvent) -> void:
	# Read mouse motion before HUD controls can consume it.
	if not controls_active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * sensitivity
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * sensitivity, -1.38, 1.38)
	if event.is_action_pressed("interact"):
		interact()
	elif event.is_action_pressed("melee"):
		melee()
	elif event.is_action_pressed("throw_item"):
		throw_parcel()
	elif event.is_action_pressed("scan"):
		scan()

func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	swing_time = maxf(0.0, swing_time - delta)
	invulnerability_timer = maxf(0.0, invulnerability_timer - delta)
	if not controls_active:
		return
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := transform.basis * Vector3(input_vector.x, 0, input_vector.y)
	var target_speed := sprint_speed if Input.is_action_pressed("sprint") else speed
	velocity.x = move_toward(velocity.x, direction.x * target_speed, delta * 24.0)
	velocity.z = move_toward(velocity.z, direction.z * target_speed, delta * 24.0)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = -0.2
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_speed
	move_and_slide()
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	if planar_speed > 0.25 and is_on_floor():
		bob_phase += delta * planar_speed * 2.2
	camera.position.y = 1.58 + sin(bob_phase) * minf(planar_speed * 0.006, 0.028)
	if is_instance_valid(held_parcel):
		var swing := sin((1.0 - swing_time / 0.28) * PI) if swing_time > 0.0 else 0.0
		hold_point.position = Vector3(0.43, -0.38 - swing * 0.15, -0.92 - swing * 0.42)
		hold_point.rotation.z = swing * 0.55
		held_parcel.global_transform = hold_point.global_transform
	update_prompt()

func update_prompt() -> void:
	var text := ""
	last_collider = null
	if ray.is_colliding():
		var collider := ray.get_collider()
		last_collider = collider
		if is_instance_valid(held_parcel):
			if collider and collider.has_method("interact"):
				text = "[E] " + collider.interaction_text() if collider.has_method("interaction_text") else "[E] Взаимодействовать / отдать посылку"
			else:
				text = "[E] Поставить  •  [ЛКМ] Ударить  •  [ПКМ] Бросить  •  [Q] Сканировать"
		elif collider is PVZParcel:
			text = "[E] Взять: " + collider.display_name
		elif collider and collider.has_method("interact"):
			text = "[E] " + collider.interaction_text()
	if text != current_prompt:
		current_prompt = text
		prompt_changed.emit(text)

func interact() -> void:
	if is_instance_valid(held_parcel):
		if last_collider and last_collider.has_method("interact"):
			last_collider.interact(self)
		else:
			drop_parcel()
	elif last_collider is PVZParcel:
		pickup(last_collider)
	elif last_collider and last_collider.has_method("interact"):
		last_collider.interact(self)

func pickup(parcel: RigidBody3D) -> void:
	if is_instance_valid(held_parcel) or not is_instance_valid(parcel):
		return
	held_parcel = parcel
	parcel.hold()
	held_changed.emit(parcel.display_name + "  •  " + parcel.order_code + ("  •  МЯТАЯ" if parcel.dented else ""))

func drop_parcel() -> void:
	if not is_instance_valid(held_parcel):
		return
	var parcel := held_parcel
	held_parcel = null
	var forward := -camera.global_transform.basis.z
	parcel.release_item(hold_point.global_position + forward * 0.25, camera.global_rotation, velocity + forward * 1.2)
	held_changed.emit("")

func throw_parcel() -> void:
	if not is_instance_valid(held_parcel):
		return
	var parcel := held_parcel
	held_parcel = null
	var forward := -camera.global_transform.basis.z
	parcel.release_item(hold_point.global_position + forward * 0.35, camera.global_rotation, velocity + forward * 13.0 + Vector3.UP * 2.2)
	parcel.mark_thrown(self)
	held_changed.emit("")
	if game.has_method("on_throw"):
		game.on_throw(parcel)

func melee() -> void:
	if attack_cooldown > 0.0:
		return
	attack_cooldown = 0.34
	swing_time = 0.28
	if not is_instance_valid(held_parcel):
		if game.has_method("announce"):
			game.announce("Сначала возьми товар — голыми руками скандал не решить.", "Подсказка")
		return
	if last_collider and last_collider.has_method("receive_hit"):
		last_collider.receive_hit(held_parcel, 9.0)
		held_parcel.register_hit()

func reset_for_shift() -> void:
	health = max_health
	invulnerability_timer = 0.0
	velocity = Vector3.ZERO
	attack_cooldown = 0.0
	swing_time = 0.0
	health_changed.emit(health, max_health)

func take_damage(amount: int, source_position: Vector3, attacker: Node = null) -> void:
	if not controls_active or health <= 0 or invulnerability_timer > 0.0 or not game.is_playing():
		return
	health = maxi(0, health - maxi(0, amount))
	invulnerability_timer = 0.55
	var away := global_position - source_position
	away.y = 0.0
	if away.length() > 0.01:
		away = away.normalized()
		velocity.x += away.x * 3.2
		velocity.z += away.z * 3.2
	velocity.y = maxf(velocity.y, 2.0)
	health_changed.emit(health, max_health)
	if game.has_method("on_player_damaged"):
		game.on_player_damaged(amount, attacker)
	if health <= 0:
		game.finish_shift(true, "health")

func scan() -> void:
	if not is_instance_valid(held_parcel):
		if game.has_method("announce"):
			game.announce("Возьми посылку и нажми Q, чтобы её сканировать.", "Сканер")
		return
	held_parcel.scan()
	if game.has_method("on_scan"):
		game.on_scan(held_parcel)
