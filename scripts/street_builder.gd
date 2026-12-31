class_name PVZStreet
extends Node3D

const CONCRETE := Color("b8b8b2")
const METAL := Color("3d4650")

func _ready() -> void:
	build_ground()
	build_storefront()
	build_apartments()
	build_street_furniture()
	build_parked_cars()
	build_boundaries()

func build_ground() -> void:
	PVZArt.textured_box(self, Vector3(38, 0.18, 5.2), Vector3(0, -0.09, 7.55), "res://assets/textures/paving.png", Vector3(19, 2.6, 1), Color.WHITE, true, "NearSidewalk")
	PVZArt.textured_box(self, Vector3(46, 0.18, 7.8), Vector3(0, -0.11, 14.0), "res://assets/textures/asphalt.png", Vector3(13, 2.4, 1), Color.WHITE, true, "Road")
	PVZArt.textured_box(self, Vector3(38, 0.18, 3.4), Vector3(0, -0.09, 19.55), "res://assets/textures/paving.png", Vector3(19, 1.7, 1), Color.WHITE, true, "FarSidewalk")
	PVZArt.box(self, Vector3(38, 0.17, 0.22), Vector3(0, 0.015, 10.08), Color("d0d0c9"), false, "NearCurb")
	PVZArt.box(self, Vector3(38, 0.17, 0.22), Vector3(0, 0.015, 17.88), Color("c7c7c0"), false, "FarCurb")
	for x in range(-20, 22, 5):
		PVZArt.box(self, Vector3(2.7, 0.012, 0.13), Vector3(x, 0.005, 14.15), Color("e6e3d5"), false, "LaneMarking")
	for x in [0.45, 5.95]:
		PVZArt.box(self, Vector3(0.10, 0.012, 2.75), Vector3(x, 0.008, 11.75), Color("dddcd2"), false, "ParkingBay")
	PVZArt.box(self, Vector3(5.6, 0.012, 0.10), Vector3(3.2, 0.008, 13.12), Color("dddcd2"), false, "ParkingBay")
	var street_name := PVZArt.label(self, "УЛИЦА СДАЧИ ЗАКАЗОВ", Vector3(-6.2, 2.25, 21.39), 34, 0.006, Color("f4f0e7"))
	street_name.rotation.y = PI

func build_storefront() -> void:
	PVZArt.box(self, Vector3(6.4, 0.76, 0.18), Vector3(0, 2.84, 5.08), Color("76238f"), false, "ExteriorSign")
	var brand := PVZArt.label(self, "WILDBERRIES", Vector3(0, 2.86, 5.19), 58, 0.008, Color.WHITE)
	brand.outline_size = 0
	for x in [-1.02, 1.02]:
		PVZArt.box(self, Vector3(0.09, 2.45, 0.12), Vector3(x, 1.22, 5.02), METAL, false, "DoorFrame")
	PVZArt.box(self, Vector3(2.12, 0.09, 0.12), Vector3(0, 2.43, 5.02), METAL, false, "DoorFrame")
	# A fixed open glass leaf makes the entrance read as a real door without blocking movement.
	var hinge := Node3D.new()
	hinge.position = Vector3(-0.96, 0, 5.04)
	hinge.rotation.y = -1.18
	add_child(hinge)
	PVZArt.box(hinge, Vector3(0.055, 2.32, 0.06), Vector3(0, 1.18, -0.91), METAL, false, "OpenDoorStile")
	PVZArt.box(hinge, Vector3(0.055, 2.32, 0.06), Vector3(0, 1.18, 0.0), METAL, false, "OpenDoorStile")
	PVZArt.box(hinge, Vector3(0.06, 0.07, 1.84), Vector3(0, 2.32, -0.91), METAL, false, "OpenDoorRail")
	var glass := PVZArt.box(hinge, Vector3(0.025, 2.12, 1.68), Vector3(0, 1.22, -0.91), Color(0.58, 0.78, 0.88, 0.24), false, "DoorGlass")
	var glass_material := PVZArt.material(Color(0.58, 0.78, 0.88, 0.24), 0.14)
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.material_override = glass_material
	PVZArt.box(hinge, Vector3(0.08, 0.65, 0.05), Vector3(-0.06, 1.05, -1.60), Color("c4c9ce"), false, "DoorHandle")
	PVZArt.box(self, Vector3(2.5, 0.10, 1.1), Vector3(0, 0.015, 5.50), Color("aaa9a3"), false, "DoorThreshold")

