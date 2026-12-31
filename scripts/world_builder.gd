class_name PVZWorld
extends Node3D

const StreetScript = preload("res://scripts/street_builder.gd")
const ReceiverScript = preload("res://scripts/delivery_receiver.gd")

var game: Node3D
var street: PVZStreet
var delivery_receiver: PVZDeliveryReceiver

const PURPLE := Color("81249d")
const MAGENTA := Color("d64bab")
const LILAC := Color("d8c9f2")
const GREY := Color("b9bdc7")
const WHITE := Color("ececeb")
const DARK := Color("25242a")

func _ready() -> void:
	build_room()
	build_counter()
	build_shelves()
	build_fitting_rooms()
	build_details()
	build_delivery_zone()
	build_street_zone()
	build_lighting()

func build_delivery_zone() -> void:
	delivery_receiver = ReceiverScript.new()
	delivery_receiver.game = game
	delivery_receiver.position = Vector3(-3.1, 0.02, -2.45)
	add_child(delivery_receiver)

func build_street_zone() -> void:
	street = StreetScript.new()
	street.name = "PlayableStreet"
	add_child(street)

func build_room() -> void:
	PVZArt.textured_box(self, Vector3(12, 0.18, 10), Vector3(0, -0.1, 0), "res://assets/textures/floor_tiles.png", Vector3(5, 4.167, 1), Color.WHITE, true, "Floor")
	PVZArt.box(self, Vector3(12, 3.3, 0.18), Vector3(0, 1.65, -5), Color("e7e6e8"), true, "BackWall")
	# The reference has a purple upper wall and grey laminated lower panels.
	PVZArt.box(self, Vector3(0.18, 2.25, 10), Vector3(-6, 2.175, 0), PURPLE, true, "LeftPurpleWall")
	PVZArt.textured_box(self, Vector3(0.19, 1.05, 10), Vector3(-5.995, 0.525, 0), "res://assets/textures/grey_laminate.png", Vector3(3, 1, 1), Color.WHITE, true, "LeftLaminate")
	PVZArt.box(self, Vector3(0.18, 3.3, 10), Vector3(6, 1.65, 0), Color("e5e4e7"), true, "RightWall")
	PVZArt.box(self, Vector3(5, 3.3, 0.18), Vector3(-3.5, 1.65, 5), Color("e4e2e7"), true, "FrontLeft")
	PVZArt.box(self, Vector3(5, 3.3, 0.18), Vector3(3.5, 1.65, 5), Color("e4e2e7"), true, "FrontRight")
	PVZArt.box(self, Vector3(2, 0.65, 0.18), Vector3(0, 2.975, 5), PURPLE, true, "DoorLintel")
	PVZArt.box(self, Vector3(12, 0.12, 10), Vector3(0, 3.3, 0), Color("eeeeef"), false, "Ceiling")
	PVZArt.box(self, Vector3(0.08, 0.10, 10), Vector3(-5.86, 0.07, 0), Color("d8d8da"), false, "LeftSkirting")
	PVZArt.box(self, Vector3(0.08, 0.10, 10), Vector3(5.86, 0.07, 0), Color("d8d8da"), false, "RightSkirting")
	var brand := PVZArt.label(self, "WILDBERRIES", Vector3(-5.855, 2.18, -0.5), 76, 0.0105, Color.WHITE)
	brand.rotation.y = PI / 2.0
	brand.outline_size = 0
	var slogan := PVZArt.label(self, "ПУНКТ ВЫДАЧИ ЗАКАЗОВ", Vector3(-5.85, 1.43, -0.5), 29, 0.006, Color("f2dff4"))
	slogan.rotation.y = PI / 2.0
	slogan.outline_size = 0
	var entry := PVZArt.label(self, "ВЫДАЧА ЗАКАЗОВ", Vector3(0, 2.87, 4.88), 44, 0.006, Color.WHITE)
	entry.rotation.y = PI
	entry.outline_size = 0
	PVZArt.box(self, Vector3(1.8, 0.05, 2.0), Vector3(0, 0.02, 4.0), Color("302e33"), false, "EntryMat")
	for i in range(10):
		PVZArt.box(self, Vector3(1.68, 0.008, 0.025), Vector3(0, 0.049, 3.15 + i * 0.18), Color("464149"), false, "MatRidge")
	var door_sign := PVZArt.label(self, "ВХОД", Vector3(0, 0.059, 4.0), 30, 0.005, Color("e8d8ff"))
	door_sign.rotation.x = -PI / 2.0
	# Suspended ceiling grid and rectangular LED panels from the photo.
	for i in range(11):
		PVZArt.box(self, Vector3(0.035, 0.04, 10), Vector3(-6 + i * 1.2, 3.22, 0), Color("b9babd"), false, "CeilingGrid")
	for i in range(9):
		PVZArt.box(self, Vector3(12, 0.04, 0.035), Vector3(0, 3.22, -5 + i * 1.25), Color("b9babd"), false, "CeilingGrid")
	for x in [-3.0, 3.0]:
		for z in [-2.5, 2.0]:
			PVZArt.box(self, Vector3(1.45, 0.04, 0.61), Vector3(x, 3.19, z), Color("c7c8ca"), false, "CeilingLampFrame")
			var lamp := PVZArt.box(self, Vector3(1.36, 0.025, 0.52), Vector3(x, 3.16, z), Color("fffaf1"), false, "CeilingLamp")
			lamp.material_override = PVZArt.material(Color("fffaf1"), 0.4, 0.7)
	# Framed pickup-point poster on the white wall.
	PVZArt.box(self, Vector3(0.05, 1.48, 0.98), Vector3(5.83, 2.0, 0.8), DARK, false, "PosterFrame")
	var poster := PVZArt.textured_box(self, Vector3(0.025, 1.36, 0.86), Vector3(5.79, 2.0, 0.8), "res://assets/textures/poster_gradient.png")
	poster.rotation.y = 0.0
	var poster_text := PVZArt.label(self, "ВЫДАЧА\nЗАКАЗОВ", Vector3(5.765, 1.66, 0.8), 30, 0.004, Color.WHITE)
	poster_text.rotation.y = -PI / 2.0
	poster_text.outline_size = 0
	var queue_label := PVZArt.label(self, "ОЧЕРЕДЬ", Vector3(0, 0.032, 2.5), 28, 0.0045, PURPLE)
	queue_label.rotation.x = -PI / 2.0
	queue_label.outline_size = 0

