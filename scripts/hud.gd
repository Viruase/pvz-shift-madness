class_name PVZHUD
extends CanvasLayer

var game: Node3D
var root: Control
var gameplay: Control
var title_screen: Control
var pause_screen: Control
var end_screen: Control
var time_label: Label
var money_label: Label
var reputation_label: Label
var served_label: Label
var delivery_label: Label
var courier_label: Label
var health_bar: ProgressBar
var health_label: Label
var damage_flash: ColorRect
var damage_flash_timer := 0.0
var held_label: Label
var prompt_label: Label
var subtitle_label: Label
var speaker_label: Label
var subtitle_panel: PanelContainer
var event_label: Label
var hit_label: Label
var end_stats: Label
var end_title_label: Label
var subtitle_timer := 0.0
var event_timer := 0.0
var hit_timer := 0.0
var dialogue_screen: Control
var dialogue_name: Label
var dialogue_status_label: Label
var dialogue_text: Label
var dialogue_scroll: ScrollContainer
var dialogue_choices: VBoxContainer

const PURPLE := Color("8126c9")
const MAGENTA := Color("d635bd")
const DARK := Color("1d1528")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	build_gameplay()
	build_title()
	build_pause()
	build_end()
	build_dialogue()

func make_label(parent: Node, text: String, size: int, pos: Vector2, dimensions: Vector2, color: Color = Color.WHITE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = dimensions
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.08, 0.03, 0.12, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func make_panel(parent: Node, pos: Vector2, dimensions: Vector2, color: Color) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = dimensions
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(1, 1, 1, 0.13)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel

func make_button(parent: Node, text: String, pos: Vector2, dimensions: Vector2, callback: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = dimensions
	button.add_theme_font_size_override("font_size", 22)
	var normal := StyleBoxFlat.new()
	normal.bg_color = MAGENTA if primary else Color("3a284d")
	normal.corner_radius_top_left = 0
	normal.corner_radius_top_right = 0
	normal.corner_radius_bottom_left = 0
	normal.corner_radius_bottom_right = 0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("ed54d2") if primary else Color("59406f")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = PURPLE
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func build_gameplay() -> void:
	gameplay = Control.new()
	gameplay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(gameplay)
	make_panel(gameplay, Vector2(20, 18), Vector2(780, 76), Color(0.09, 0.05, 0.14, 0.88))
	time_label = make_label(gameplay, "СМЕНА 08:00", 24, Vector2(40, 25), Vector2(200, 60))
	money_label = make_label(gameplay, "0 ₽", 25, Vector2(245, 25), Vector2(145, 60), Color("7ff0bb"))
	reputation_label = make_label(gameplay, "РЕПУТАЦИЯ 100%", 20, Vector2(400, 25), Vector2(220, 60), Color("e2b8ff"))
	served_label = make_label(gameplay, "КЛИЕНТЫ 0/6", 20, Vector2(625, 25), Vector2(160, 60))
	make_panel(gameplay, Vector2(1020, 18), Vector2(240, 54), Color(0.09, 0.05, 0.14, 0.80))
	make_label(gameplay, "ESC — пауза", 18, Vector2(1038, 19), Vector2(205, 48), Color("d5c7e2"), HORIZONTAL_ALIGNMENT_CENTER)
	make_panel(gameplay, Vector2(20, 105), Vector2(230, 62), Color(0.09, 0.05, 0.14, 0.84))
	delivery_label = make_label(gameplay, "ДОСТАВКИ 0/3\nСледующая 00:20", 16, Vector2(32, 108), Vector2(208, 56), Color("f0d8ff"))
	make_panel(gameplay, Vector2(20, 178), Vector2(230, 68), Color(0.09, 0.05, 0.14, 0.84))
	health_label = make_label(gameplay, "ЗДОРОВЬЕ 100 / 100", 15, Vector2(32, 180), Vector2(208, 30), Color("ffd9e2"))
	health_bar = ProgressBar.new()
	health_bar.position = Vector2(32, 214)
	health_bar.size = Vector2(208, 20)
	health_bar.min_value = 0
	health_bar.max_value = 100
	health_bar.value = 100
	health_bar.show_percentage = false
	var health_background := StyleBoxFlat.new()
	health_background.bg_color = Color("321d35")
	var health_fill := StyleBoxFlat.new()
	health_fill.bg_color = Color("54d899")
	health_bar.add_theme_stylebox_override("background", health_background)
	health_bar.add_theme_stylebox_override("fill", health_fill)
	gameplay.add_child(health_bar)
	make_panel(gameplay, Vector2(20, 257), Vector2(230, 62), Color(0.09, 0.05, 0.14, 0.84))
	courier_label = make_label(gameplay, "КУРЬЕР 45%\nФлирт спасает упаковку", 15, Vector2(32, 260), Vector2(208, 56), Color("f0c5e8"))
	# Crosshair.
	make_panel(gameplay, Vector2(637, 355), Vector2(6, 6), Color(1, 1, 1, 0.9))
	make_panel(gameplay, Vector2(624, 357), Vector2(10, 2), Color(1, 1, 1, 0.55))
	make_panel(gameplay, Vector2(646, 357), Vector2(10, 2), Color(1, 1, 1, 0.55))
	prompt_label = make_label(gameplay, "", 20, Vector2(250, 542), Vector2(780, 46), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	held_label = make_label(gameplay, "", 19, Vector2(25, 628), Vector2(420, 62), Color("f2d4ff"))
	event_label = make_label(gameplay, "", 26, Vector2(260, 112), Vector2(760, 58), Color("ffd879"), HORIZONTAL_ALIGNMENT_CENTER)
	hit_label = make_label(gameplay, "", 30, Vector2(390, 275), Vector2(500, 60), Color("ffdc75"), HORIZONTAL_ALIGNMENT_CENTER)
	subtitle_panel = PanelContainer.new()
	subtitle_panel.position = Vector2(260, 600)
	subtitle_panel.size = Vector2(760, 98)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.045, 0.14, 0.94)
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	subtitle_panel.add_theme_stylebox_override("panel", style)
	gameplay.add_child(subtitle_panel)
	var subtitle_box := VBoxContainer.new()
	subtitle_panel.add_child(subtitle_box)
	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 16)
	speaker_label.add_theme_color_override("font_color", Color("e580e8"))
	subtitle_box.add_child(speaker_label)
	subtitle_label = Label.new()
	subtitle_label.add_theme_font_size_override("font_size", 20)
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_box.add_child(subtitle_label)
	subtitle_panel.visible = false
	damage_flash = ColorRect.new()
	damage_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	damage_flash.color = Color(0.9, 0.03, 0.08, 0.0)
	damage_flash.visible = false
	gameplay.add_child(damage_flash)
	gameplay.visible = false

func build_title() -> void:
	title_screen = Control.new()
	title_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(title_screen)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.025, 0.13, 0.60)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_screen.add_child(shade)
	make_panel(title_screen, Vector2(58, 72), Vector2(580, 574), Color(0.10, 0.045, 0.16, 0.96))
	make_label(title_screen, "ПВЗ", 78, Vector2(94, 92), Vector2(480, 92), Color("f3ccff"))
	make_label(title_screen, "СМЕНА БЕЗУМИЯ", 38, Vector2(96, 178), Vector2(490, 70), Color("ed62d0"))
	make_label(title_screen, "PS1 • 199X EDITION", 16, Vector2(770, 64), Vector2(390, 40), Color("f0d6ff"))
	make_label(title_screen, "Одиночная 3D-комедия о работе\nв самом спокойном пункте выдачи.\nСпойлер: он не спокойный.", 21, Vector2(98, 250), Vector2(475, 105), Color("e0d5e8"))
	make_button(title_screen, "НАЧАТЬ СМЕНУ", Vector2(98, 385), Vector2(440, 62), func(): game.start_shift(), true)
	make_button(title_screen, "ВЫЙТИ ИЗ ИГРЫ", Vector2(98, 462), Vector2(440, 52), func(): get_tree().quit())
	make_label(title_screen, "8 минут  •  3 доставки  •  12 клиентов\nWASD — идти  •  мышь — смотреть\nПРОБЕЛ — прыжок  •  SHIFT — бег\nE — взять / отдать  •  Q — сканировать\nЛКМ — ударить товаром  •  ПКМ — бросить", 18, Vector2(740, 482), Vector2(500, 160), Color("f3e9fa"))

