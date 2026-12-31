class_name PVZCustomer
extends CharacterBody3D

var game: Node3D
var kind := "rude"
var model_kind := "rude"
var voice_kind := "rude"
var npc_id := ""
var display_name := "Скандальный клиент"
var orders: Array[PVZParcel] = []
var orders_total := 0
var state := "entering"
var queue_slot := 0
var target := Vector3.ZERO
var scandal := 25.0
var patience := 100.0
var hits_received := 0
var required_hits := 3
var talk_count := 0
var age := 0.0
var voice_timer := 0.0
var penalty_timer := 0.0
var stun_timer := 0.0
var resolved := false
var model: Node3D
var name_label: Label3D
var voice: AudioStreamPlayer3D
var stolen_box: MeshInstance3D
var anim_time := 0.0
var voice_index := 0
var current_dialogue := ""
var generated_mesh_count := 0
var model_front := 0.0
var visual_bounds := AABB()
var following_player := false
var chase_announced := false
var retaliating := false
var melee_cooldown := 0.0
var throw_cooldown := 1.4
var attack_animation := 0.0
var npc_throws := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 8
	collision_mask = 1 | 2 | 4 | 8
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34 if kind != "belly" else 0.55
	capsule.height = 1.75
	collider.shape = capsule
	collider.position.y = 0.88
	add_child(collider)
	model = Node3D.new()
	add_child(model)
	configure_archetype()
	build_model()
	name_label = PVZArt.label(self, display_name, Vector3(0, 2.25, 0), 30, 0.0045, Color("f7e9ff"))
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	voice = AudioStreamPlayer3D.new()
	voice.bus = "Voice"
	voice.unit_size = 4.0
	voice.max_distance = 14.0
	add_child(voice)
	target = Vector3(0, 0, 1.15 + queue_slot * 1.05)

func configure_archetype() -> void:
	model_kind = kind
	voice_kind = kind
	match kind:
		"rude":
			display_name = "Скандалист"
			scandal = 42.0
			required_hits = 3
		"shop":
			display_name = "«А это магазин?»"
			scandal = 28.0
			required_hits = 3
		"grandma":
			display_name = "Бабушка-собеседница"
			scandal = 0.0
		"belly":
			display_name = "Мужчина с пивным животом"
			scandal = 48.0
			required_hits = 4
		"femboy":
			display_name = "Адекватный клиент"
			scandal = 0.0
		"bulk":
			display_name = "Женщина с 40+ заказами"
			scandal = 15.0
			required_hits = 5
		"blogger":
			display_name = "Блогер на разборках"
			model_kind = "rude"
			voice_kind = "rude"
			scandal = 54.0
			required_hits = 3
		"lost":
			display_name = "Клиент не из того ПВЗ"
			model_kind = "shop"
			voice_kind = "shop"
			scandal = 0.0
		"silent":
			display_name = "Молчаливый клиент"
			model_kind = "shop"
			voice_kind = "shop"
			scandal = 0.0
		"returner":
			display_name = "Любитель возвратов"
			model_kind = "bulk"
			voice_kind = "bulk"
			scandal = 0.0
		"coupon":
			display_name = "Охотник за промокодами"
			model_kind = "bulk"
			voice_kind = "bulk"
			scandal = 34.0
			required_hits = 3
		"parent":
			display_name = "Родитель с двумя детьми"
			model_kind = "bulk"
			voice_kind = "bulk"
			scandal = 10.0
			required_hits = 4
		"manager":
			display_name = "«Позовите начальника»"
			model_kind = "rude"
			voice_kind = "rude"
			scandal = 60.0
			required_hits = 4

func skin() -> Color:
	return Color("d6a07c") if kind != "femboy" else Color("efc2a6")