func build_counter() -> void:
	PVZArt.box(self, Vector3(4.6, 1.04, 0.82), Vector3(0, 0.52, -0.25), WHITE, true, "Counter")
	PVZArt.box(self, Vector3(4.82, 0.08, 1.0), Vector3(0, 1.08, -0.25), Color("d9dbdc"), true, "CounterTop")
	PVZArt.box(self, Vector3(4.50, 0.10, 0.07), Vector3(0, 0.06, 0.18), Color("777a7d"), false, "CounterKick")
	for x in [-1.72, -0.57, 0.57, 1.72]:
		PVZArt.box(self, Vector3(1.10, 0.88, 0.026), Vector3(x, 0.55, 0.176), Color("f2f2ef"), false, "CounterDoor")
		PVZArt.box(self, Vector3(0.28, 0.025, 0.04), Vector3(x, 0.85, 0.20), Color("a5a7aa"), false, "CounterHandle")
		PVZArt.box(self, Vector3(1.10, 0.88, 0.026), Vector3(x, 0.55, -0.674), Color("e5e6e4"), false, "EmployeeCabinet")
		PVZArt.box(self, Vector3(0.28, 0.025, 0.035), Vector3(x, 0.85, -0.70), Color("979a9d"), false, "EmployeeHandle")
	PVZArt.box(self, Vector3(0.07, 0.90, 0.03), Vector3(2.18, 0.56, 0.196), MAGENTA, false, "CounterStripe")
	# The terminal now faces the employee instead of showing a black back panel.
	PVZArt.box(self, Vector3(0.55, 0.07, 0.42), Vector3(-1.45, 1.16, -0.45), DARK, false, "TerminalBase")
	var screen := PVZArt.box(self, Vector3(0.72, 0.48, 0.06), Vector3(-1.45, 1.48, -0.50), DARK, false, "Terminal")
	screen.rotation.x = -0.18
	var display := PVZArt.box(self, Vector3(0.62, 0.37, 0.012), Vector3(-1.45, 1.48, -0.542), Color("9f32cf"), false, "Display")
	display.rotation.x = -0.18
	var terminal_text := PVZArt.label(self, "WILDBERRIES\nСКАНЕР ГОТОВ", Vector3(-1.45, 1.49, -0.554), 17, 0.0032, Color.WHITE)
	terminal_text.rotation.y = PI
	terminal_text.rotation.x = -0.18
	terminal_text.outline_size = 0
	PVZArt.box(self, Vector3(0.18, 0.10, 0.28), Vector3(1.45, 1.19, -0.35), Color("272b34"), false, "Scanner")
	PVZArt.box(self, Vector3(0.12, 0.025, 0.08), Vector3(1.45, 1.25, -0.27), Color("ef384f"), false, "ScannerLight")
	stock_box(Vector3(-0.38, 1.25, -0.18), Vector3(0.42, 0.28, 0.36), false)

