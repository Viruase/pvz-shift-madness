extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const WorldScript = preload("res://scripts/world_builder.gd")
const ParcelScript = preload("res://scripts/parcel.gd")
const HUDScript = preload("res://scripts/hud.gd")
const CustomerScript = preload("res://scripts/customer.gd")
const DeliveryVanScript = preload("res://scripts/delivery_van.gd")
const RetroRendererScript = preload("res://scripts/retro_renderer.gd")

var world: PVZWorld
var player: PVZPlayer
var hud: PVZHUD
var menu_camera: Camera3D
var entities: Node3D
var effects: Node3D
var state := "title"
var shift_seconds := 480.0
var shift_length := 480.0
var money := 0
var reputation := 100
var served := 0
var goal := 6
var hits := 0
var scans := 0
var throws := 0
var day := 1
var hud_tick := 0.0
var parcels: Array[PVZParcel] = []
var rng := RandomNumberGenerator.new()
var customers: Array[PVZCustomer] = []
var schedule: Array[String] = []
var spawn_serial := 0
var spawn_timer := 0.0
var queue_tick := 0.0
var last_bulk_day := -99
var best_money := 0
var music: AudioStreamPlayer
var sensitivity_setting := 0.0022
var dialogue_customer: Node3D
var courier_relationship := 45
var damaged_stock := 0
var packaging_complaints := 0
var voice_manifest: Dictionary = {}
var custom_music_title := ""
var delivery_schedule: Array[float] = [20.0, 200.0, 360.0]
var delivery_index := 0
var deliveries_completed := 0
var delivery_total_received := 0
var active_delivery: PVZDeliveryVan

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	load_profile()
	load_voice_manifest()
	register_inputs()
	world = WorldScript.new()
	world.game = self
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	entities = Node3D.new()
	entities.name = "Entities"
	entities.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(entities)
	effects = Node3D.new()
	effects.name = "Effects"
	add_child(effects)
	player = PlayerScript.new()
	player.game = self
	player.position = Vector3(0, 0.06, -2.75)
	player.rotation.y = PI
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.sensitivity = sensitivity_setting
	add_child(player)
	player.prompt_changed.connect(func(text: String): hud.set_prompt(text))
	player.held_changed.connect(func(text: String): hud.set_held(text))
	player.health_changed.connect(func(value: int, maximum: int): hud.set_health(value, maximum))
	menu_camera = Camera3D.new()
	menu_camera.position = Vector3(4.4, 2.65, 3.8)
	menu_camera.fov = 66
	add_child(menu_camera)
	menu_camera.look_at(Vector3(-0.8, 1.1, -1.5))
	var retro_renderer := RetroRendererScript.new()
	add_child(retro_renderer)
	hud = HUDScript.new()
	hud.game = self
	add_child(hud)
	setup_audio()
	spawn_initial_parcels()
	show_title()
	var args := OS.get_cmdline_user_args()
	if "--autoplay" in args or "--self-test" in args:
		start_shift()
	if "--capture" in args or "--self-test" in args:
		var runner = load("res://tests/test_runner.gd").new()
		runner.game = self
		add_child(runner)