func build_model() -> void:
	if ResourceLoader.exists("res://assets/characters/%s.glb" % model_kind):
		build_generated_model()
		apply_variant_accessories()
		return
	var shirt := Color("7134a4")
	var trousers := Color("302a40")
	var hair := Color("392920")
	var height_scale := 1.0
	match kind:
		"shop":
			shirt = Color("4c8765")
			hair = Color("b5b0a6")
		"grandma":
			shirt = Color("654477")
			trousers = Color("41344e")
			hair = Color("e2d7e5")
			height_scale = 0.90
		"belly":
			shirt = Color("7d5140")
			trousers = Color("3e424c")
		"femboy":
			shirt = Color("f19bc8")
			trousers = Color("f2ecf7")
			hair = Color("e882c2")
		"bulk":
			shirt = Color("d8a72c")
			trousers = Color("44334e")
			hair = Color("251d26")
	# Legs, body and shoes.
	for x in [-0.17, 0.17]:
		PVZArt.capsule(model, 0.115, 0.72, Vector3(x, 0.44, 0), trousers, "Leg")
		PVZArt.box(model, Vector3(0.25, 0.13, 0.40), Vector3(x, 0.10, -0.08), Color("211d29"), false, "Shoe")
	PVZArt.capsule(model, 0.31, 0.88, Vector3(0, 1.13, 0), shirt, "Body")
	# Arms remain separate for animated scandal gestures.
	for side in [-1, 1]:
		var arm := PVZArt.capsule(model, 0.09, 0.72, Vector3(side * 0.39, 1.14, 0), shirt, "Arm")
		arm.rotation.z = side * -0.18
		PVZArt.sphere(model, 0.11, Vector3(side * 0.45, 0.78, 0), skin(), Vector3.ONE, "Hand")
	PVZArt.sphere(model, 0.27, Vector3(0, 1.79, 0), skin(), Vector3(0.94, 1.07, 0.95), "Head")
	# Nose points along local -Z, which is also the walking direction.
	PVZArt.sphere(model, 0.065, Vector3(0, 1.78, -0.255), skin(), Vector3(0.85, 0.85, 1.2), "Nose")
	for x in [-0.09, 0.09]:
		PVZArt.sphere(model, 0.035, Vector3(x, 1.85, -0.235), Color("f7f4f5"), Vector3.ONE, "Eye")
		PVZArt.sphere(model, 0.016, Vector3(x, 1.85, -0.267), Color("211824"), Vector3.ONE, "Pupil")
	PVZArt.sphere(model, 0.275, Vector3(0, 1.91, 0.03), hair, Vector3(1.0, 0.58, 1.0), "Hair")
	if kind == "belly":
		# The belly is deliberately far ahead of the collision body: it enters first.
		PVZArt.sphere(model, 0.66, Vector3(0, 1.03, -0.47), shirt, Vector3(1.13, 1.02, 1.15), "BeerBelly")
		PVZArt.box(model, Vector3(0.50, 0.09, 0.05), Vector3(0, 0.73, -1.02), Color("30241f"), false, "Belt")
	elif kind == "grandma":
		PVZArt.sphere(model, 0.31, Vector3(0, 1.84, 0.09), Color("b153a5"), Vector3(1.05, 1.0, 0.8), "Headscarf")
		PVZArt.cylinder(model, 0.025, 1.05, Vector3(0.48, 0.53, -0.12), Color("6a4b34"), Vector3.ZERO, "WalkingStick")
	elif kind == "femboy":
		PVZArt.box(model, Vector3(0.62, 0.28, 0.43), Vector3(0, 0.82, 0), Color("fff2fa"), false, "Skirt")
		for x in [-0.17, 0.17]:
			PVZArt.cylinder(model, 0.122, 0.40, Vector3(x, 0.34, 0), Color("f3a4d0"), Vector3.ZERO, "KneeSocks")
		PVZArt.sphere(model, 0.18, Vector3(0.22, 1.95, 0.02), Color("ff9bd4"), Vector3(0.8, 1.5, 0.8), "HairTuft")
	elif kind == "shop":
		PVZArt.cylinder(model, 0.31, 0.12, Vector3(0, 2.02, 0), Color("4a6655"), Vector3.ZERO, "Cap")
		stolen_box = PVZArt.box(model, Vector3(0.50, 0.38, 0.43), Vector3(0, 1.02, -0.48), Color("b88957"), false, "StolenBox")
		stolen_box.visible = false
	elif kind == "bulk":
		PVZArt.sphere(model, 0.29, Vector3(0, 1.77, 0.12), hair, Vector3(1.05, 1.35, 0.85), "LongHair")
	model.scale.y = height_scale

