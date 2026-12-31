class_name PVZArt
extends RefCounted

static func material(color: Color, roughness: float = 0.78, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.metallic = 0.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, solid: bool = false, node_name: String = "Box") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material(color)
	instance.position = pos
	parent.add_child(instance)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
		instance.add_child(body)
	return instance

static func textured_box(parent: Node3D, size: Vector3, pos: Vector3, texture_path: String, uv_scale: Vector3 = Vector3.ONE, tint: Color = Color.WHITE, solid: bool = false, node_name: String = "TexturedBox") -> MeshInstance3D:
	var instance := box(parent, size, pos, tint, solid, node_name)
	var textured := material(tint, 0.72)
	textured.albedo_texture = load(texture_path)
	textured.uv1_scale = uv_scale
	instance.material_override = textured
	return instance

static func sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, stretch: Vector3 = Vector3.ONE, node_name: String = "Sphere") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	instance.mesh = mesh
	instance.material_override = material(color)
	instance.position = pos
	instance.scale = stretch
	parent.add_child(instance)
	return instance

static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, node_name: String = "Cylinder") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	instance.mesh = mesh
	instance.material_override = material(color)
	instance.position = pos
	instance.rotation = rot
	parent.add_child(instance)
	return instance

static func capsule(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, node_name: String = "Capsule") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 4
	instance.mesh = mesh
	instance.material_override = material(color)
	instance.position = pos
	parent.add_child(instance)
	return instance

static func label(parent: Node3D, text: String, pos: Vector3, font_size: int = 48, pixel_size: float = 0.006, color: Color = Color.WHITE) -> Label3D:
	var instance := Label3D.new()
	instance.text = text
	instance.font_size = font_size
	instance.pixel_size = pixel_size
	instance.modulate = color
	instance.outline_size = 8
	instance.outline_modulate = Color(0.10, 0.04, 0.16, 0.9)
	instance.position = pos
	parent.add_child(instance)
	return instance

static func light(parent: Node3D, pos: Vector3, color: Color, energy: float, radius: float) -> OmniLight3D:
	var instance := OmniLight3D.new()
	instance.position = pos
	instance.light_color = color
	instance.light_energy = energy
	instance.omni_range = radius
	instance.shadow_enabled = false
	parent.add_child(instance)
	return instance