func build_apartments() -> void:
	var facade_colors := [Color("b8aa96"), Color("b9bdba"), Color("a99c91")]
	for index in range(3):
		var center_x := -11.0 + index * 11.0
		PVZArt.box(self, Vector3(10.4, 9.2, 2.2), Vector3(center_x, 4.6, 22.6), facade_colors[index], true, "ApartmentBuilding")
		PVZArt.box(self, Vector3(10.55, 0.22, 2.35), Vector3(center_x, 9.12, 22.6), Color("686c70"), false, "RoofTrim")
		for row in range(3):
			for col in range(4):
				var wx := center_x - 3.75 + col * 2.5
				var wy := 3.15 + row * 2.15
				PVZArt.box(self, Vector3(1.36, 1.35, 0.09), Vector3(wx, wy, 21.46), Color("e1ded5"), false, "WindowFrame")
				PVZArt.box(self, Vector3(1.18, 1.17, 0.035), Vector3(wx, wy, 21.40), Color("5d7787"), false, "WindowGlass")
				PVZArt.box(self, Vector3(0.055, 1.18, 0.025), Vector3(wx, wy, 21.37), Color("c5d0d3"), false, "WindowMullion")
				PVZArt.box(self, Vector3(1.45, 0.10, 0.28), Vector3(wx, wy - 0.73, 21.35), Color("8c8c88"), false, "WindowSill")
		for col in range(3):
			var door_x := center_x - 3.0 + col * 3.0
			PVZArt.box(self, Vector3(1.45, 2.05, 0.10), Vector3(door_x, 1.03, 21.45), Color("394a55"), false, "ShopWindow")
			PVZArt.box(self, Vector3(0.07, 2.05, 0.04), Vector3(door_x, 1.03, 21.37), Color("a8b4b8"), false, "ShopWindowFrame")
		var signs := ["ПРОДУКТЫ", "АПТЕКА", "ЦВЕТЫ"]
		PVZArt.box(self, Vector3(5.6, 0.58, 0.12), Vector3(center_x, 2.35, 21.38), Color("37463e") if index == 0 else Color("e6e2dc"), false, "ShopSign")
		var sign := PVZArt.label(self, signs[index], Vector3(center_x, 2.36, 21.29), 38, 0.006, Color("f1eee2") if index == 0 else Color("45515a"))
		sign.rotation.y = PI
		sign.outline_size = 0

func build_street_furniture() -> void:
	for x in [-14.0, -7.0, 9.0, 15.0]:
		build_tree(Vector3(x, 0, 8.65 if int(abs(x)) % 2 == 0 else 19.0))
	for x in [-8.5, 8.5]:
		build_lamp(Vector3(x, 0, 9.65))
	for x in [-12.0, 12.0]:
		build_lamp(Vector3(x, 0, 18.35))
	for x in [-4.8, 5.0]:
		PVZArt.cylinder(self, 0.29, 0.78, Vector3(x, 0.39, 7.6), Color("39444a"), Vector3.ZERO, "StreetBin")
		PVZArt.cylinder(self, 0.31, 0.07, Vector3(x, 0.80, 7.6), Color("20282d"), Vector3.ZERO, "BinLid")
	# Bus stop and a bench give the street a recognizable pedestrian scale.
	for x in [-15.8, -11.8]:
		PVZArt.cylinder(self, 0.055, 2.6, Vector3(x, 1.3, 18.85), METAL)
	PVZArt.box(self, Vector3(4.5, 0.12, 1.45), Vector3(-13.8, 2.63, 19.15), Color("65747d"), false, "BusStopRoof")
	for i in range(4):
		PVZArt.box(self, Vector3(2.2, 0.08, 0.15), Vector3(-13.8, 0.55, 18.75 + i * 0.18), Color("776552"), false, "BusBench")
	PVZArt.box(self, Vector3(0.10, 0.75, 0.10), Vector3(-14.65, 0.28, 18.98), METAL, false, "BenchLeg")
	PVZArt.box(self, Vector3(0.10, 0.75, 0.10), Vector3(-12.95, 0.28, 18.98), METAL, false, "BenchLeg")