func build_generated_model() -> void:
	var visual := Node3D.new()
	visual.name = "GeneratedModel"
	model.add_child(visual)
	var character: Node = load("res://assets/characters/%s.glb" % model_kind).instantiate()
	visual.add_child(character)
	# Tripo meshes use Y for height and Z for arm span; face them along local -Z.
	visual.rotation.y = PI / 2.0
	var bounds := AABB()
	var first_mesh := true
	for node in character.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		var relative_transform := visual.global_transform.affine_inverse() * mesh_instance.global_transform
		var mesh_bounds: AABB = relative_transform * mesh_instance.get_aabb()
		bounds = mesh_bounds if first_mesh else bounds.merge(mesh_bounds)
		first_mesh = false
		generated_mesh_count += 1
		apply_ps1_material(mesh_instance)
	var target_height := 1.95
	if model_kind == "grandma":
		target_height = 1.72
	elif model_kind == "femboy":
		target_height = 1.86
	elif model_kind == "shop":
		target_height = 1.90
	var scale_vector := Vector3.ONE * (target_height / bounds.size.y)
	if kind == "belly":
		scale_vector.z *= 1.28
	visual.scale = scale_vector
	var center := bounds.get_center()
	visual.position = Vector3(-center.x * scale_vector.x, -bounds.position.y * scale_vector.y, -center.z * scale_vector.z)
	visual_bounds = AABB(Vector3(bounds.position.x * scale_vector.x, bounds.position.y * scale_vector.y, bounds.position.z * scale_vector.z) + visual.position, bounds.size * scale_vector)
	model_front = -visual_bounds.position.z
	if kind == "shop":
		stolen_box = PVZArt.textured_box(model, Vector3(0.50, 0.38, 0.43), Vector3(0, 1.02, -0.55), "res://assets/textures/cardboard.png", Vector3.ONE, Color.WHITE, false, "StolenBox")
		stolen_box.visible = false

func apply_ps1_material(mesh_instance: MeshInstance3D) -> void:
	var source_material := mesh_instance.get_active_material(0)
	var base_texture: Texture2D = null
	if source_material is StandardMaterial3D:
		base_texture = source_material.albedo_texture
	var retro_material := ShaderMaterial.new()
	retro_material.shader = load("res://assets/shaders/ps1_character.gdshader")
	retro_material.set_shader_parameter("albedo_texture", base_texture)
	retro_material.set_shader_parameter("tint", Color.WHITE)
	mesh_instance.material_override = retro_material

func apply_variant_accessories() -> void:
	match kind:
		"blogger":
			PVZArt.box(model, Vector3(0.13, 0.25, 0.045), Vector3(0.43, 1.43, -0.42), Color("171a20"), false, "BloggerPhone")
			PVZArt.box(model, Vector3(0.10, 0.20, 0.012), Vector3(0.43, 1.43, -0.448), Color("ba4ed0"), false, "PhoneScreen")
		"lost":
			PVZArt.box(model, Vector3(0.48, 0.56, 0.20), Vector3(-0.48, 0.66, 0), Color("d8d1bc"), false, "ShoppingBag")
			PVZArt.label(model, "?", Vector3(0, 2.02, -0.25), 40, 0.004, Color("f4d67d"))
		"silent":
			for x in [-0.26, 0.26]:
				PVZArt.sphere(model, 0.035, Vector3(x, 1.82, -0.04), Color("eeeef2"), Vector3.ONE, "Earbud")
		"returner":
			PVZArt.textured_box(model, Vector3(0.64, 0.48, 0.50), Vector3(0, 1.02, -0.52), "res://assets/textures/cardboard.png", Vector3.ONE, Color.WHITE, false, "ReturnBox")
			PVZArt.box(model, Vector3(0.11, 0.49, 0.51), Vector3(0, 1.02, -0.52), Color("dbcead"), false, "ReturnTape")
		"coupon":
			PVZArt.box(model, Vector3(0.30, 0.42, 0.025), Vector3(-0.40, 1.26, -0.34), Color("f0e5c8"), false, "CouponNotebook")
			var percent := PVZArt.label(model, "%", Vector3(-0.40, 1.28, -0.36), 38, 0.0028, Color("a72c91"))
			percent.rotation.y = PI
		"parent":
			PVZArt.box(model, Vector3(0.46, 0.52, 0.20), Vector3(0.49, 0.68, 0.05), Color("6a9fc0"), false, "ParentBag")
			PVZArt.box(model, Vector3(0.40, 0.46, 0.18), Vector3(-0.49, 0.62, 0.05), Color("d47aab"), false, "ParentBag")
		"manager":
			PVZArt.box(model, Vector3(0.42, 0.56, 0.035), Vector3(0.36, 1.12, -0.38), Color("34313b"), false, "Clipboard")
			PVZArt.box(model, Vector3(0.36, 0.48, 0.012), Vector3(0.36, 1.12, -0.405), Color("e8e3d8"), false, "ClipboardPaper")

