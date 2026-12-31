class_name PVZParcel
extends RigidBody3D

var order_code := "A-001"
var owner_id := ""
var parcel_kind := "box"
var display_name := "Коробка"
var durability := 4
var dented := false
var scanned := false
var held := false
var thrown := false
var thrower: Node
var npc_projectile := false
var projectile_lifetime := -1.0
var hit_cooldown := 0.0
var game: Node3D
var label: Label3D
var base_color := Color("b88957")
var body_size := Vector3(0.55, 0.42, 0.48)

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8
	contact_monitor = true
	max_contacts_reported = 6
	continuous_cd = true
	linear_damp = 0.35
	angular_damp = 0.55
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.75
	physics_material_override.bounce = 0.18
	configure_kind()
	if dented:
		durability = maxi(1, durability - 1)
	build_model()
	body_entered.connect(_on_body_entered)

func configure_kind() -> void:
	match parcel_kind:
		"soft":
			display_name = "Мягкий пакет"
			body_size = Vector3(0.56, 0.20, 0.46)
			base_color = Color("b26bd0")
			mass = 0.65
			durability = 6
		"heavy":
			display_name = "Тяжёлая коробка"
			body_size = Vector3(0.72, 0.60, 0.62)
			base_color = Color("8b5b36")
			mass = 5.5
			durability = 8
		"fragile":
			display_name = "Хрупкий товар"
			body_size = Vector3(0.50, 0.48, 0.45)
			base_color = Color("d8a878")
			mass = 1.0
			durability = 1
		"suit":
			display_name = "Фембой-сьют"
			body_size = Vector3(0.62, 0.18, 0.50)
			base_color = Color("f3a7d5")
			mass = 0.6
			durability = 6
		"toy":
			display_name = "Секс-игрушка"
			body_size = Vector3(0.20, 0.58, 0.20)
			base_color = Color("f05aab")
			mass = 0.8
			durability = 20
			physics_material_override.bounce = 0.72
		_:
			mass = 1.5

func build_model() -> void:
	var shape_node := CollisionShape3D.new()
	if parcel_kind == "toy":
		var visual := Node3D.new()
		add_child(visual)
		PVZArt.capsule(visual, 0.10, 0.48, Vector3(0, 0.02, 0), base_color, "ToyBody")
		PVZArt.cylinder(visual, 0.15, 0.07, Vector3(0, -0.25, 0), Color("ce398c"), Vector3.ZERO, "ToyBase")
		var shape := CapsuleShape3D.new()
		shape.radius = 0.13
		shape.height = 0.58
		shape_node.shape = shape
	else:
		var body_visual: MeshInstance3D
		if parcel_kind in ["box", "heavy", "fragile"]:
			var tint := Color("b29a86") if parcel_kind == "heavy" else Color.WHITE
			if dented:
				tint = tint.darkened(0.16)
			body_visual = PVZArt.textured_box(self, body_size, Vector3.ZERO, "res://assets/textures/cardboard.png", Vector3.ONE, tint, false, "ParcelBody")
		else:
			body_visual = PVZArt.box(self, body_size, Vector3.ZERO, base_color.darkened(0.12) if dented else base_color, false, "ParcelBody")
		if dented:
			body_visual.scale = Vector3(1.06, 0.72, 1.08)
			body_visual.rotation = Vector3(0.08, -0.05, 0.16)
		var tape_color := Color("ead9bd") if parcel_kind != "suit" else Color("fff1fa")
		PVZArt.box(self, Vector3(body_size.x * 0.15, body_size.y + 0.008, body_size.z + 0.009), Vector3.ZERO, tape_color, false, "Tape")
		PVZArt.textured_box(self, Vector3(body_size.x * 0.52, body_size.y * 0.56, 0.008), Vector3(body_size.x * 0.14, -body_size.y * 0.05, body_size.z * 0.5 + 0.008), "res://assets/textures/shipping_label.png", Vector3.ONE, Color.WHITE, false, "ShippingLabel")
		var shape := BoxShape3D.new()
		shape.size = body_size
		shape_node.shape = shape
	add_child(shape_node)
	label = PVZArt.label(self, order_code, Vector3(0, body_size.y * 0.5 + 0.055, 0), 30, 0.0032, Color("24192e"))
	label.rotation.x = -PI / 2.0
	if parcel_kind == "fragile":
		var fragile_label := PVZArt.label(self, "ХРУПКОЕ", Vector3(0, 0, body_size.z * 0.5 + 0.012), 24, 0.0025, Color("a71938"))
		fragile_label.rotation.y = 0.0
	if dented:
		var damage_label := PVZArt.label(self, "МЯТАЯ", Vector3(-body_size.x * 0.12, body_size.y * 0.10, body_size.z * 0.5 + 0.018), 27, 0.0030, Color("9f183b"))
		damage_label.outline_size = 2

func set_dented(value: bool) -> void:
	if dented == value:
		return
	dented = value
	if not is_node_ready():
		return
	var body_visual := get_node_or_null("ParcelBody") as MeshInstance3D
	if is_instance_valid(body_visual) and value:
		body_visual.scale = Vector3(1.06, 0.72, 1.08)
		body_visual.rotation = Vector3(0.08, -0.05, 0.16)
		PVZArt.label(self, "МЯТАЯ", Vector3(-body_size.x * 0.12, body_size.y * 0.10, body_size.z * 0.5 + 0.018), 27, 0.0030, Color("9f183b"))

func hold() -> void:
	held = true
	thrown = false
	freeze = true
	collision_layer = 0
	collision_mask = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

func release_item(pos: Vector3, rot: Vector3, impulse_velocity: Vector3) -> void:
	global_position = pos
	global_rotation = rot
	freeze = false
	held = false
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8
	linear_velocity = impulse_velocity
	angular_velocity = Vector3(2.0, 1.2, 0.8)

func mark_thrown(source: Node = null) -> void:
	thrown = true
	thrower = source
	hit_cooldown = 0.0

func _physics_process(delta: float) -> void:
	hit_cooldown = maxf(0.0, hit_cooldown - delta)
	if npc_projectile and not held and projectile_lifetime > 0.0:
		projectile_lifetime -= delta
		if projectile_lifetime <= 0.0:
			queue_free()

func _on_body_entered(body: Node) -> void:
	if held or not thrown or hit_cooldown > 0.0 or body == thrower:
		return
	var impact := linear_velocity.length()
	if impact <= 2.8:
		return
	if body is PVZPlayer and thrower is PVZCustomer:
		hit_cooldown = 0.35
		thrown = false
		body.take_damage(12 if parcel_kind == "heavy" else 8, global_position, thrower)
		register_hit()
	elif body.has_method("receive_hit") and not (thrower is PVZCustomer):
		hit_cooldown = 0.35
		thrown = false
		body.receive_hit(self, impact)
		register_hit()

func register_hit() -> void:
	durability -= 1
	if durability > 0:
		return
	if parcel_kind == "fragile" and game and game.has_method("spawn_debris"):
		game.spawn_debris(global_position, base_color)
		if owner_id.begins_with("delivery") and game.has_method("on_delivery_parcel_lost"):
			game.on_delivery_parcel_lost(self)
		queue_free()
	else:
		durability = 1

func scan() -> void:
	scanned = true
	if is_instance_valid(label):
		label.modulate = Color("14b886")
		label.text = "✓ " + order_code
