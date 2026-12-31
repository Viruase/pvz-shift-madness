class_name PVZDeliveryVan
extends Node3D

const DeliveryPointScript = preload("res://scripts/delivery_point.gd")
const CourierScript = preload("res://scripts/courier.gd")

var game: Node3D
var delivery_index := 0
var total_cargo := 6
var cargo_remaining := 6
var received := 0
var state := "driving_in"
var wait_timer := 120.0
var park_position := Vector3(3.2, 0.02, 12.0)
var dropoff: PVZDeliveryPoint
var courier: PVZCourier
var wheels: Array[MeshInstance3D] = []
var warned := false
var finished := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	position = Vector3(-24.0, 0.02, 12.0)
	rotation.y = -PI / 2.0
	build_van()
	dropoff = DeliveryPointScript.new()
	dropoff.van = self
	dropoff.position = Vector3(-1.27, 0, -0.25)
	add_child(dropoff)
	courier = CourierScript.new()
	courier.game = game
	courier.van = self
	add_child(courier)

func build_van() -> void:
	var white := Color("e6e5e1")
	var purple := Color("76288f")
	PVZArt.box(self, Vector3(2.04, 1.82, 3.25), Vector3(0, 1.55, 0.62), white, false, "VanCargo")
	PVZArt.box(self, Vector3(2.0, 1.30, 1.42), Vector3(0, 1.15, -1.65), white, false, "VanCab")
	PVZArt.box(self, Vector3(1.90, 0.48, 0.72), Vector3(0, 0.72, -2.05), white, false, "VanHood")
	PVZArt.box(self, Vector3(1.72, 0.68, 0.055), Vector3(0, 1.48, -2.37), Color("3b5666"), false, "VanWindshield")
	PVZArt.box(self, Vector3(2.08, 0.24, 4.64), Vector3(0, 0.55, 0), Color("33373d"), false, "VanChassis")
	PVZArt.box(self, Vector3(0.045, 1.55, 2.48), Vector3(-1.045, 1.48, 0.48), purple, false, "CargoDoor")
	var cargo_handle := PVZArt.box(self, Vector3(0.06, 0.07, 0.40), Vector3(-1.085, 1.40, 1.37), Color("d5d6d4"), false, "CargoHandle")
	cargo_handle.rotation.x = 0.0
	var brand := PVZArt.label(self, "ПВЗ\nДОСТАВКА", Vector3(-1.085, 1.65, 0.40), 43, 0.006, Color.WHITE)
	brand.rotation.y = -PI / 2.0
	brand.outline_size = 0
	for x in [-0.69, 0.69]:
		PVZArt.box(self, Vector3(0.45, 0.25, 0.06), Vector3(x, 0.78, -2.43), Color("f4e8bd"), false, "VanHeadlight")
		PVZArt.box(self, Vector3(0.38, 0.28, 0.06), Vector3(x, 0.84, 2.27), Color("b62e43"), false, "VanTailLight")
	for x in [-1.01, 1.01]:
		for z in [-1.48, 1.48]:
			var wheel := PVZArt.cylinder(self, 0.43, 0.24, Vector3(x, 0.48, z), Color("1e2125"), Vector3(0, 0, PI / 2.0), "VanWheel")
			wheels.append(wheel)
			PVZArt.cylinder(wheel, 0.20, 0.255, Vector3.ZERO, Color("92979b"), Vector3.ZERO, "WheelHub")
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.08, 2.20, 4.72)
	collider.shape = shape
	collider.position.y = 1.20
	body.add_child(collider)
	add_child(body)

func _process(delta: float) -> void:
	if not is_instance_valid(game) or not game.is_playing():
		return
	match state:
		"driving_in":
			position.x = move_toward(position.x, park_position.x, delta * 5.5)
			spin_wheels(delta * 8.0)
			if is_equal_approx(position.x, park_position.x):
				position = park_position
				state = "waiting"
				courier.step_out()
				game.on_delivery_van_arrived(self)
		"waiting":
			wait_timer = maxf(0.0, wait_timer - delta)
			if wait_timer <= 20.0 and not warned:
				warned = true
				game.announce("Фургон скоро уедет! Перенеси оставшиеся товары в приёмку.", "Водитель", 5.0)
			if wait_timer <= 0.0:
				depart_incomplete()
		"leaving":
			position.x += delta * 6.5
			spin_wheels(delta * 9.0)
			if position.x > 25.0:
				game.on_delivery_van_gone(self)
				queue_free()

func spin_wheels(amount: float) -> void:
	for wheel in wheels:
		wheel.rotate_object_local(Vector3.UP, amount)

func unload_one(player: PVZPlayer) -> void:
	if state != "waiting" or cargo_remaining <= 0 or is_instance_valid(player.held_parcel):
		return
	var item_number := total_cargo - cargo_remaining + 1
	var kinds := ["box", "soft", "heavy", "box", "fragile", "soft"]
	var code := "Д%d-%02d" % [delivery_index + 1, item_number]
	var owner := "delivery%d" % delivery_index
	var parcel: PVZParcel = game.spawn_parcel(code, owner, kinds[item_number - 1], dropoff.global_position + Vector3(0, 0.35, 0), game.courier_relationship < 40)
	cargo_remaining -= 1
	player.pickup(parcel)
	game.on_delivery_pickup(self, parcel)

func mark_received() -> void:
	if finished:
		return
	received = mini(total_cargo, received + 1)
	game.world.delivery_receiver.set_progress(received, total_cargo, true)
	if received >= total_cargo and cargo_remaining <= 0:
		complete_delivery()

func complete_delivery() -> void:
	if finished:
		return
	finished = true
	courier.board_van()
	state = "leaving"
	game.on_delivery_completed(self)

func depart_incomplete() -> void:
	if finished:
		return
	finished = true
	courier.board_van()
	state = "leaving"
	game.on_delivery_incomplete(self, total_cargo - received)
