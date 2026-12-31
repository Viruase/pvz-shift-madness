class_name PVZCourier
extends StaticBody3D

var game: Node3D
var van: Node3D
var display_name := "Курьер Алексей"
var current_dialogue := ""
var resolved := false
var kind := "courier"
var orders_total := 0
var talk_count := 0
var flirted := false
var chatted := false
var insulted := false
var model: Node3D
var name_label: Label3D
var voice: AudioStreamPlayer3D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 1
	collision_mask = 0
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.33
	capsule.height = 1.82
	collider.shape = capsule
	collider.position.y = 0.91
	add_child(collider)
	build_model()
	name_label = PVZArt.label(self, display_name, Vector3(0, 2.34, 0), 30, 0.0045, Color("f7e9ff"))
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	voice = AudioStreamPlayer3D.new()
	voice.bus = "Voice"
	voice.unit_size = 4.0
	voice.max_distance = 14.0
	add_child(voice)
	board_van()

func build_model() -> void:
	model = Node3D.new()
	add_child(model)
	var visual := Node3D.new()
	model.add_child(visual)
	var character: Node = load("res://assets/characters/shop.glb").instantiate()
	visual.add_child(character)
	visual.rotation.y = PI / 2.0
	var bounds := AABB()
	var first_mesh := true
	for node in character.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		var relative_transform := visual.global_transform.affine_inverse() * mesh_instance.global_transform
		var mesh_bounds: AABB = relative_transform * mesh_instance.get_aabb()
		bounds = mesh_bounds if first_mesh else bounds.merge(mesh_bounds)
		first_mesh = false
		var source_material := mesh_instance.get_active_material(0)
		var base_texture: Texture2D = null
		if source_material is StandardMaterial3D:
			base_texture = source_material.albedo_texture
		var retro_material := ShaderMaterial.new()
		retro_material.shader = load("res://assets/shaders/ps1_character.gdshader")
		retro_material.set_shader_parameter("albedo_texture", base_texture)
		retro_material.set_shader_parameter("tint", Color(0.90, 0.92, 1.0))
		mesh_instance.material_override = retro_material
	var scale_factor := 1.98 / maxf(bounds.size.y, 0.01)
	visual.scale = Vector3.ONE * scale_factor
	var center := bounds.get_center()
	visual.position = Vector3(-center.x * scale_factor, -bounds.position.y * scale_factor, -center.z * scale_factor)
	# Distinct delivery uniform and cap over the PS1 character model.
	PVZArt.box(model, Vector3(0.70, 0.34, 0.44), Vector3(0, 1.25, 0), Color("76288f"), false, "CourierVest")
	PVZArt.box(model, Vector3(0.25, 0.10, 0.015), Vector3(0.17, 1.30, -0.23), Color("eee5f4"), false, "CourierBadge")
	PVZArt.cylinder(model, 0.29, 0.12, Vector3(0, 2.01, 0), Color("76288f"), Vector3.ZERO, "CourierCap")
	PVZArt.box(model, Vector3(0.43, 0.045, 0.28), Vector3(0, 1.97, -0.21), Color("5d1e78"), false, "CapBrim")

func board_van() -> void:
	position = Vector3(0.52, 0.18, -1.48)
	visible = false
	collision_layer = 0

func step_out() -> void:
	position = Vector3(-1.68, 0.02, -1.45)
	rotation = Vector3.ZERO
	model.rotation.y = PI / 2.0
	visible = true
	collision_layer = 1

func interaction_text() -> String:
	if not is_instance_valid(van) or van.state != "waiting":
		return ""
	return "Поговорить с Алексеем  •  отношения %d%%" % game.courier_relationship

func interact(player: PVZPlayer) -> void:
	if is_instance_valid(player.held_parcel):
		game.announce("Сначала поставь товар, потом вернись ко мне.", display_name)
		return
	game.open_dialogue(self)

func dialogue_status() -> String:
	var mood := "НЕЙТРАЛЬНО"
	if game.courier_relationship >= 70:
		mood = "ТЫ ЕМУ НРАВИШЬСЯ"
	elif game.courier_relationship < 40:
		mood = "ПЛОХИЕ ОТНОШЕНИЯ • МЯТЫЕ КОРОБКИ"
	return "ОТНОШЕНИЯ %d%%  •  %s" % [game.courier_relationship, mood]

func talk() -> String:
	talk_count += 1
	var lines: Array[String]
	if game.courier_relationship < 40:
		lines = ["Опять ты. Коробки сам разбирай, настроения у меня нет.", "С таким отношением аккуратных посылок не обещаю.", "Скажешь что-нибудь человеческое — может, и я постараюсь."]
	elif game.courier_relationship >= 70:
		lines = ["Для тебя постараюсь привезти всё целым.", "Я бы ещё задержался, но по графику уже следующий ПВЗ.", "Тебе идёт эта форма. Серьёзно, без подвоха."]
	else:
		lines = ["Шесть коробок, как обычно. Но можно и просто поговорить.", "Дорога сегодня длинная. С тобой хоть скучно не бывает.", "Если проигнорируешь меня, следующая посылка может приехать мятой."]
	var line := lines[(talk_count - 1) % lines.size()]
	speak(line)
	return line

func dialogue_action(action: String) -> String:
	if action == "talk":
		return talk()
	var line: String = game.courier_dialogue_action(self, action)
	speak(line)
	return line

func speak(text: String) -> void:
	current_dialogue = text
	game.play_voice("courier", text, voice)