func interaction_text() -> String:
	if resolved:
		return ""
	if kind == "grandma":
		return "Поговорить с бабушкой"
	if kind == "lost":
		return "Объяснить, где нужный ПВЗ"
	if kind == "returner":
		return "Оформить возврат / поговорить"
	if kind == "silent":
		return "Посмотреть код / отдать два заказа"
	if kind == "parent":
		return "Заказы %s / отдать быстрее" % order_hint()
	if kind == "femboy":
		return "Заказы %s / отдать / поздороваться" % order_hint()
	if kind == "bulk":
		return "Отдать заказ (%d осталось)" % orders.size()
	return "Заказ %s / отдать / поговорить" % order_hint()

func order_hint() -> String:
	var codes: PackedStringArray = []
	for item in orders:
		if is_instance_valid(item):
			codes.append(item.order_code)
	return ", ".join(codes) if not codes.is_empty() else "нет"

func interact(player: PVZPlayer) -> void:
	if resolved or stun_timer > 0.0:
		return
	if is_instance_valid(player.held_parcel):
		accept_parcel(player, player.held_parcel)
	else:
		game.open_dialogue(self)

func talk() -> String:
	talk_count += 1
	var line := ""
	match kind:
		"rude":
			var lines := ["Где мой заказ? Я уже целую вечность жду!", "Ты кто такой, чтобы меня задерживать?", "Позовите начальника! Я всё снял на видео!"]
			line = lines[(talk_count - 1) % lines.size()]
			scandal = minf(100, scandal + 8)
		"shop":
			var lines := ["А это магазин? А почему нельзя купить?", "Ну а если я прямо сейчас заплачу за чужую коробку?", "Я не уйду без покупки!"]
			line = lines[(talk_count - 1) % lines.size()]
			scandal = minf(100, scandal + 6)
		"grandma":
			var lines := ["Ой, мне ничего не надо. Просто поговорить зашла.", "У соседки, представляешь, тоже интернет появился!", "А погода нынче не как раньше, правда?", "Ну не буду мешать. Пойду, а ты работай."]
			line = lines[mini(talk_count - 1, lines.size() - 1)]
		"belly":
			var lines := ["Красавица, а у вас тут всегда так жарко?", "Может, посылку мне и номерок свой заодно?", "Да ладно, я же просто комплимент!"]
			line = lines[(talk_count - 1) % lines.size()]
			scandal = minf(100, scandal + 10)
		"femboy":
			var lines := ["Привет! У меня сьют и два… аксессуара. Всё оплачено.", "Я адекватный, можешь проверить по очереди.", "Спасибо! Упаковка мне тоже нужна, если что."]
			line = lines[(talk_count - 1) % lines.size()]
		"bulk":
			line = "Да, все %d заказов мои. Начнём, у меня ещё созвон через час." % orders_total
		"blogger":
			var lines := ["Не кричи в кадр! У меня прямой эфир «Капризный клиент»!", "Подписчики, смотрите: коробку ещё не выдали!", "Лайк, если работник обязан выдать заказ за пять секунд!"]
			line = lines[(talk_count - 1) % lines.size()]
			scandal = minf(100, scandal + 9)
		"lost":
			var lines := ["Это ПВЗ на Ленина? А мне на Мира, двенадцать.", "Так мне сюда или на Мира? Карта показывает какой-то кружок.", "Понял, нужный ПВЗ через дорогу. Спасибо, ухожу."]
			line = lines[mini(talk_count - 1, lines.size() - 1)]
		"silent":
			var lines := ["…", "Показывает код заказа на телефоне.", "Кивает и терпеливо ждёт две посылки."]
			line = lines[(talk_count - 1) % lines.size()]
		"returner":
			var lines := ["Хочу вернуть это. Не подошёл цвет коробки.", "А если просто оформить возврат без двадцати вопросов?", "Ладно, возврат принят? Тогда я наконец пойду."]
			line = lines[mini(talk_count - 1, lines.size() - 1)]
		"coupon":
			var lines := ["А промокод на чужой заказ у вас принимают?", "Я заказывала со скидкой, а выдать можно без очереди?", "Если промокода нет, зову начальника по акции!"]
			line = lines[(talk_count - 1) % lines.size()]
			scandal = minf(100, scandal + 7)
		"parent":
			var lines := ["Здравствуйте, два заказа. Дети уже ждут в машине.", "Можно быстрее? Один ребёнок голодный, второй открыл окно.", "Спасибо, главное — не перепутать пакет с игрушками."]
			line = lines[(talk_count - 1) % lines.size()]
		"manager":
			var lines := ["Позовите начальника. Нет, вы не начальник, я по бейджу вижу.", "Я лично знаю владельца всех пунктов выдачи.", "Пока начальник идёт, я составлю жалобу на ожидание жалобы."]
			line = lines[(talk_count - 1) % lines.size()]
			scandal = minf(100, scandal + 10)
	speak(line)
	if kind == "grandma" and talk_count >= 4:
		resolve_customer("talk")
	elif kind == "lost" and talk_count >= 3:
		resolve_customer("talk")
	elif kind == "returner" and talk_count >= 3:
		resolve_customer("return")
	return line