func build_pause() -> void:
	pause_screen = Control.new()
	pause_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(pause_screen)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.02, 0.08, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_screen.add_child(shade)
	make_panel(pause_screen, Vector2(390, 92), Vector2(500, 548), Color(0.10, 0.045, 0.16, 0.98))
	make_label(pause_screen, "ПАУЗА", 44, Vector2(420, 112), Vector2(440, 70), Color("ed82e2"), HORIZONTAL_ALIGNMENT_CENTER)
	make_button(pause_screen, "ПРОДОЛЖИТЬ", Vector2(430, 200), Vector2(420, 54), func(): game.toggle_pause(), true)
	make_button(pause_screen, "НАЧАТЬ СМЕНУ ЗАНОВО", Vector2(430, 268), Vector2(420, 50), func(): game.start_shift())
	make_button(pause_screen, "В ГЛАВНОЕ МЕНЮ", Vector2(430, 332), Vector2(420, 50), func(): game.show_title())
	make_label(pause_screen, "Громкость криков", 18, Vector2(430, 405), Vector2(240, 32), Color("dfcde9"))
	var voice_slider := HSlider.new()
	voice_slider.position = Vector2(430, 444)
	voice_slider.size = Vector2(420, 30)
	voice_slider.min_value = 0
	voice_slider.max_value = 100
	voice_slider.value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Voice"))) * 100.0
	voice_slider.value_changed.connect(func(value: float): AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), linear_to_db(maxf(value / 100.0, 0.0001))))
	pause_screen.add_child(voice_slider)
	make_label(pause_screen, "Чувствительность мыши", 18, Vector2(430, 493), Vector2(300, 32), Color("dfcde9"))
	var sensitivity_slider := HSlider.new()
	sensitivity_slider.position = Vector2(430, 532)
	sensitivity_slider.size = Vector2(420, 30)
	sensitivity_slider.min_value = 5
	sensitivity_slider.max_value = 40
	sensitivity_slider.value = game.player.sensitivity * 10000.0
	sensitivity_slider.value_changed.connect(func(value: float): game.player.sensitivity = value * 0.0001)
	pause_screen.add_child(sensitivity_slider)
	pause_screen.visible = false