func register_inputs() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT],
		"jump": [KEY_SPACE],
		"interact": [KEY_E],
		"scan": [KEY_Q]
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	for pair in [["melee", MOUSE_BUTTON_LEFT], ["throw_item", MOUSE_BUTTON_RIGHT]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
		var event := InputEventMouseButton.new()
		event.button_index = pair[1]
		InputMap.action_add_event(pair[0], event)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if state == "dialogue":
			close_dialogue()
		elif state in ["playing", "paused"]:
			toggle_pause()

func _process(delta: float) -> void:
	if state != "playing":
		return
	shift_seconds = maxf(0.0, shift_seconds - delta)
	if shift_seconds <= 0.0:
		finish_shift()
	elif reputation <= 0:
		finish_shift(true, "reputation")
	elif player.health <= 0:
		finish_shift(true, "health")
	if state != "playing":
		return
	update_delivery_schedule()
	spawn_timer -= delta
	if spawn_serial < schedule.size() and spawn_timer <= 0.0:
		spawn_customer(schedule[spawn_serial])
		spawn_timer = 24.0
	queue_tick -= delta
	if queue_tick <= 0.0:
		queue_tick = 0.35
		refresh_queue()
	hud_tick -= delta
	if hud_tick <= 0.0:
		hud_tick = 0.10
		hud.set_stats(shift_seconds, money, reputation, served, goal)
		hud.set_delivery(delivery_status())
		hud.set_courier(courier_relationship)

func is_playing() -> bool:
	return state == "playing"

func player_distance_from_counter() -> float:
	var offset := player.global_position - Vector3(0, player.global_position.y, -0.25)
	return Vector2(offset.x, offset.z).length()

func is_player_away_from_counter() -> bool:
	return player_distance_from_counter() > 4.25

func on_player_damaged(amount: int, attacker: Node = null) -> void:
	play_sfx("hit")
	hud.flash_damage()
	var attacker_name := "КЛИЕНТ"
	if attacker is PVZCustomer:
		attacker_name = attacker.display_name.to_upper()
	hud.show_hit("-%d HP  •  %s" % [amount, attacker_name])

func open_dialogue(customer: Node3D) -> void:
	if state != "playing" or not is_instance_valid(customer) or customer.resolved:
		return
	dialogue_customer = customer
	state = "dialogue"
	player.set_active(false)
	if customer.current_dialogue.is_empty():
		customer.talk()
	hud.show_dialogue(customer)

func dialogue_action(action: String) -> void:
	if state != "dialogue" or not is_instance_valid(dialogue_customer):
		return
	if dialogue_customer is PVZCourier:
		var line: String = dialogue_customer.dialogue_action(action)
		hud.update_dialogue(dialogue_customer, line)
	elif action == "orders":
		hud.update_dialogue(dialogue_customer, dialogue_customer.order_list())
	elif action == "talk":
		var line: String = dialogue_customer.talk()
		hud.update_dialogue(dialogue_customer, line)

func close_dialogue() -> void:
	if state != "dialogue":
		return
	dialogue_customer = null
	hud.close_dialogue()
	state = "playing"
	player.set_active(true)

func start_shift() -> void:
	get_tree().paused = false
	dialogue_customer = null
	state = "playing"
	shift_seconds = shift_length
	money = 0
	reputation = 100
	served = 0
	hits = 0
	scans = 0
	throws = 0
	damaged_stock = 0
	packaging_complaints = 0
	spawn_serial = 0
	spawn_timer = 1.0
	delivery_index = 0
	deliveries_completed = 0
	delivery_total_received = 0
	if is_instance_valid(active_delivery):
		active_delivery.queue_free()
	active_delivery = null
	world.delivery_receiver.reset_receiver()
	for child in entities.get_children():
		child.queue_free()
	parcels.clear()
	customers.clear()
	schedule.clear()
	if day == 1:
		schedule.assign(["rude", "shop", "grandma", "belly", "femboy", "blogger", "lost", "silent", "returner", "coupon", "parent", "manager"])
	else:
		var pool := ["rude", "shop", "grandma", "belly", "femboy", "blogger", "lost", "silent", "returner", "coupon", "parent", "manager", "rude", "blogger"]
		for i in range(12):
			schedule.append(pool[rng.randi_range(0, pool.size() - 1)])
		if day >= 3 and day - last_bulk_day >= 4 and rng.randf() < 0.18:
			schedule[rng.randi_range(3, 11)] = "bulk"
			last_bulk_day = day
	goal = schedule.size()
	player.held_parcel = null
	player.position = Vector3(0, 0.06, -2.75)
	player.rotation = Vector3(0, PI, 0)
	player.camera.rotation = Vector3.ZERO
	player.camera.current = true
	player.reset_for_shift()
	player.set_active(true)
	hud.show_game()
	hud.set_held("")
	hud.set_prompt("")
	hud.show_event("СМЕНА %d — ПВЗ ОТКРЫТ" % day, 3.0)
	announce("Начальник", "Смена восемь минут. Разгружай три фургона и не забывай поговорить с курьером: флирт сохраняет коробки целыми.", 6.0)
	hud.set_courier(courier_relationship)
	spawn_initial_parcels()

func show_title() -> void:
	get_tree().paused = false
	dialogue_customer = null
	state = "title"
	player.set_active(false)
	menu_camera.current = true
	hud.show_title()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func toggle_pause() -> void:
	save_profile()
	if state == "playing":
		state = "paused"
		player.set_active(false)
		get_tree().paused = true
		hud.show_pause(true)
	elif state == "paused":
		get_tree().paused = false
		state = "playing"
		player.set_active(true)
		hud.show_pause(false)

func finish_shift(failed: bool = false, failure_reason: String = "reputation") -> void:
	if state == "ended":
		return
	state = "ended"
	dialogue_customer = null
	player.set_active(false)
	var bonus := 0 if failed else reputation * 3 + served * 75 + hits * 5
	money += bonus
	best_money = maxi(best_money, money)
	var stats := ""
	if failed:
		stats = "Сотрудник не выдержал ответных ударов — смена прервана.\n\n" if failure_reason == "health" else "Слишком много жалоб — ПВЗ временно закрыт.\n\n"
	stats += "Обслужено и успокоено: %d\nДоставки разгружены: %d/3\nТоваров принято: %d\nСканирований: %d\nУбедительных ударов: %d\nЖалоб на упаковку: %d\nОтношения с курьером: %d%%\nРепутация: %d%%\n\nЗаработано: %d ₽\nРекорд: %d ₽" % [served, deliveries_completed, delivery_total_received, scans, hits, packaging_complaints, courier_relationship, reputation, money, best_money]
	hud.show_end(stats, failed)
	play_sfx("end")
	if not failed:
		day += 1
	save_profile()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func spawn_initial_parcels() -> void:
	var kinds := ["box", "soft", "heavy", "fragile", "box", "soft", "box", "toy", "suit", "box", "soft", "heavy"]
	for i in range(kinds.size()):
		var parcel := ParcelScript.new()
		parcel.game = self
		parcel.order_code = "%s-%03d" % [char(65 + i % 3), 101 + i]
		parcel.owner_id = "stock"
		parcel.parcel_kind = kinds[i]
		parcel.position = Vector3(-4.5 + (i % 4) * 0.82, 0.45 + (i / 4) * 0.56, -3.85)
		parcel.rotation.y = (i % 3) * 0.15
		entities.add_child(parcel)
		parcels.append(parcel)

func spawn_customer(kind: String, force: bool = false) -> PVZCustomer:
	if kind == "bulk" and not force and day == 1:
		return null
	var customer := CustomerScript.new()
	customer.game = self
	customer.kind = kind
	customer.npc_id = "day%d_npc%d" % [day, spawn_serial + 1]
	customer.position = Vector3(0, 0.06, 5.35)
	customer.queue_slot = mini(spawn_serial, 3)
	entities.add_child(customer)
	customers.append(customer)
	play_sfx("door")
	spawn_serial += 1
	var order_count := 1
	match kind:
		"shop", "grandma", "lost", "returner": order_count = 0
		"femboy": order_count = 3
		"silent", "parent": order_count = 2
		"bulk": order_count = rng.randi_range(40, 48)
	customer.orders_total = order_count
	for i in range(order_count):
		var item_kind := "box"
		if kind == "femboy":
			item_kind = "suit" if i == 0 else "toy"
		elif kind == "belly":
			item_kind = "heavy"
		elif kind == "rude" and spawn_serial % 2 == 0:
			item_kind = "soft"
		elif kind == "coupon":
			item_kind = "fragile"
		elif kind == "parent" and i == 0:
			item_kind = "soft"
		elif kind == "manager":
			item_kind = "heavy"
		elif kind == "bulk" and i % 7 == 0:
			item_kind = "fragile"
		var pos: Vector3
		if kind == "bulk":
			pos = Vector3(-5.0 + (i % 10) * 1.05, 0.38 + (i / 10) * 0.52, -3.75)
		else:
			pos = Vector3(2.4 + (i % 3) * 0.75, 0.42 + (i / 3) * 0.48, -3.55 + (spawn_serial % 2) * 0.62)
		var damaged_order := damaged_stock > 0 and item_kind != "toy"
		var parcel := spawn_parcel("%s-%03d" % [char(67 + spawn_serial % 20), 200 + i], customer.npc_id, item_kind, pos, damaged_order)
		if parcel.dented:
			damaged_stock = maxi(0, damaged_stock - 1)
		customer.orders.append(parcel)
	if kind == "bulk":
		play_sfx("event")
		hud.show_event("РЕДКОЕ СОБЫТИЕ: %d ЗАКАЗОВ У ОДНОЙ КЛИЕНТКИ!" % order_count, 6.0)
	return customer

func refresh_queue() -> void:
	var slot := 0
	for customer in customers:
		if not is_instance_valid(customer) or customer.resolved:
			continue
		customer.queue_slot = slot
		customer.target = customer.queue_position()
		slot += 1

func on_customer_resolved(customer: PVZCustomer, reason: String) -> void:
	served += 1
	money += 80
	if reason == "combat":
		money += 40
		reputation = mini(100, reputation + 1)
		announce("Клиент %s прекратил скандал и больше не мешает смене." % customer.display_name, "Итог конфликта")
	else:
		reputation = mini(100, reputation + 3)
		if reason == "return":
			announce("Возврат оформлен. Клиент наконец выбрал, что оставить.", "ПВЗ")
		else:
			announce("Клиент обслужен. Иногда всё-таки можно обойтись без летающих коробок.", "ПВЗ")
	if served >= goal and deliveries_completed >= 3:
		shift_seconds = minf(shift_seconds, 4.0)

func on_customer_escaped(customer: PVZCustomer) -> void:
	reputation = maxi(0, reputation - 8)
	announce("Клиент %s ушёл недовольным. Репутация ПВЗ пострадала." % customer.display_name, "Жалоба")

func spawn_parcel(code: String, owner: String, kind: String, pos: Vector3, dented: bool = false) -> PVZParcel:
	var parcel := ParcelScript.new()
	parcel.game = self
	parcel.order_code = code
	parcel.owner_id = owner
	parcel.parcel_kind = kind
	parcel.dented = dented
	parcel.position = pos
	entities.add_child(parcel)
	parcels.append(parcel)
	return parcel

func update_delivery_schedule() -> void:
	if delivery_index >= delivery_schedule.size() or is_instance_valid(active_delivery):
		return
	var elapsed := shift_length - shift_seconds
	if elapsed >= delivery_schedule[delivery_index]:
		start_delivery(delivery_index)

func start_delivery(index: int) -> void:
	if index < 0 or index >= delivery_schedule.size() or is_instance_valid(active_delivery):
		return
	active_delivery = DeliveryVanScript.new()
	active_delivery.game = self
	active_delivery.delivery_index = index
	world.add_child(active_delivery)
	delivery_index = maxi(delivery_index, index + 1)
	hud.show_event("ДОСТАВКА %d/3 — ФУРГОН ПОДЪЕЗЖАЕТ" % [index + 1], 4.0)
	play_sfx("event")

func on_delivery_van_arrived(van: PVZDeliveryVan) -> void:
	if van != active_delivery:
		return
	world.delivery_receiver.set_progress(0, van.total_cargo, true)
	hud.show_event("ФУРГОН НА УЛИЦЕ — КУРЬЕР ЖДЁТ У ДВЕРИ", 6.0)
	announce("Я привёз %d коробок. Подойди ко мне поговорить, а товары бери у грузовой двери." % van.total_cargo, "Курьер Алексей", 6.0)
	van.courier.speak("Привет! Я Алексей. Подойди пообщаться, пока я не уехал.")

func on_delivery_pickup(van: PVZDeliveryVan, parcel: PVZParcel) -> void:
	if van != active_delivery:
		return
	world.delivery_receiver.set_progress(van.received, van.total_cargo, true)
	hud.show_hit("ВЗЯТО ИЗ ФУРГОНА: " + parcel.order_code)
	announce("Отнеси %s на паллет «Приёмка» у левых стеллажей." % parcel.order_code, "Разгрузка", 3.0)

func receive_delivery(player: PVZPlayer) -> void:
	if not is_instance_valid(player.held_parcel):
		return
	var parcel := player.held_parcel as PVZParcel
	if parcel == null or not parcel.owner_id.begins_with("delivery"):
		return
	var owner := parcel.owner_id
	player.held_parcel = null
	player.held_changed.emit("")
	var was_dented := parcel.dented
	parcel.queue_free()
	if was_dented:
		damaged_stock += 1
	delivery_total_received += 1
	money += 6
	play_sfx("scan")
	hud.show_hit("ПРИНЯТО МЯТЫМ • ЖДИ ЖАЛОБУ" if was_dented else "ТОВАР ПРИНЯТ +6 ₽")
	if is_instance_valid(active_delivery) and active_delivery.state == "waiting" and owner == "delivery%d" % active_delivery.delivery_index:
		active_delivery.mark_received()
		if active_delivery.state == "waiting":
			announce("Принято %d из %d. Продолжай разгрузку." % [active_delivery.received, active_delivery.total_cargo], "Приёмка", 2.5)
	else:
		announce("Поздняя коробка принята без премии за полную разгрузку.", "Приёмка", 3.0)

func on_delivery_completed(van: PVZDeliveryVan) -> void:
	if van != active_delivery:
		return
	deliveries_completed += 1
	resolve_courier_visit(van)
	money += 40
	world.delivery_receiver.reset_receiver()
	hud.show_event("ДОСТАВКА %d/3 РАЗГРУЖЕНА • ПРЕМИЯ +40 ₽" % [van.delivery_index + 1], 5.0)
	announce("Всё принял, поехал дальше. Премия за разгрузку уже начислена!", "Водитель", 4.0)
	play_sfx("end")
	if served >= goal and deliveries_completed >= 3:
		shift_seconds = minf(shift_seconds, 4.0)

func on_delivery_incomplete(van: PVZDeliveryVan, missing: int) -> void:
	if van != active_delivery:
		return
	resolve_courier_visit(van)
	var penalty := mini(12, missing * 2)
	reputation = maxi(0, reputation - penalty)
	world.delivery_receiver.reset_receiver()
	hud.show_event("ФУРГОН УЕХАЛ • НЕ ПРИНЯТО: %d" % missing, 5.0)
	announce("Не успел всё разгрузить. Репутация снижена на %d%%." % penalty, "Начальник", 5.0)

func courier_dialogue_action(courier: PVZCourier, action: String) -> String:
	match action:
		"flirt":
			if courier.flirted:
				return "Ты уже пофлиртовал со мной в этот приезд. Давай не будем спешить."
			courier.flirted = true
			courier_relationship = mini(100, courier_relationship + 20)
			save_profile()
			hud.set_courier(courier_relationship)
			hud.show_event("ФЛИРТ УДАЛСЯ • ОТНОШЕНИЯ +20", 3.0)
			return "Ой, ну ты умеешь поднять настроение. Для тебя коробки буду беречь особенно."
		"rude":
			if courier.insulted:
				return "Я всё услышал. Больше грубить не обязательно."
			courier.insulted = true
			courier_relationship = maxi(0, courier_relationship - 15)
			save_profile()
			hud.set_courier(courier_relationship)
			return "Понятно. Тогда не удивляйся, если следующие коробки будут мятыми."
		"talk":
			if not courier.chatted:
				courier.chatted = true
				courier_relationship = mini(100, courier_relationship + 2)
				save_profile()
				hud.set_courier(courier_relationship)
			return courier.talk()
	return "Ладно, мне пора к машине."

func resolve_courier_visit(van: PVZDeliveryVan) -> void:
	if not is_instance_valid(van.courier) or van.courier.flirted:
		return
	courier_relationship = maxi(0, courier_relationship - 12)
	save_profile()
	hud.set_courier(courier_relationship)
	if courier_relationship < 40:
		hud.show_event("КУРЬЕР ОБИДЕЛСЯ • СЛЕДУЮЩИЕ КОРОБКИ БУДУТ МЯТЫМИ", 5.0)
	else:
		announce("Ты не уделил курьеру внимания. Отношения снизились на 12.", "Курьер Алексей", 4.0)

func register_damaged_complaint(customer: PVZCustomer, parcel: PVZParcel) -> void:
	packaging_complaints += 1
	reputation = maxi(0, reputation - 6)
	hud.show_event("ЖАЛОБА: МЯТАЯ УПАКОВКА • РЕПУТАЦИЯ −6", 4.0)
	announce("Коробка %s приехала мятой. Это жалоба на доставку!" % parcel.order_code, customer.display_name, 5.0)
	play_sfx("event")

func on_delivery_van_gone(van: PVZDeliveryVan) -> void:
	if van == active_delivery:
		active_delivery = null
		world.delivery_receiver.reset_receiver()

func on_delivery_parcel_lost(parcel: PVZParcel) -> void:
	if is_instance_valid(active_delivery) and active_delivery.state == "waiting" and parcel.owner_id == "delivery%d" % active_delivery.delivery_index:
		active_delivery.cargo_remaining = mini(active_delivery.total_cargo - active_delivery.received, active_delivery.cargo_remaining + 1)
		hud.show_event("ХРУПКИЙ ТОВАР РАЗБИТ — В ФУРГОНЕ ЕСТЬ ЗАМЕНА", 4.0)

func delivery_status() -> String:
	if is_instance_valid(active_delivery):
		match active_delivery.state:
			"driving_in":
				return "ДОСТАВКА %d/3\nФургон подъезжает" % [active_delivery.delivery_index + 1]
			"waiting":
				return "РАЗГРУЗКА %d/%d\nФургон через %d c" % [active_delivery.received, active_delivery.total_cargo, int(ceil(active_delivery.wait_timer))]
			"leaving":
				return "ДОСТАВКИ %d/3\nФургон уезжает" % deliveries_completed
	if delivery_index < delivery_schedule.size():
		var elapsed := shift_length - shift_seconds
		var left := maxi(0, int(ceil(delivery_schedule[delivery_index] - elapsed)))
		return "ДОСТАВКИ %d/3\nСледующая %02d:%02d" % [deliveries_completed, left / 60, left % 60]
	return "ДОСТАВКИ %d/3\nВсе фургоны приехали" % deliveries_completed

func announce(text: String, speaker: String = "ПВЗ", duration: float = 4.0) -> void:
	if is_instance_valid(hud):
		hud.announce(speaker, text, duration)

func on_scan(_parcel: PVZParcel) -> void:
	if _parcel.get_meta("rewarded_scan", false):
		announce("Товар %s уже отсканирован." % _parcel.order_code, "Сканер", 2.0)
		return
	_parcel.set_meta("rewarded_scan", true)
	play_sfx("scan")
	scans += 1
	money += 3
	announce("Товар %s принят. Можно выдавать или использовать как аргумент." % _parcel.order_code, "Сканер", 2.5)
	hud.show_hit("СКАН +3 ₽")

func on_throw(_parcel: PVZParcel) -> void:
	play_sfx("throw")
	throws += 1

func register_hit(_npc: Node, owned: bool) -> void:
	play_sfx("hit")
	hits += 1
	money += 12 if owned else 5
	hud.show_hit("СВОИМ ЖЕ ТОВАРОМ! +12 ₽" if owned else "УБЕДИТЕЛЬНО! +5 ₽")

func load_voice_manifest() -> void:
	if not FileAccess.file_exists("res://assets/audio/voice_manifest.json"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/voice_manifest.json"))
	if parsed is Dictionary:
		voice_manifest = parsed

func play_voice(kind: String, text: String, speaker: AudioStreamPlayer3D) -> void:
	if not is_instance_valid(speaker) or not voice_manifest.has(kind):
		return
	var lines: Dictionary = voice_manifest[kind]
	if not lines.has(text):
		return
	var path: String = lines[text]
	if ResourceLoader.exists(path):
		speaker.stream = load(path)
		speaker.play()

func setup_audio() -> void:
	music = AudioStreamPlayer.new()
	music.bus = "Master"
	music.volume_db = -19.0
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	var stream: AudioStream = null
	var music_dir := OS.get_executable_path().get_base_dir().path_join("music")
	if OS.has_feature("editor"):
		music_dir = ProjectSettings.globalize_path("res://music")
	DirAccess.make_dir_recursive_absolute(music_dir)
	for file_name in ["background.mp3", "background.ogg", "background.wav"]:
		var path := music_dir.path_join(file_name)
		if not FileAccess.file_exists(path):
			continue
		match file_name.get_extension():
			"mp3": stream = AudioStreamMP3.load_from_file(path)
			"ogg": stream = AudioStreamOggVorbis.load_from_file(path)
			"wav": stream = AudioStreamWAV.load_from_file(path)
		if stream != null:
			custom_music_title = file_name
			break
	if stream == null:
		stream = load("res://assets/audio/ambience.wav")
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	elif stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamOggVorbis:
		stream.loop = true
	music.stream = stream
	add_child(music)
	music.play()

func play_sfx(sound_name: String) -> void:
	var path := "res://assets/audio/%s.wav" % sound_name
	if not ResourceLoader.exists(path):
		return
	var audio := AudioStreamPlayer.new()
	audio.bus = "SFX"
	audio.stream = load(path)
	audio.volume_db = -7.0
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func load_profile() -> void:
	var config := ConfigFile.new()
	if config.load("user://profile.cfg") != OK:
		return
	day = clampi(int(config.get_value("progress", "day", 1)), 1, 999)
	last_bulk_day = clampi(int(config.get_value("progress", "last_bulk_day", -99)), -99, 999)
	best_money = maxi(0, int(config.get_value("progress", "best_money", 0)))
	courier_relationship = clampi(int(config.get_value("progress", "courier_relationship", 45)), 0, 100)
	sensitivity_setting = clampf(float(config.get_value("settings", "sensitivity", 0.0022)), 0.0005, 0.004)
	var voice_db := clampf(float(config.get_value("settings", "voice_db", -3.0)), -60.0, 6.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), voice_db)

func save_profile() -> void:
	var config := ConfigFile.new()
	config.set_value("meta", "version", 1)
	config.set_value("progress", "day", day)
	config.set_value("progress", "last_bulk_day", last_bulk_day)
	config.set_value("progress", "best_money", best_money)
	config.set_value("progress", "courier_relationship", courier_relationship)
	if is_instance_valid(player):
		sensitivity_setting = player.sensitivity
	config.set_value("settings", "sensitivity", sensitivity_setting)
	config.set_value("settings", "voice_db", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Voice")))
	config.save("user://profile.cfg")

func spawn_debris(pos: Vector3, color: Color) -> void:
	for i in range(8):
		var shard := PVZArt.box(effects, Vector3(0.09, 0.07, 0.08), pos, color, false, "Debris")
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(shard, "position", pos + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(0.2, 0.9), rng.randf_range(-0.7, 0.7)), 0.45)
		tween.tween_property(shard, "scale", Vector3.ONE * 0.05, 0.8)
		tween.chain().tween_callback(shard.queue_free)