func dialogue_status() -> String:
	if resolved:
		return "РАЗГОВОР ЗАВЕРШЁН"
	if kind == "grandma":
		return "БЕЗ ЗАКАЗА  •  ПРОСТО ПОГОВОРИТЬ"
	if kind == "lost":
		return "БЕЗ ЗАКАЗА  •  ПЕРЕПУТАЛ АДРЕС"
	if kind == "returner":
		return "ВОЗВРАТ  •  БЕЗ ВЫДАЧИ ЗАКАЗА"
	if kind == "silent":
		return "ГОВОРИТ ЖЕСТАМИ  •  ЗАКАЗОВ: %d" % orders.size()
	if kind == "femboy":
		return "АДЕКВАТНЫЙ КЛИЕНТ  •  ЗАКАЗОВ: %d" % orders.size()
	if orders_total > 0:
		return "ЗАКАЗОВ: %d  •  СКАНДАЛ: %d%%" % [orders.size(), int(scandal)]
	return "СКАНДАЛ: %d%%" % int(scandal)

func order_list() -> String:
	if orders.is_empty():
		return "Невыданных заказов не осталось."
	var lines := PackedStringArray()
	for item in orders:
		if is_instance_valid(item):
			var scan_status := "ОТСКАНИРОВАНО" if item.scanned else "НУЖНО СКАНИРОВАНИЕ"
			lines.append("%s  —  %s\n%s" % [item.order_code, item.display_name, scan_status])
	return "\n\n".join(lines)

func accept_parcel(player: PVZPlayer, parcel: PVZParcel) -> void:
	if parcel.owner_id != npc_id:
		scandal = minf(100, scandal + 18)
		speak("Это не мой заказ! Ты вообще смотришь, что делаешь?" if kind != "femboy" else "Кажется, это чужой заказ. Ничего страшного, проверь код.")
		game.reputation = maxi(0, game.reputation - 2)
		return
	if not parcel.scanned:
		speak("Сначала отсканируй мою посылку, ладно?")
		return
	orders.erase(parcel)
	player.held_parcel = null
	player.held_changed.emit("")
	var complaint_line := "Это что за мятая коробка?! Я оставлю жалобу на доставку!"
	if parcel.dented:
		speak(complaint_line if kind != "femboy" else "Коробка заметно мятая. Я всё равно заберу, но оформлю жалобу на доставку.")
	parcel.queue_free()
	game.money += 18
	game.hud.show_hit("ЗАКАЗ ВЫДАН +18 ₽")
	if orders.is_empty():
		resolve_customer("served")
	else:
		speak("Отлично, осталось %d." % orders.size())
	if parcel.dented:
		game.register_damaged_complaint(self, parcel)