func build_tree(pos: Vector3) -> void:
	PVZArt.cylinder(self, 0.16, 2.8, pos + Vector3(0, 1.4, 0), Color("66503b"), Vector3.ZERO, "TreeTrunk")
	PVZArt.cylinder(self, 0.48, 0.12, pos + Vector3(0, 0.06, 0), Color("77776d"), Vector3.ZERO, "TreePlanter")
	for offset in [Vector3(-0.45, 2.9, 0), Vector3(0.42, 3.0, 0.2), Vector3(0, 3.45, -0.25), Vector3(0, 2.85, -0.5)]:
		PVZArt.sphere(self, 0.88, pos + offset, Color("567154"), Vector3(1.0, 0.9, 1.0), "TreeCrown")

func build_lamp(pos: Vector3) -> void:
	PVZArt.cylinder(self, 0.065, 5.2, pos + Vector3(0, 2.6, 0), METAL, Vector3.ZERO, "LampPost")
	PVZArt.box(self, Vector3(0.12, 0.10, 1.0), pos + Vector3(0, 5.12, 0.42), METAL, false, "LampArm")
	var lamp := PVZArt.box(self, Vector3(0.42, 0.13, 0.72), pos + Vector3(0, 5.03, 0.90), Color("e9e3c9"), false, "StreetLamp")
	lamp.material_override = PVZArt.material(Color("e9e3c9"), 0.45, 0.25)

func build_parked_cars() -> void:
	build_car(Vector3(-7.0, 0, 16.25), Color("6e7881"), PI / 2.0)
	build_car(Vector3(11.2, 0, 11.25), Color("844c49"), -PI / 2.0)

func build_car(pos: Vector3, color: Color, yaw: float) -> void:
	var car := Node3D.new()
	car.position = pos
	car.rotation.y = yaw
	add_child(car)
	PVZArt.box(car, Vector3(1.78, 0.58, 3.9), Vector3(0, 0.64, 0), color, true, "CarBody")
	PVZArt.box(car, Vector3(1.56, 0.68, 1.95), Vector3(0, 1.17, 0.15), color, false, "CarCabin")
	PVZArt.box(car, Vector3(1.42, 0.48, 0.055), Vector3(0, 1.24, -0.86), Color("47616f"), false, "CarWindshield")
	PVZArt.box(car, Vector3(1.42, 0.45, 0.055), Vector3(0, 1.24, 1.16), Color("425966"), false, "CarRearWindow")
	for x in [-0.91, 0.91]:
		for z in [-1.25, 1.25]:
			PVZArt.cylinder(car, 0.34, 0.20, Vector3(x, 0.40, z), Color("202226"), Vector3(0, 0, PI / 2.0), "CarWheel")
	for x in [-0.58, 0.58]:
		PVZArt.box(car, Vector3(0.40, 0.20, 0.05), Vector3(x, 0.69, -1.98), Color("eee5c4"), false, "Headlight")

func build_boundaries() -> void:
	for x in [-20.5, 20.5]:
		var barrier := PVZArt.box(self, Vector3(0.30, 4.0, 19.0), Vector3(x, 2.0, 14.0), Color.WHITE, true, "StreetBoundary")
		barrier.visible = false
	var far_barrier := PVZArt.box(self, Vector3(42, 4.0, 0.30), Vector3(0, 2.0, 24.0), Color.WHITE, true, "StreetBoundary")
	far_barrier.visible = false
