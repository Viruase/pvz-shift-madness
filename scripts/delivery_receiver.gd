class_name PVZDeliveryReceiver
extends StaticBody3D

var game: Node3D
var status_label: Label3D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.65, 0.28, 1.1)
	shape_node.shape = shape
	shape_node.position.y = 0.14
	add_child(shape_node)
	for z in [-0.40, -0.20, 0.0, 0.20, 0.40]:
		PVZArt.box(self, Vector3(1.62, 0.10, 0.16), Vector3(0, 0.22, z), Color("8d6b45"), false, "ReceiverPallet")
	for x in [-0.63, 0.0, 0.63]:
		PVZArt.box(self, Vector3(0.18, 0.15, 1.0), Vector3(x, 0.075, 0), Color("6e5136"), false, "PalletSupport")
	status_label = PVZArt.label(self, "ПРИЁМКА ТОВАРА\nждём фургон", Vector3(0, 1.12, 0), 30, 0.004, Color("f2d7ff"))
	status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func interaction_text() -> String:
	if is_instance_valid(game.player.held_parcel) and game.player.held_parcel.owner_id.begins_with("delivery"):
		return "Сдать товар в приёмку"
	return "Зона приёмки товаров из фургона"

func interact(player: PVZPlayer) -> void:
	if not is_instance_valid(player.held_parcel):
		game.announce("Сюда нужно приносить коробки из фургона на улице.", "Приёмка")
		return
	if not player.held_parcel.owner_id.begins_with("delivery"):
		game.announce("Это заказ клиента, а не товар из доставки.", "Приёмка")
		return
	game.receive_delivery(player)

func set_progress(received: int, total: int, active: bool) -> void:
	if active:
		status_label.text = "ПРИЁМКА ДОСТАВКИ\n%d / %d" % [received, total]
	else:
		status_label.text = "ПРИЁМКА ТОВАРА\nждём фургон"

func reset_receiver() -> void:
	set_progress(0, 0, false)