func build_end() -> void:
	end_screen = Control.new()
	end_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(end_screen)
	var shade := ColorRect.new()
	shade.color = Color(0.07, 0.02, 0.11, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_screen.add_child(shade)
	make_panel(end_screen, Vector2(330, 95), Vector2(620, 540), Color(0.10, 0.045, 0.16, 0.98))
	end_title_label = make_label(end_screen, "СМЕНА ОКОНЧЕНА", 42, Vector2(360, 120), Vector2(560, 70), Color("ef75d9"), HORIZONTAL_ALIGNMENT_CENTER)
	end_stats = make_label(end_screen, "", 20, Vector2(395, 180), Vector2(490, 270), Color("f2e8f8"), HORIZONTAL_ALIGNMENT_CENTER)
	make_button(end_screen, "СЛЕДУЮЩАЯ СМЕНА", Vector2(390, 458), Vector2(500, 58), func(): game.start_shift(), true)
	make_button(end_screen, "В ГЛАВНОЕ МЕНЮ", Vector2(390, 535), Vector2(500, 50), func(): game.show_title())
	end_screen.visible = false

func build_dialogue() -> void:
	dialogue_screen = Control.new()
	dialogue_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dialogue_screen)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.015, 0.07, 0.48)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialogue_screen.add_child(shade)
	make_panel(dialogue_screen, Vector2(50, 70), Vector2(580, 590), Color(0.10, 0.045, 0.16, 0.98))
	make_label(dialogue_screen, "ДИАЛОГ  •  ПВЗ", 15, Vector2(80, 86), Vector2(520, 28), Color("c58cdb"))
	dialogue_name = make_label(dialogue_screen, "", 27, Vector2(80, 112), Vector2(520, 48), Color("f1c8ff"))
	dialogue_status_label = make_label(dialogue_screen, "", 16, Vector2(80, 158), Vector2(520, 34), Color("e08acb"))
	make_panel(dialogue_screen, Vector2(80, 198), Vector2(520, 2), Color("57356c"))
	dialogue_scroll = ScrollContainer.new()
	dialogue_scroll.position = Vector2(80, 214)
	dialogue_scroll.size = Vector2(520, 210)
	dialogue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialogue_screen.add_child(dialogue_scroll)
	dialogue_text = Label.new()
	dialogue_text.custom_minimum_size = Vector2(490, 190)
	dialogue_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_text.add_theme_font_size_override("font_size", 20)
	dialogue_text.add_theme_color_override("font_color", Color("f4ebf8"))
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	dialogue_scroll.add_child(dialogue_text)
	dialogue_choices = VBoxContainer.new()
	dialogue_choices.position = Vector2(80, 440)
	dialogue_choices.size = Vector2(520, 144)
	dialogue_choices.add_theme_constant_override("separation", 10)
	dialogue_screen.add_child(dialogue_choices)
	make_button(dialogue_screen, "ВЕРНУТЬСЯ К РАБОТЕ  [ESC]", Vector2(80, 584), Vector2(520, 48), func(): game.close_dialogue())
	dialogue_screen.visible = false

