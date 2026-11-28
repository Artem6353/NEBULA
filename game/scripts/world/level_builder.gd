class_name LevelBuilder
extends RefCounted
## Turns a chapter JSON document into playable 3D geometry, lights and entities.
## Geometry is assembled from the Blender module kit so every room shares a material language.

const MODELS := "res://assets/models/"
const WALL_HEIGHT := 3.0
const ROOM_DEPTH := 6.0

var data: Dictionary = {}
var root: Node3D
var doors: Array[StationDoor] = []
var interactables: Array[Interactable] = []
var triggers: Array[TriggerArea] = []
var palette: Dictionary = {}
var min_x := 0.0
var max_x := 0.0


func build(level_data: Dictionary) -> Node3D:
	data = level_data
	root = Node3D.new()
	root.name = "Level"
	palette = data.get("palette", {}) as Dictionary
	_build_environment()
	_build_rooms()
	_build_doors()
	_build_props()
	_build_interactables()
	_build_triggers()
	_build_bounds()
	return root


func _color(key: String, fallback: String) -> Color:
	return Color(str(palette.get(key, fallback)))


func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _color("sky", "#0b1a2a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _color("accent", "#63d6c4")
	env.ambient_light_energy = 0.32
	env.fog_enabled = true
	env.fog_light_color = _color("fog", "#05080f")
	env.fog_density = 0.012
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	root.add_child(world_env)

	var key_light := DirectionalLight3D.new()
	key_light.light_color = _color("accent", "#63d6c4")
	key_light.light_energy = 0.55
	key_light.rotation_degrees = Vector3(-38, 24, 0)
	key_light.shadow_enabled = false
	root.add_child(key_light)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#3355aa")
	fill.light_energy = 0.25
	fill.rotation_degrees = Vector3(-20, -140, 0)
	root.add_child(fill)


func _build_rooms() -> void:
	var rooms: Array = data.get("rooms", [])
	if rooms.is_empty():
		return
	min_x = float(rooms[0].get("x0", 0.0))
	max_x = float(rooms[0].get("x1", 10.0))
	for room_value: Variant in rooms:
		var room: Dictionary = room_value
		var x0 := float(room.get("x0", 0.0))
		var x1 := float(room.get("x1", 10.0))
		min_x = minf(min_x, x0)
		max_x = maxf(max_x, x1)
		var width := x1 - x0
		var center := (x0 + x1) * 0.5
		var accent := Color(str(room.get("accent", palette.get("accent", "#63d6c4"))))
		var ceiling := float(room.get("ceiling", 5.0))
		var kind := str(room.get("kind", "corridor"))

		var floor_body := StaticBody3D.new()
		floor_body.collision_layer = 1
		floor_body.collision_mask = 0
		floor_body.position = Vector3(center, -0.3, 0)
		var floor_shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(width, 0.6, ROOM_DEPTH + 2.0)
		floor_shape.shape = box
		floor_body.add_child(floor_shape)
		root.add_child(floor_body)

		var floor_mesh := MeshInstance3D.new()
		var plane := BoxMesh.new()
		plane.size = Vector3(width, 0.06, ROOM_DEPTH)
		floor_mesh.mesh = plane
		var floor_mat := StandardMaterial3D.new()
		floor_mat.albedo_color = Color("#0d1a26")
		floor_mat.metallic = 0.55
		floor_mat.roughness = 0.45
		floor_mesh.material_override = floor_mat
		floor_mesh.position = Vector3(center, 0.03, 0)
		root.add_child(floor_mesh)

		var edge := MeshInstance3D.new()
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(width, 0.05, 0.05)
		edge.mesh = edge_mesh
		edge.material_override = _emissive(accent, 2.2)
		edge.position = Vector3(center, 0.08, ROOM_DEPTH * 0.5 - 0.1)
		root.add_child(edge)

		var wall_body := StaticBody3D.new()
		wall_body.collision_layer = 1
		wall_body.collision_mask = 0
		wall_body.position = Vector3(center, WALL_HEIGHT * 0.5, -ROOM_DEPTH * 0.5 - 0.3)
		var wall_shape := CollisionShape3D.new()
		var wall_box := BoxShape3D.new()
		wall_box.size = Vector3(width, WALL_HEIGHT, 0.4)
		wall_shape.shape = wall_box
		wall_body.add_child(wall_shape)
		root.add_child(wall_body)

		var tiles := maxi(1, int(round(width / 4.0)))
		for tile in tiles:
			var wall_instance := _instance_module("mod_wall", Vector3(x0 + 2.0 + tile * 4.0, 0, -ROOM_DEPTH * 0.5 - 0.15), 0.0)
			if wall_instance:
				root.add_child(wall_instance)

		var beams := maxi(1, int(round(width / 7.0)))
		for beam in beams:
			var beam_instance := _instance_module("mod_beam", Vector3(x0 + 3.0 + beam * 7.0, ceiling - 0.4, -0.4), 0.0)
			if beam_instance:
				root.add_child(beam_instance)

		var light_count := maxi(1, int(round(width / 10.0)))
		for index in light_count:
			var light := OmniLight3D.new()
			light.light_color = accent
			light.light_energy = 1.5
			light.omni_range = 12.0
			light.shadow_enabled = false
			light.position = Vector3(x0 + width * (float(index) + 0.5) / float(light_count), ceiling - 1.1, -0.8)
			root.add_child(light)
			var lamp := MeshInstance3D.new()
			var lamp_mesh := BoxMesh.new()
			lamp_mesh.size = Vector3(1.6, 0.08, 0.5)
			lamp.mesh = lamp_mesh
			lamp.material_override = _emissive(accent, 3.0)
			lamp.position = light.position + Vector3(0, 0.35, 0)
			root.add_child(lamp)

		var name_label := Label3D.new()
		name_label.text = GameState.text(room.get("label", room.get("id", ""))).to_upper()
		name_label.font_size = 48
		name_label.pixel_size = 0.008
		name_label.modulate = accent
		name_label.outline_size = 0
		name_label.position = Vector3(x0 + 3.4, 2.75, -ROOM_DEPTH * 0.5 + 0.05)
		root.add_child(name_label)

		if kind == "dock" or kind == "deck":
			_add_window_band(center, width, ceiling, accent)
		elif kind == "rows" or kind == "atrium":
			_add_planter(center, width)


func _add_window_band(center: float, width: float, ceiling: float, accent: Color) -> void:
	var glass := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width * 0.8, 1.5, 0.08)
	glass.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(accent.r, accent.g, accent.b, 0.14)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = accent
	mat.emission_energy_multiplier = 0.6
	glass.material_override = mat
	glass.position = Vector3(center, ceiling * 0.62, -ROOM_DEPTH * 0.5 - 0.05)
	root.add_child(glass)


