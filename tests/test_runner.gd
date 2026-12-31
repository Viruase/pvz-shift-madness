extends Node

var game: Node3D
var output_dir := ""
var failures: Array[String] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	output_dir = ProjectSettings.globalize_path("res://../../verification")
	DirAccess.make_dir_recursive_absolute(output_dir)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures.append(message)
		push_error("FAIL: " + message)

func frames(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame

func capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := output_dir.path_join(name + ".png")
	var result := image.save_png(path)
	check(result == OK, "screenshot " + name)

func run() -> void:
	await frames(12)
	if game.state == "title":
		await capture("01-title")
	check(is_equal_approx(get_viewport().scaling_3d_scale, 0.5) and get_viewport().msaa_3d == Viewport.MSAA_DISABLED, "PS1 renderer uses reduced 3D resolution and no MSAA")
	game.start_shift()
	game.courier_relationship = 45
	await frames(45)
	await capture("02-gameplay")
	var yaw_before_mouse: float = game.player.rotation.y
	var pitch_before_mouse: float = game.player.camera.rotation.x
	var mouse_motion := InputEventMouseMotion.new()
	mouse_motion.relative = Vector2(90, -25)
	Input.parse_input_event(mouse_motion)
	await frames(3)
	check(not is_equal_approx(game.player.rotation.y, yaw_before_mouse) and not is_equal_approx(game.player.camera.rotation.x, pitch_before_mouse), "real mouse motion rotates the first-person camera through the HUD")
	game.player.rotation.y = PI
	game.player.camera.rotation.x = 0.0
	var start_z: float = game.player.global_position.z
	Input.action_press("move_forward")
	await frames(30)
	Input.action_release("move_forward")
	check(game.player.global_position.z > start_z + 0.3, "W moves forward through the counter-facing view")
	var movement_z: float = game.player.global_position.z
	Input.action_press("move_back")
	await frames(18)
	Input.action_release("move_back")
	check(game.player.global_position.z < movement_z - 0.2, "S moves backward")
	var movement_x: float = game.player.global_position.x
	Input.action_press("move_left")
	await frames(30)
	Input.action_release("move_left")
	check(game.player.global_position.x > movement_x + 0.2, "A moves left relative to the entrance-facing camera")
	movement_x = game.player.global_position.x
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	check(game.player.global_position.x < movement_x - 0.2, "D moves right relative to the entrance-facing camera")
	await frames(10)
	check(game.player.is_on_floor(), "player is grounded before jumping")
	var ground_y: float = game.player.global_position.y
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	await frames(12)
	check(game.player.global_position.y > ground_y + 0.45, "Space makes the player physically jump")
	await frames(70)
	check(game.player.is_on_floor(), "player lands after the jump")
	check(game.player.health == 100 and game.hud.health_bar.value == 100, "shift starts with a full health bar")
	check(game.shift_length == 480.0 and game.goal == 12 and game.delivery_schedule.size() == 3, "eight-minute shift has twelve customers and three deliveries")
	game.schedule.clear()
	# The doorway leads onto real walkable pavement rather than a backdrop.
	game.player.global_position = Vector3(0, 0.06, 4.05)
	game.player.rotation = Vector3(0, PI, 0)
	game.player.camera.rotation = Vector3.ZERO
	Input.action_press("move_forward")
	await frames(50)
	Input.action_release("move_forward")
	check(game.player.global_position.z > 5.7, "player walks through the entrance onto the street")
	await capture("13-street")
	# First delivery is triggered by the shift schedule, then arrives under its own movement code.
	game.shift_seconds = game.shift_length - 20.1
	game.update_delivery_schedule()
	check(is_instance_valid(game.active_delivery), "first van is triggered by the shift timer")
	game.shift_seconds = game.shift_length
	var van: PVZDeliveryVan = game.active_delivery
	van.position.x = 2.0
	await frames(90)
	check(van.state == "waiting" and absf(van.position.x - van.park_position.x) < 0.05, "delivery van drives up and parks outside")
	check(is_instance_valid(van.courier) and van.courier.get_parent() == van and van.courier.visible, "courier physically arrives with the van and steps out")
	var courier_position_before: Vector3 = van.courier.global_position
	van.position.x += 0.01
	await frames(1)
	check(van.courier.global_position.distance_to(courier_position_before) > 0.001, "courier transform follows the delivery vehicle")
	van.position.x -= 0.01
	game.player.global_position = van.courier.global_position + Vector3(0, 0.04, -2.0)
	game.player.rotation = Vector3(0, PI, 0)
	game.player.camera.rotation = Vector3.ZERO
	await capture("17-courier-at-van")
	van.courier.interact(game.player)
	await frames(3)
	check(game.state == "dialogue" and game.hud.dialogue_screen.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "courier opens the full dialogue window and frees the mouse")
	var frozen_van_timer: float = van.wait_timer
	await frames(30)
	check(is_equal_approx(van.wait_timer, frozen_van_timer), "courier dialogue suspends the van departure timer")
	var relationship_before_flirt: int = game.courier_relationship
	game.dialogue_action("flirt")
	check(game.courier_relationship == mini(100, relationship_before_flirt + 20) and van.courier.flirted, "successful flirt improves courier relationship")
	await capture("18-courier-dialogue")
	var relationship_after_flirt: int = game.courier_relationship
	game.dialogue_action("flirt")
	check(game.courier_relationship == relationship_after_flirt, "flirt cannot be farmed twice during one delivery")
	game.close_dialogue()
	check(game.state == "playing" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "closing courier dialogue restores gameplay")
	game.player.global_position = Vector3(0, 0.06, 7.25)
	var street_direction: Vector3 = van.park_position + Vector3(0, 1.2, 0) - (game.player.global_position + Vector3(0, 1.58, 0))
	game.player.rotation.y = atan2(-street_direction.x, -street_direction.z)
	game.player.camera.rotation.x = asin(street_direction.normalized().y)
	await capture("14-delivery-van")
	# Aim through the real interaction ray for the first parcel and the receiving pallet.
	game.player.global_position = Vector3(3.2, 0.06, 8.85)
	street_direction = van.dropoff.global_position + Vector3(0, 1.12, 0) - (game.player.global_position + Vector3(0, 1.58, 0))
	game.player.rotation.y = atan2(-street_direction.x, -street_direction.z)
	game.player.camera.rotation.x = asin(street_direction.normalized().y)
	await frames(5)
	game.player.update_prompt()
	check(game.player.last_collider == van.dropoff, "cargo door is reachable with the player's interaction ray")
	game.player.interact()
	check(is_instance_valid(game.player.held_parcel) and game.player.held_parcel.owner_id == "delivery0", "player unloads a real parcel from the van")
	game.player.global_position = Vector3(-3.1, 0.06, -0.85)
	var receiving_direction: Vector3 = game.world.delivery_receiver.global_position + Vector3(0, 0.25, 0) - (game.player.global_position + Vector3(0, 1.58, 0))
	game.player.rotation.y = atan2(-receiving_direction.x, -receiving_direction.z)
	game.player.camera.rotation.x = asin(receiving_direction.normalized().y)
	await frames(5)
	game.player.update_prompt()
	check(game.player.last_collider == game.world.delivery_receiver, "receiving pallet is reachable with the interaction ray")
	game.player.interact()
	check(van.received == 1 and not is_instance_valid(game.player.held_parcel), "first delivery parcel is physically carried into receiving")
	for item in range(5):
		van.dropoff.interact(game.player)
		game.world.delivery_receiver.interact(game.player)
		await frames(2)
	check(game.deliveries_completed == 1 and van.state == "leaving", "full first unloading awards completion and departs the van")
	van.position.x = 25.5
	await frames(3)
	# Verify the other two complete deliveries and the cumulative three-per-shift counter.
	for delivery_number in [1, 2]:
		game.start_delivery(delivery_number)
		van = game.active_delivery
		van.position = van.park_position
		van.state = "waiting"
		game.on_delivery_van_arrived(van)
		await frames(2)
		for item in range(van.total_cargo):
			van.dropoff.interact(game.player)
			game.world.delivery_receiver.interact(game.player)
			await frames(1)
		check(game.deliveries_completed == delivery_number + 1, "complete unloading of delivery %d" % (delivery_number + 1))
		van.position.x = 25.5
		await frames(3)
	check(game.deliveries_completed == 3 and game.delivery_total_received == 18, "three vans provide eighteen working unloading interactions")
	check(game.courier_relationship == maxi(0, relationship_after_flirt - 24), "ignoring the courier on later visits reduces the saved relationship")
	# Bad courier relationships produce physical dented stock and real customer complaints.
	if is_instance_valid(game.active_delivery):
		game.active_delivery.queue_free()
		game.active_delivery = null
		await frames(3)
	game.courier_relationship = 25
	game.start_delivery(0)
	van = game.active_delivery
	van.position = van.park_position
	van.state = "waiting"
	van.courier.step_out()
	game.on_delivery_van_arrived(van)
	await frames(2)
	van.dropoff.interact(game.player)
	var dented_delivery: PVZParcel = game.player.held_parcel
	check(is_instance_valid(dented_delivery) and dented_delivery.dented, "bad courier relationship dents a real unloaded parcel")
	var dented_body := dented_delivery.get_node_or_null("ParcelBody") as MeshInstance3D
	check(is_instance_valid(dented_body) and dented_body.scale.y < 0.8, "dented packaging has visible physical deformation")
	game.player.camera.rotation.x = -0.30
	await capture("19-dented-parcel")
	game.world.delivery_receiver.interact(game.player)
	check(game.damaged_stock == 1 and not is_instance_valid(game.player.held_parcel), "receiving a dented delivery adds damaged customer stock")
	var complaining_customer: PVZCustomer = game.spawn_customer("rude", true)
	complaining_customer.global_position = Vector3(0, 0.06, 1.15)
	await frames(4)
	var dented_order: PVZParcel = complaining_customer.orders[0]
	check(dented_order.dented and game.damaged_stock == 0, "damaged stock is assigned to an actual customer order")
	game.player.global_position = Vector3(0, 0.06, -2.3)
	game.player.pickup(dented_order)
	dented_order.scan()
	var reputation_before_complaint: int = game.reputation
	complaining_customer.accept_parcel(game.player, dented_order)
	await frames(3)
	check(game.packaging_complaints == 1 and game.reputation == reputation_before_complaint - 6, "handing over dented packaging causes a complaint and reputation loss")
	check("мятая" in complaining_customer.current_dialogue.to_lower(), "customer verbally complains about the dented package")
	await capture("20-packaging-complaint")
	clear_customers()
	van.position.x = 25.5
	await frames(3)
	game.start_shift()
	game.schedule.clear()
	game.player.global_position = Vector3(0, 0.06, -2.75)
	game.player.rotation = Vector3(0, PI, 0)
	game.player.camera.rotation = Vector3.ZERO
	await frames(4)
	var parcel: PVZParcel = game.parcels[0]
	game.player.pickup(parcel)
	await frames(3)
	check(game.player.held_parcel == parcel and parcel.held, "parcel pickup and hold")
	game.player.scan()
	check(parcel.scanned, "parcel scanning")
	var scans_before_duplicate: int = game.scans
	var money_before_duplicate: int = game.money
	game.player.scan()
	check(game.scans == scans_before_duplicate and game.money == money_before_duplicate, "repeated scan cannot farm money")
	game.player.drop_parcel()
	await frames(20)
	check(not game.player.held_parcel, "parcel release")
	game.toggle_pause()
	check(game.state == "paused" and get_tree().paused, "pause state")
	game.toggle_pause()
	check(game.state == "playing" and not get_tree().paused, "resume state")
	await capture("03-parcels")
	game.schedule.clear()
	# Conflict customer and real thrown-parcel collision.
	var rude: PVZCustomer = game.spawn_customer("rude", true)
	rude.global_position = Vector3(0, 0.06, 1.15)
	await frames(8)
	await capture("04-rude-customer")
	var owned: PVZParcel = rude.orders[0]
	var old_scandal := rude.scandal
	rude.receive_hit(owned, 9.0)
	check(rude.hits_received == 1 and rude.scandal < old_scandal, "owned parcel hit reduces scandal")
	await capture("05-combat-hit")
	rude.receive_hit(owned, 9.0)
	rude.receive_hit(owned, 9.0)
	check(rude.resolved, "combat resolves conflict customer")
	await frames(20)
	clear_customers()
	# Physics throw into another conflict customer.
	rude = game.spawn_customer("rude", true)
	rude.global_position = Vector3(0, 0.06, 1.15)
	game.player.global_position = Vector3(0, 0.06, -2.1)
	game.player.rotation = Vector3(0, PI, 0)
	game.player.camera.rotation = Vector3.ZERO
	await frames(5)
	owned = rude.orders[0]
	game.player.pickup(owned)
	game.player.throw_parcel()
	await frames(75)
	check(rude.hits_received > 0, "thrown parcel physically collides with customer")
	clear_customers()
	# Customers leave the queue and use the doorway to follow a distant employee.
	game.start_shift()
	game.schedule.clear()
	var chaser: PVZCustomer = game.spawn_customer("rude", true)
	chaser.global_position = Vector3(0, 0.06, 1.15)
	game.player.global_position = Vector3(0, 0.06, 6.85)
	game.player.velocity = Vector3.ZERO
	await frames(6)
	var chase_distance_before: float = chaser.global_position.distance_to(game.player.global_position)
	await frames(100)
	check(chaser.following_player and chaser.global_position.distance_to(game.player.global_position) < chase_distance_before - 0.8, "customer follows a distant player toward the street")
	check(chaser.global_position.z > 3.0, "following customer routes through the entrance instead of waiting at the counter")
	game.player.global_position = Vector3(0, 0.06, -2.75)
	game.player.velocity = Vector3.ZERO
	await frames(6)
	check(not chaser.following_player, "customer returns to queue behavior when the player comes back to the counter")
	clear_customers()
	# A hit customer retaliates with a real melee attack and a physical box throw.
	var fighter: PVZCustomer = game.spawn_customer("rude", true)
	fighter.global_position = Vector3(0, 0.06, -0.95)
	game.player.global_position = Vector3(0, 0.06, -2.25)
	game.player.velocity = Vector3.ZERO
	await frames(5)
	fighter.receive_hit(fighter.orders[0], 9.0)
	fighter.stun_timer = 0.0
	fighter.throw_cooldown = 99.0
	await frames(60)
	check(fighter.retaliating and game.player.health < 100, "hit customer retaliates with a melee attack that removes HP")
	var health_before_throw: int = game.player.health
	fighter.global_position = Vector3(0, 0.06, -0.85)
	fighter.velocity = Vector3.ZERO
	game.player.global_position = Vector3(0, 0.06, -3.35)
	game.player.velocity = Vector3.ZERO
	fighter.melee_cooldown = 99.0
	fighter.throw_cooldown = 0.0
	await frames(150)
	check(fighter.npc_throws > 0 and game.player.health < health_before_throw, "customer's physical thrown box hits the player and removes HP")
	await capture("16-health-and-retaliation")
	clear_customers()
	game.start_shift()
	game.schedule.clear()
	check(game.player.health == 100, "restart restores health after customer attacks")
	# Polite adult customer and all three orders.
	var femboy: PVZCustomer = game.spawn_customer("femboy", true)
	femboy.global_position = Vector3(0, 0.06, 1.15)
	await frames(5)
	check(femboy.orders.size() == 3 and femboy.orders[0].parcel_kind == "suit" and femboy.orders[1].parcel_kind == "toy", "femboy order contains suit and two toys")
	for item in femboy.orders.duplicate():
		game.player.pickup(item)
		item.scan()
		femboy.accept_parcel(game.player, item)
	check(femboy.resolved, "femboy accepts all orders politely")
	clear_customers()
	# Full dialogue mode frees the cursor and suspends the shift.
	var dialogue_npc: PVZCustomer = game.spawn_customer("rude", true)
	dialogue_npc.global_position = Vector3(0, 0.06, 1.15)
	game.player.last_collider = dialogue_npc
	game.player.interact()
	await frames(3)
	check(game.state == "dialogue" and game.hud.dialogue_screen.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "dialogue opens a full interactive window and releases the mouse")
	var frozen_shift: float = game.shift_seconds
	var frozen_age: float = dialogue_npc.age
	var frozen_yaw: float = game.player.rotation.y
	var dialogue_mouse := InputEventMouseMotion.new()
	dialogue_mouse.relative = Vector2(100, 30)
	Input.parse_input_event(dialogue_mouse)
	await frames(30)
	check(is_equal_approx(game.shift_seconds, frozen_shift) and is_equal_approx(dialogue_npc.age, frozen_age), "dialogue suspends the shift and customer AI")
	check(is_equal_approx(game.player.rotation.y, frozen_yaw), "mouse cannot rotate the camera behind the dialogue")
	game.dialogue_action("orders")
	check(dialogue_npc.orders[0].order_code in game.hud.dialogue_text.text, "dialogue shows the customer's real order codes")
	await capture("10-dialogue-rude")
	game.dialogue_action("talk")
	check(game.hud.dialogue_text.text == dialogue_npc.current_dialogue and not dialogue_npc.current_dialogue.is_empty(), "dialogue response buttons advance spoken lines")
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	Input.parse_input_event(escape)
	await frames(3)
	check(game.state == "playing" and not game.hud.dialogue_screen.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Esc closes dialogue and restores mouse look and gameplay")
	clear_customers()
	# Grandma has no order and leaves after conversation.
	var grandma: PVZCustomer = game.spawn_customer("grandma", true)
	grandma.global_position = Vector3(0, 0.06, 1.15)
	check(grandma.orders.is_empty(), "grandma visits only to talk")
	game.open_dialogue(grandma)
	await frames(3)
	check(game.hud.dialogue_screen.visible and game.hud.dialogue_text.text == grandma.current_dialogue, "grandma has a full dialogue window")
	for i in range(4):
		if not grandma.resolved:
			game.dialogue_action("talk")
	await frames(3)
	check(grandma.resolved and game.hud.dialogue_choices.get_child_count() == 0, "grandma conversation concludes with a farewell")
	await capture("11-dialogue-grandma")
	game.close_dialogue()
	clear_customers()
	# Shop visitor tries to steal after waiting.
	var shopper: PVZCustomer = game.spawn_customer("shop", true)
	shopper.global_position = Vector3(0, 0.06, 1.15)
	game.refresh_queue()
	shopper.age = 16.0
	await frames(6)
	check(shopper.state == "stealing", "shop visitor attempts to steal a box")
	clear_customers()
	# Signature belly-first model and entrance.
	var belly: PVZCustomer = game.spawn_customer("belly", true)
	belly.global_position = Vector3(0, 0.06, 1.15)
	await frames(5)
	check(belly.generated_mesh_count > 0 and belly.model_front > 0.45, "generated beer belly leads the character silhouette")
	await capture("06-belly-customer")
	clear_customers()
	# Rare bulk event always has at least forty orders, but is blocked on day one normally.
	var day_before_bulk: int = game.day
	game.day = 1
	var blocked = game.spawn_customer("bulk", false)
	check(blocked == null, "bulk event is not a constant first-shift customer")
	game.day = day_before_bulk
	var bulk: PVZCustomer = game.spawn_customer("bulk", true)
	bulk.global_position = Vector3(0, 0.06, 1.15)
	await frames(300)
	check(bulk.orders_total >= 40 and bulk.orders.size() == bulk.orders_total, "rare bulk customer has forty or more real parcels")
	print("PERF_BULK draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " primitives=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " fps=", Engine.get_frames_per_second())
	check(Engine.get_frames_per_second() >= 45, "bulk event maintains playable rendering performance")
	await capture("07-bulk-event")
	game.open_dialogue(bulk)
	game.dialogue_action("orders")
	await frames(6)
	check(bulk.orders_total >= 40 and game.hud.dialogue_scroll.get_v_scroll_bar().max_value > game.hud.dialogue_scroll.size.y, "long order list scrolls inside the dialogue window")
	await capture("12-dialogue-orders")
	game.close_dialogue()
	clear_customers()
	await capture_character_turnarounds()
	for kind in ["blogger", "lost", "silent", "returner", "coupon", "parent", "manager"]:
		var variant: PVZCustomer = game.spawn_customer(kind, true)
		variant.global_position = Vector3(0, 0.06, 1.15)
		await frames(3)
		check(variant.generated_mesh_count > 0 and variant.model_kind in ["rude", "shop", "bulk"], "new visitor uses a full textured model: " + kind)
		if kind in ["lost", "returner"]:
			check(variant.orders.is_empty(), "dialogue visitor has no pickup order: " + kind)
			for talk_index in range(3):
				variant.talk()
			check(variant.resolved, "new dialogue behavior resolves correctly: " + kind)
		elif kind in ["silent", "parent"]:
			check(variant.orders.size() == 2, "new visitor has two real orders: " + kind)
		else:
			check(variant.orders.size() == 1 and variant.required_hits >= 3, "new conflict visitor keeps parcel-combat mechanics: " + kind)
		if kind == "blogger":
			await capture("15-new-customer-blogger")
		clear_customers()
	var voices_ok := true
	var neural_voice_count := 0
	for kind in ["rude", "shop", "grandma", "belly", "femboy", "bulk", "boss", "courier"]:
		var lines: Dictionary = game.voice_manifest.get(kind, {})
		check(lines.size() >= 3, "natural Russian neural voice manifest exists for " + kind)
		for line_text in lines:
			var voice_stream = load(lines[line_text])
			neural_voice_count += 1
			voices_ok = voices_ok and voice_stream != null and voice_stream.get_length() > 0.2
	check(voices_ok and neural_voice_count >= 80, "all natural Russian neural voice files load and contain audio")
	check(is_instance_valid(game.music.stream) and game.music.stream.get_length() > 1.0, "background music loads with a working audio stream")
	# Exercise the real external-music loader without bundling any copyrighted recording.
	var custom_music_dir := OS.get_executable_path().get_base_dir().path_join("music")
	if OS.has_feature("editor"):
		custom_music_dir = ProjectSettings.globalize_path("res://music")
	DirAccess.make_dir_recursive_absolute(custom_music_dir)
	var custom_path := custom_music_dir.path_join("background.wav")
	var custom_stream := AudioStreamWAV.new()
	custom_stream.format = AudioStreamWAV.FORMAT_8_BITS
	custom_stream.mix_rate = 8000
	custom_stream.stereo = false
	var custom_samples := PackedByteArray()
	custom_samples.resize(8000)
	for sample_index in range(custom_samples.size()):
		custom_samples[sample_index] = 128 + int(sin(float(sample_index) * 0.08) * 30.0)
	custom_stream.data = custom_samples
	check(custom_stream.save_to_wav(custom_path) == OK, "test music file is written to the external music folder")
	game.music.stop()
	game.music.queue_free()
	game.setup_audio()
	await frames(2)
	check(game.custom_music_title == "background.wav" and game.music.stream is AudioStreamWAV and (game.music.stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED, "legally supplied background music loads and loops automatically")
	DirAccess.rename_absolute(custom_path, output_dir.path_join("used-custom-music-%d.wav" % Time.get_ticks_msec()))
	custom_stream = null
	check_buttons(game.hud.root)
	var completed_day: int = game.day
	game.finish_shift()
	await frames(3)
	check(game.state == "ended" and game.day == completed_day + 1, "shift results and next-day progression")
	var saved := ConfigFile.new()
	check(saved.load("user://profile.cfg") == OK and int(saved.get_value("progress", "best_money", 0)) >= game.money, "save file writes best score and reads back")
	await capture("08-shift-results")
	var original_window_size := get_window().size
	get_window().size = Vector2i(1024, 576)
	await frames(12)
	check(get_window().size == Vector2i(1024, 576), "window can be resized to 1024 by 576")
	await capture("09-resized-window")
	get_window().size = original_window_size
	await frames(6)
	game.start_shift()
	check(game.state == "playing" and game.served == 0, "restart resets shift")
	game.reputation = 0
	var before_failed_day: int = game.day
	game.finish_shift(true)
	check(game.state == "ended" and game.day == before_failed_day, "reputation failure produces game over without advancing day")
	game.start_shift()
	game.player.invulnerability_timer = 0.0
	game.player.take_damage(100, game.player.global_position + Vector3.FORWARD)
	check(game.player.health == 0 and game.state == "ended" and "ответных ударов" in game.hud.end_stats.text, "zero player health produces the dedicated combat game-over screen")
	print("SELF_TEST_FAILURES=", failures.size())
	if is_instance_valid(game.music):
		game.music.stop()
	for audio in game.get_children():
		if audio is AudioStreamPlayer:
			audio.stop()
	await frames(12)
	get_tree().quit(0 if failures.is_empty() else 1)

func capture_character_turnarounds() -> void:
	DirAccess.make_dir_recursive_absolute(output_dir.path_join("characters"))
	var saved_position: Vector3 = game.player.global_position
	var saved_rotation: Vector3 = game.player.rotation
	var saved_pitch: float = game.player.camera.rotation.x
	game.state = "review"
	game.player.set_active(false)
	game.hud.gameplay.visible = false
	game.player.global_position = Vector3(0, 0.06, -3.45)
	game.player.rotation = Vector3(0, PI, 0)
	game.player.camera.rotation = Vector3.ZERO
	for kind in ["rude", "shop", "grandma", "belly", "femboy", "bulk"]:
		var customer: PVZCustomer = game.spawn_customer(kind, true)
		customer.global_position = Vector3(0, 0.06, -1.25)
		customer.name_label.visible = false
		await frames(6)
		check(customer.generated_mesh_count > 0 and customer.visual_bounds.size.y > 1.5, "generated full-body model loads in game: " + kind)
		check(absf(customer.visual_bounds.position.y) < 0.03, "generated model feet sit on the floor: " + kind)
		check(character_triangle_count(customer) <= 4000 and character_has_ps1_shader(customer), "PS1 character has reduced geometry and retro shader: " + kind)
		customer.model.rotation.y = 0.0
		await capture("characters/" + kind + "-front")
		customer.model.rotation.y = PI / 2.0
		await capture("characters/" + kind + "-side")
		customer.model.rotation.y = PI
		await capture("characters/" + kind + "-back")
		clear_customers()
	game.state = "playing"
	game.player.global_position = saved_position
	game.player.rotation = saved_rotation
	game.player.camera.rotation.x = saved_pitch
	game.hud.gameplay.visible = true
	game.player.set_active(true)

func character_triangle_count(customer: PVZCustomer) -> int:
	var triangles := 0
	for node in customer.model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		triangles += mesh_instance.mesh.get_faces().size() / 3
	return triangles

func character_has_ps1_shader(customer: PVZCustomer) -> bool:
	for node in customer.model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.material_override is ShaderMaterial:
			return true
	return false

func clear_customers() -> void:
	for customer in game.customers:
		if is_instance_valid(customer):
			customer.queue_free()
	game.customers.clear()
	await frames(3)

func check_buttons(node: Node) -> void:
	if node is Button:
		check(node.pressed.get_connections().size() > 0, "button has working callback: " + node.text)
	for child in node.get_children():
		check_buttons(child)