func add_dialogue_choice(text: String, action: String) -> void:
	var button := make_button(dialogue_choices, text, Vector2.ZERO, Vector2(520, 40), game.dialogue_action.bind(action), true)
	button.custom_minimum_size = Vector2(0, 40)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 18)
	if dialogue_choices.get_child_count() == 1:
		button.grab_focus()

func show_dialogue(customer: Node3D) -> void:
	dialogue_screen.visible = true
	prompt_label.visible = false
	subtitle_panel.visible = false
	subtitle_timer = 0.0
	hit_label.text = ""
	event_label.text = ""
	hit_timer = 0.0
	event_timer = 0.0
	update_dialogue(customer, customer.current_dialogue)

func update_dialogue(customer: Node3D, text: String) -> void:
	dialogue_name.text = customer.display_name
	dialogue_status_label.text = customer.dialogue_status()
	dialogue_text.text = text
	dialogue_scroll.scroll_vertical = 0
	for child in dialogue_choices.get_children():
		dialogue_choices.remove_child(child)
		child.queue_free()
	if customer.resolved:
		return
	if customer is PVZCourier:
		add_dialogue_choice("Продолжить флирт" if not customer.flirted else "Флирт уже был в этот приезд", "flirt")
		add_dialogue_choice("Просто поговорить", "talk")
		add_dialogue_choice("Ответить грубо", "rude")
		return
	if customer.orders_total > 0:
		add_dialogue_choice("Проверить список заказов (%d)" % customer.orders.size(), "orders")
	var next_text := "Продолжить разговор"
	match customer.kind:
		"grandma":
			next_text = "Попрощаться" if customer.talk_count >= 3 else "Слушать дальше"
		"shop":
			next_text = "Объяснить, что это ПВЗ"
		"femboy":
			next_text = "Поздороваться"
		"belly":
			next_text = "Ответить на комплимент"
		"bulk":
			next_text = "Уточнить количество заказов"
		"rude":
			next_text = "Попросить не кричать"
		"blogger":
			next_text = "Попросить выключить камеру"
		"lost":
			next_text = "Объяснить дорогу"
		"silent":
			next_text = "Посмотреть код на телефоне"
		"returner":
			next_text = "Принять возврат"
		"coupon":
			next_text = "Объяснить правила промокодов"
		"parent":
			next_text = "Пообещать поторопиться"
		"manager":
			next_text = "Ответить на жалобу"
	add_dialogue_choice(next_text, "talk")

