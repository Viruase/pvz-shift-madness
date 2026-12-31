class_name PVZDeliveryPoint
extends StaticBody3D

var van: Node3D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.32, 1.75, 2.15)
	shape_node.shape = shape
	shape_node.position.y = 1.12
	add_child(shape_node)

func interaction_text() -> String:
	if not is_instance_valid(van):
		return ""
	if van.state == "driving_in":
		return "Фургон останавливается"
	if van.state != "waiting":
		return "Фургон уезжает"
	if van.cargo_remaining > 0:
		return "Выгрузить товар из фургона (%d)" % van.cargo_remaining
	return "Все коробки выгружены — отнесите их в приёмку"

func interact(player: PVZPlayer) -> void:
	if not is_instance_valid(van):
		return
	if is_instance_valid(player.held_parcel):
		van.game.announce("Сначала отнеси товар в зону приёмки внутри ПВЗ.", "Разгрузка")
		return
	van.unload_one(player)