func _add_planter(center: float, width: float) -> void:
	var row := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width * 0.85, 0.35, 0.9)
	row.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#1c3324")
	mat.roughness = 0.9
	row.material_override = mat
	row.position = Vector3(center, 0.18, 1.4)
	root.add_child(row)


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.4
	return mat


func _instance_module(module: String, at: Vector3, rotation_y: float) -> Node3D:
	var path := MODELS + module + ".glb"
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var node := scene.instantiate() as Node3D
	node.position = at
	node.rotation.y = rotation_y
	return node


func _build_doors() -> void:
	for door_value: Variant in data.get("doors", []):
		var entry: Dictionary = door_value
		var door := StationDoor.new()
		door.configure(entry)
		door.name = "Door_" + str(entry.get("id", "door"))
		root.add_child(door)
		doors.append(door)


func _build_props() -> void:
	for prop_value: Variant in data.get("props", []):
		var entry: Dictionary = prop_value
		var node := _instance_module(str(entry.get("module", "")), Vector3(float(entry.get("x", 0.0)), float(entry.get("y", 0.0)), float(entry.get("z", 0.0))), float(entry.get("rot", 0.0)))
		if node:
			root.add_child(node)


func _build_interactables() -> void:
	for item_value: Variant in data.get("interactables", []):
		var entry: Dictionary = item_value
		var node := Interactable.new()
		node.name = "Use_" + str(entry.get("id", "item"))
		node.configure(entry)
		root.add_child(node)
		interactables.append(node)


func _build_triggers() -> void:
	for trigger_value: Variant in data.get("triggers", []):
		var entry: Dictionary = trigger_value
		var node := TriggerArea.new()
		node.name = "Trigger_" + str(entry.get("id", "trigger"))
		node.configure(entry)
		root.add_child(node)
		triggers.append(node)


func _build_bounds() -> void:
	for x in [min_x - 1.2, max_x + 1.2]:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = Vector3(x, 3.0, 0)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.6, 6.0, ROOM_DEPTH)
		shape.shape = box
		body.add_child(shape)
		root.add_child(body)
	# One front wall closes the corridor; it used to be added twice.
	var front := StaticBody3D.new()
	front.collision_layer = 1
	front.collision_mask = 0
	front.position = Vector3((min_x + max_x) * 0.5, 2.0, 3.4)
	var front_shape := CollisionShape3D.new()
	var front_box := BoxShape3D.new()
	front_box.size = Vector3(max_x - min_x + 6.0, 4.0, 0.4)
	front_shape.shape = front_box
	front.add_child(front_shape)
	root.add_child(front)