func close_dialogue() -> void:
	dialogue_screen.visible = false
	prompt_label.visible = true
	subtitle_panel.visible = false
	subtitle_timer = 0.0

func show_title() -> void:
	close_dialogue()
	title_screen.visible = true
	gameplay.visible = false
	pause_screen.visible = false
	end_screen.visible = false

func show_game() -> void:
	close_dialogue()
	title_screen.visible = false
	gameplay.visible = true
	pause_screen.visible = false
	end_screen.visible = false

func show_pause(value: bool) -> void:
	pause_screen.visible = value

func show_end(stats: String, failed: bool = false) -> void:
	close_dialogue()
	gameplay.visible = false
	pause_screen.visible = false
	end_screen.visible = true
	end_title_label.text = "ПВЗ ЗАКРЫЛСЯ" if failed else "СМЕНА ОКОНЧЕНА"
	end_title_label.add_theme_color_override("font_color", Color("ff879d") if failed else Color("ef75d9"))
	end_stats.text = stats

func set_stats(seconds: float, money: int, reputation: int, served: int, goal: int) -> void:
	var whole := maxi(0, int(ceil(seconds)))
	time_label.text = "СМЕНА %02d:%02d" % [whole / 60, whole % 60]
	money_label.text = "%d ₽" % money
	reputation_label.text = "РЕПУТАЦИЯ %d%%" % reputation
	reputation_label.add_theme_color_override("font_color", Color("ff8c9d") if reputation < 40 else Color("e2b8ff"))
	served_label.text = "КЛИЕНТЫ %d/%d" % [served, goal]

func set_delivery(text: String) -> void:
	delivery_label.text = text

func set_courier(value: int) -> void:
	var mood := "Флирт спасает упаковку"
	if value < 40:
		mood = "Обиделся: мятые товары"
	elif value >= 70:
		mood = "Симпатия: бережная доставка"
	courier_label.text = "КУРЬЕР %d%%\n%s" % [value, mood]
	courier_label.add_theme_color_override("font_color", Color("ff91a9") if value < 40 else (Color("ffb9dc") if value >= 70 else Color("f0c5e8")))

func set_prompt(text: String) -> void:
	prompt_label.text = text

func set_held(text: String) -> void:
	held_label.text = "В РУКАХ\n" + text if not text.is_empty() else ""

func set_health(value: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = value
	health_label.text = "ЗДОРОВЬЕ %d / %d" % [value, maximum]
	var color := Color("54d899") if value > maximum * 0.55 else (Color("f0b44e") if value > maximum * 0.25 else Color("f05670"))
	health_label.add_theme_color_override("font_color", color)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	health_bar.add_theme_stylebox_override("fill", fill)

func flash_damage() -> void:
	damage_flash_timer = 0.30
	damage_flash.visible = true

func announce(speaker: String, text: String, duration: float = 4.0) -> void:
	speaker_label.visible = false
	subtitle_label.text = speaker + "\n" + text
	subtitle_panel.visible = true
	subtitle_timer = duration

func show_event(text: String, duration: float = 3.0) -> void:
	event_label.text = text
	event_timer = duration

func show_hit(text: String) -> void:
	hit_label.text = text
	hit_timer = 0.85

func _process(delta: float) -> void:
	subtitle_timer = maxf(0.0, subtitle_timer - delta)
	event_timer = maxf(0.0, event_timer - delta)
	hit_timer = maxf(0.0, hit_timer - delta)
	damage_flash_timer = maxf(0.0, damage_flash_timer - delta)
	damage_flash.visible = damage_flash_timer > 0.0
	damage_flash.color.a = damage_flash_timer * 0.75
	if subtitle_timer <= 0.0:
		subtitle_panel.visible = false
	if event_timer <= 0.0:
		event_label.text = ""
	if hit_timer <= 0.0:
		hit_label.text = ""