func receive_hit(parcel: PVZParcel, impact: float) -> void:
	if resolved:
		return
	var owned := parcel.owner_id == npc_id
	if kind == "grandma":
		speak("Ой-ой! Я же просто поговорить! Лучше скажи что-нибудь доброе.")
		game.reputation = maxi(0, game.reputation - 5)
		return
	if kind == "femboy":
		speak("Хороший бросок! Но сьют лучше не мять, ладно?")
		game.hud.show_hit("СТИЛЬНЫЙ БРОСОК")
		return
	if kind in ["lost", "returner", "silent", "parent"]:
		speak("Зачем товаром? Давайте просто решим вопрос с заказом.")
		game.reputation = maxi(0, game.reputation - 5)
		return
	if can_fight() and not retaliating:
		retaliating = true
		throw_cooldown = 0.9
		game.hud.show_event(display_name.to_upper() + " ОТВЕЧАЕТ НА УДАР!", 2.5)
	hits_received += 1
	stun_timer = 0.55
	var weight_bonus := 1.35 if parcel.parcel_kind == "heavy" else 1.0
	var impact_bonus := clampf(impact / 9.0, 0.75, 1.35)
	var reduction := (46.0 if owned else 27.0) * weight_bonus * impact_bonus
	scandal = maxf(0.0, scandal - reduction)
	game.register_hit(self, owned)
	game.spawn_debris(global_position + Vector3(0, 1.3, 0), Color("ffd45e"))
	model.scale = Vector3(1.08, 0.93, 1.08)
	var tween := create_tween()
	tween.tween_property(model, "scale", Vector3.ONE * (0.90 if kind == "grandma" else 1.0), 0.25)
	var away: Vector3 = (global_position - game.player.global_position).normalized()
	velocity += away * 2.4 + Vector3.UP * 1.2
	if hits_received >= required_hits or scandal <= 0.0:
		resolve_customer("combat")
	else:
		speak("Ладно! Ладно! Не надо больше товаром!" if owned else "Ты что творишь?!")

func resolve_customer(reason: String) -> void:
	if resolved:
		return
	resolved = true
	following_player = false
	retaliating = false
	state = "leaving"
	target = Vector3(0, 0, 5.65)
	name_label.text = display_name + "\nУСПОКОЕН" if reason == "combat" else display_name + "\nГОТОВО"
	game.on_customer_resolved(self, reason)

func escape() -> void:
	if resolved:
		return
	resolved = true
	following_player = false
	retaliating = false
	state = "leaving"
	target = Vector3(0, 0, 5.65)
	game.on_customer_escaped(self)

func _physics_process(delta: float) -> void:
	if not game.is_playing():
		return
	age += delta
	anim_time += delta
	voice_timer = maxf(0.0, voice_timer - delta)
	penalty_timer = maxf(0.0, penalty_timer - delta)
	stun_timer = maxf(0.0, stun_timer - delta)
	melee_cooldown = maxf(0.0, melee_cooldown - delta)
	throw_cooldown = maxf(0.0, throw_cooldown - delta)
	attack_animation = maxf(0.0, attack_animation - delta)
	if stun_timer <= 0.0:
		update_ai(delta)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = -0.2
	move_and_slide()
	velocity.x = move_toward(velocity.x, 0, delta * 3.0)
	velocity.z = move_toward(velocity.z, 0, delta * 3.0)
	model.position.y = sin(anim_time * 2.4) * 0.018
	if state == "angry":
		model.rotation.z = sin(anim_time * 12.0) * 0.035
	else:
		model.rotation.z = 0.0
	model.rotation.x = -sin(attack_animation / 0.32 * PI) * 0.24 if attack_animation > 0.0 else 0.0
	update_label()
	if resolved and global_position.z > 5.45:
		queue_free()