func build_shelves() -> void:
	for center_x in [-3.8, 0.0, 3.8]:
		for x in [center_x - 1.35, center_x + 1.35]:
			PVZArt.box(self, Vector3(0.08, 2.65, 0.65), Vector3(x, 1.32, -4.5), Color("74777d"), true, "ShelfPost")
			for level in [0.42, 1.05, 1.70, 2.35]:
				PVZArt.box(self, Vector3(0.018, 0.035, 0.008), Vector3(x, level, -4.168), Color("303238"), false, "ShelfBolt")
		for level in [0.18, 0.83, 1.48, 2.13, 2.78]:
			PVZArt.box(self, Vector3(2.78, 0.065, 0.70), Vector3(center_x, level, -4.5), Color("a6a9ad"), true, "Shelf")
		for row in range(3):
			PVZArt.box(self, Vector3(0.48, 0.18, 0.018), Vector3(center_x - 1.0, 0.57 + row * 0.65, -4.115), Color("efefeb"), false, "ShelfTag")
			var tag := PVZArt.label(self, "%s-%02d" % [char(65 + int((center_x + 3.8) / 3.8)), row + 1], Vector3(center_x - 1.0, 0.57 + row * 0.65, -4.10), 25, 0.0032, Color("302e35"))
			tag.outline_size = 0
	for i in range(15):
		var px := -4.7 + (i % 5) * 0.53
		var py := 0.48 + (i / 5) * 0.65
		stock_box(Vector3(px, py, -4.47), Vector3(0.42, 0.34 + (i % 2) * 0.10, 0.43), i % 3 == 0)
	for i in range(10):
		var px := 2.85 + (i % 5) * 0.50
		var py := 1.12 + (i / 5) * 0.65
		stock_box(Vector3(px, py, -4.46), Vector3(0.40, 0.33 + (i % 2) * 0.08, 0.42), i % 4 == 0)

func stock_box(pos: Vector3, size: Vector3, purple: bool) -> void:
	var tint := Color("b47acb") if purple else Color.WHITE
	PVZArt.textured_box(self, size, pos, "res://assets/textures/cardboard.png", Vector3.ONE, tint, false, "Stock")
	PVZArt.box(self, Vector3(size.x * 0.15, size.y + 0.008, size.z + 0.009), pos, Color("e5d7bd"), false, "PackingTape")
	PVZArt.textured_box(self, Vector3(size.x * 0.52, size.y * 0.50, 0.008), pos + Vector3(size.x * 0.15, 0, size.z * 0.5 + 0.008), "res://assets/textures/shipping_label.png", Vector3.ONE, Color.WHITE, false, "ShippingLabel")

func build_fitting_rooms() -> void:
	for z in [-3.65, -1.75]:
		PVZArt.box(self, Vector3(1.35, 2.35, 0.09), Vector3(5.25, 1.18, z - 0.86), GREY, true, "FittingBack")
		PVZArt.box(self, Vector3(0.09, 2.35, 1.75), Vector3(4.58, 1.18, z), GREY, true, "FittingSide")
		PVZArt.box(self, Vector3(1.35, 0.10, 1.75), Vector3(5.25, 2.36, z), Color("d9dcdf"), false, "FittingTop")
		PVZArt.textured_box(self, Vector3(0.055, 2.02, 0.85), Vector3(4.54, 1.12, z + 0.35), "res://assets/textures/curtain.png", Vector3.ONE, Color.WHITE, false, "Curtain")
		PVZArt.cylinder(self, 0.025, 1.5, Vector3(4.52, 2.18, z + 0.10), Color("93979c"), Vector3(PI / 2, 0, 0), "CurtainRail")
		for offset in [-0.38, 0.0, 0.38]:
			PVZArt.box(self, Vector3(0.50, 0.075, 0.32), Vector3(5.25, 0.47, z + offset), Color("e6e7e5"), true, "FittingBench")
		for side in [-0.45, 0.45]:
			PVZArt.box(self, Vector3(0.06, 0.46, 0.06), Vector3(5.25, 0.23, z + side), Color("999da2"), false, "BenchLeg")
		var label := PVZArt.label(self, "ПРИМЕРКА", Vector3(4.50, 2.12, z - 0.45), 24, 0.004, DARK)
		label.rotation.y = -PI / 2.0
		label.outline_size = 0

