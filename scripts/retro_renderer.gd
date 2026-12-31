class_name PVZRetroRenderer
extends CanvasLayer

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().scaling_3d_scale = 0.5
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	var screen := ColorRect.new()
	screen.name = "PS1PixelGrid"
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = load("res://assets/shaders/ps1_screen.gdshader")
	screen.material = shader_material
	add_child(screen)