func update_ai(_delta: float) -> void:
	if resolved:
		move_toward_target(2.1)
		return
	if state == "entering":
		state = "waiting"
		if kind == "belly":
			speak("О, какая тут у вас… выдача.")
		else:
			talk()
	if state == "stealing":
		target = Vector3(0, 0, 5.65)
		move_toward_target(1.85)
		if global_position.z > 5.35:
			game.reputation = maxi(0, game.reputation - 12)
			escape()
		return
	var should_follow: bool = game.is_player_away_from_counter() or retaliating
	if should_follow:
		following_player = true
		if not chase_announced:
			chase_announced = true
			game.hud.show_event(display_name.to_upper() + " ИДЁТ ЗА ТОБОЙ", 2.5)
		var lane := Vector3((queue_slot % 3 - 1) * 0.62, 0, 0.82 + (queue_slot / 3) * 0.55)
		target = game.player.global_position + game.player.global_transform.basis * lane
		var chase_speed := 2.45 if kind == "belly" else (2.25 if kind == "grandma" else 2.9)
		move_toward_target(chase_speed)
		update_retaliation()
		return
	if following_player:
		following_player = false
		target = queue_position()
		state = "angry" if scandal >= 65.0 else "waiting"
	move_toward_target(1.55 if kind != "belly" else 1.25)
	update_retaliation()
	if queue_slot != 0:
		return
	if kind == "shop" and age > 15.0:
		state = "stealing"
		stolen_box.visible = true
		speak("Раз это не магазин, я просто возьму коробку на память!")
		return
	var scandal_rate := 0.0
	match kind:
		"rude": scandal_rate = 1.15
		"shop": scandal_rate = 0.65
		"belly": scandal_rate = 1.45
		"bulk": scandal_rate = 0.18
		"blogger": scandal_rate = 1.30
		"coupon": scandal_rate = 0.90
		"parent": scandal_rate = 0.25
		"manager": scandal_rate = 1.50
	scandal = minf(100.0, scandal + scandal_rate * get_physics_process_delta_time())
	if scandal >= 65.0:
		state = "angry"
		if voice_timer <= 0.0:
			voice_timer = 6.0
			if kind == "belly":
				speak("Да ты просто стесняешься! Иди сюда, красавица!")
			elif kind == "shop":
				speak("Почему здесь товары, если их нельзя купить?!")
			elif kind == "blogger":
				speak("ВСЕ ВИДЕЛИ? ЭТО УЖЕ ДЕСЯТЬ СЕКУНД БЕЗ ЗАКАЗА!")
			elif kind == "coupon":
				speak("ГДЕ МОЙ ПРОМОКОД И ГДЕ МОЯ ПОСЫЛКА?!")
			elif kind == "manager":
				speak("НАЧАЛЬНИКА! ЖИВО! Я СЧИТАЮ ДО ТРЁХ!")
			elif kind == "parent":
				speak("У меня дети в машине! Можно уже мои два заказа?!")
			else:
				speak("ГДЕ МОЙ ЗАКАЗ?! Я ЖДУ УЖЕ ЦЕЛУЮ ВЕЧНОСТЬ!")
	if scandal >= 99.0 and penalty_timer <= 0.0:
		penalty_timer = 6.0
		game.reputation = maxi(0, game.reputation - 4)
		game.hud.show_event("ЖАЛОБА! РЕПУТАЦИЯ ПАДАЕТ", 2.5)

func queue_position() -> Vector3:
	return Vector3((queue_slot % 2) * 0.35, 0, 1.15 + queue_slot * 1.05)

func can_fight() -> bool:
	return kind in ["rude", "shop", "belly", "bulk", "blogger", "coupon", "manager"]