func build_details() -> void:
	for x in [-5.1, -4.35]:
		PVZArt.box(self, Vector3(0.09, 0.48, 0.65), Vector3(x, 0.24, 1.5), Color("777c88"), true, "BenchLeg")
	for z in [1.23, 1.43, 1.63, 1.83]:
		PVZArt.box(self, Vector3(1.25, 0.08, 0.16), Vector3(-4.72, 0.50, z), Color("d7d9df"), true, "BenchSeat")
	build_kids_corner()
	PVZArt.cylinder(self, 0.34, 0.55, Vector3(-5.15, 0.28, -3.35), Color("f1efef"))
	for i in range(8):
		var leaf := PVZArt.sphere(self, 0.26, Vector3(-5.15, 0.86, -3.35), Color("398e64"), Vector3(0.38, 1.8, 0.7), "Leaf")
		leaf.rotation.z = (i - 3.5) * 0.20
		leaf.rotation.y = i * PI / 4.0
	var camera := PVZArt.box(self, Vector3(0.25, 0.18, 0.34), Vector3(5.55, 2.75, 4.5), DARK, false, "CCTV")
	camera.rotation.y = -0.7
	PVZArt.sphere(self, 0.07, Vector3(5.48, 2.73, 4.34), Color("df315f"), Vector3.ONE, "CCTVLens")
	var clock := PVZArt.label(self, "18:00", Vector3(5.86, 2.55, 1.0), 48, 0.006, PURPLE)
	clock.rotation.y = -PI / 2.0
	clock.outline_size = 0

func build_kids_corner() -> void:
	var pink := Color("d455a3")
	# Small pink table and chair are prominent in the supplied real-PVZ photo.
	PVZArt.box(self, Vector3(0.86, 0.08, 0.66), Vector3(-3.65, 0.58, 2.65), pink, true, "KidsTable")
	for x in [-3.99, -3.31]:
		for z in [2.40, 2.90]:
			PVZArt.box(self, Vector3(0.07, 0.55, 0.07), Vector3(x, 0.28, z), pink, false, "KidsTableLeg")
	PVZArt.box(self, Vector3(0.45, 0.065, 0.43), Vector3(-3.70, 0.33, 3.35), pink, true, "KidsChairSeat")
	PVZArt.box(self, Vector3(0.45, 0.48, 0.055), Vector3(-3.70, 0.62, 3.54), pink, false, "KidsChairBack")
	for x in [-3.87, -3.53]:
		for z in [3.19, 3.50]:
			PVZArt.box(self, Vector3(0.05, 0.32, 0.05), Vector3(x, 0.16, z), pink, false, "KidsChairLeg")

func build_lighting() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("718da6")
	sky_material.sky_horizon_color = Color("c4cbd0")
	sky_material.ground_bottom_color = Color("656b6d")
	sky_material.ground_horizon_color = Color("b7bec1")
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("e2e4ee")
	environment.ambient_light_energy = 0.44
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.92
	environment.fog_enabled = true
	environment.fog_light_color = Color("aeb9c0")
	environment.fog_density = 0.009
	environment.fog_sky_affect = 0.30
	environment_node.environment = environment
	add_child(environment_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_color = Color("fff7ef")
	sun.light_energy = 0.68
	sun.shadow_enabled = false
	add_child(sun)
	for x in [-3.0, 3.0]:
		for z in [-2.5, 2.0]:
			var lamp_light := PVZArt.light(self, Vector3(x, 2.92, z), Color("f7f2ed"), 0.38, 5.8)
			lamp_light.shadow_enabled = false
	var accent := PVZArt.light(self, Vector3(-5.2, 2.15, -0.5), MAGENTA, 0.14, 3.2)
	accent.shadow_enabled = false