func update_retaliation() -> void:
	if resolved or not can_fight() or not game.player.controls_active:
		return
	var enraged_chase := following_player and scandal >= 90.0
	if not retaliating and not enraged_chase:
		return
	var difference: Vector3 = game.player.global_position - global_position
	var distance := difference.length()
	if distance <= 1.65:
		if melee_cooldown <= 0.0:
			melee_cooldown = 1.25
			attack_animation = 0.32
			var damage := 14 if kind in ["belly", "manager"] else 10
			game.player.take_damage(damage, global_position + Vector3.UP, self)
	elif distance <= 11.0 and throw_cooldown <= 0.0:
		throw_parcel_at_player()

func throw_parcel_at_player() -> void:
	if resolved or not game.is_playing():
		return
	throw_cooldown = 3.4
	attack_animation = 0.32
	npc_throws += 1
	var target_position: Vector3 = game.player.global_position + Vector3(0, 1.0, 0)
	var flat_direction := target_position - global_position
	flat_direction.y = 0.0
	if flat_direction.length() > 0.01:
		look_at(global_position + flat_direction.normalized(), Vector3.UP)
	var origin := global_position + Vector3(0, 1.35, 0) + flat_direction.normalized() * 0.68
	var parcel: PVZParcel = game.spawn_parcel("ОТВЕТ-%d" % npc_throws, "npc_attack", "box", origin)
	parcel.npc_projectile = true
	parcel.projectile_lifetime = 12.0
	var difference := target_position - origin
	var horizontal_distance := Vector2(difference.x, difference.z).length()
	var flight_time := clampf(horizontal_distance / 8.5, 0.32, 1.05)
	var projectile_velocity := Vector3(
		difference.x / flight_time,
		(difference.y + 0.5 * 18.0 * flight_time * flight_time) / flight_time,
		difference.z / flight_time
	)
	parcel.release_item(origin, Vector3.ZERO, projectile_velocity)
	parcel.mark_thrown(self)

func routed_target(destination: Vector3) -> Vector3:
	var result := Vector3(destination.x, global_position.y, destination.z)
	# Walk around the counter instead of pushing against its collision box.
	if global_position.z > 0.55 and destination.z < -0.75:
		if absf(global_position.x) < 2.55:
			return Vector3(2.75, global_position.y, 0.75)
		if global_position.z > -0.95:
			return Vector3(2.75, global_position.y, -1.05)
	elif global_position.z < -0.55 and destination.z > 0.55:
		if absf(global_position.x) < 2.55:
			return Vector3(2.75, global_position.y, -0.95)
		if global_position.z < 0.75:
			return Vector3(2.75, global_position.y, 0.80)
	# The street and the shop are connected by one real central doorway.
	if destination.z > 5.10 and global_position.z < 5.10:
		if absf(global_position.x) > 0.55 and global_position.z > 3.55:
			return Vector3(0, global_position.y, 4.0)
		return Vector3(0, global_position.y, 4.05 if global_position.z < 3.90 else 5.45)
	if destination.z < 4.85 and global_position.z > 4.85:
		if absf(global_position.x) > 0.55 and global_position.z < 5.80:
			return Vector3(0, global_position.y, 5.45)
		return Vector3(0, global_position.y, 5.45 if global_position.z > 5.50 else 4.10)
	return result

func move_toward_target(move_speed: float) -> void:
	var routed := routed_target(target)
	var flat_target := Vector3(routed.x, global_position.y, routed.z)
	var difference := flat_target - global_position
	if difference.length() > 0.12:
		var direction := difference.normalized()
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		var look_target := global_position + direction
		look_at(look_target, Vector3.UP)
	else:
		velocity.x = 0.0
		velocity.z = 0.0

func update_label() -> void:
	if resolved:
		return
	var status := ""
	if kind == "bulk":
		status = "\nЗАКАЗОВ: %d  •  СКАНДАЛ %d%%" % [orders.size(), int(scandal)]
	elif kind not in ["grandma", "femboy", "lost", "returner", "silent"]:
		status = "\nСКАНДАЛ %d%%" % int(scandal)
	if following_player:
		status += "\nПРЕСЛЕДУЕТ ТЕБЯ"
	name_label.text = display_name + status
	name_label.modulate = Color("ff829a") if scandal >= 65 or retaliating else Color("f7e9ff")

func speak(text: String) -> void:
	current_dialogue = text
	game.announce(text, display_name, 4.5)
	game.play_voice(voice_kind, text, voice)
