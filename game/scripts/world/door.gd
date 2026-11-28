class_name StationDoor
extends StaticBody3D
## A bulkhead that blocks the corridor until its puzzle is solved.

var door_id := ""
var requires := ""
var label: Dictionary = {}
var is_open := false

var _collision: CollisionShape3D
var _left: MeshInstance3D
var _right: MeshInstance3D
var _status: MeshInstance3D


func configure(data: Dictionary) -> void:
	door_id = str(data.get("id", ""))
	requires = str(data.get("requires", ""))
	label = data.get("label", {}) as Dictionary
	collision_layer = 1
	collision_mask = 0
	var x := float(data.get("x", 0.0))
	position = Vector3(x, 0, -0.2)
	_build()
	set_open(requires.is_empty() or GameState.is_solved(requires), false)


func _build() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.075, 0.12, 0.16)
	mat.metallic = 0.7
	mat.roughness = 0.35
	var status_mat := StandardMaterial3D.new()
	status_mat.albedo_color = Color(0.95, 0.48, 0.35)
	status_mat.emission_enabled = true
	status_mat.emission = Color(0.95, 0.48, 0.35)
	status_mat.emission_energy_multiplier = 2.5

	_left = MeshInstance3D.new()
	var left_mesh := BoxMesh.new()
	left_mesh.size = Vector3(1.05, 2.6, 0.28)
	_left.mesh = left_mesh
	_left.material_override = mat
	_left.position = Vector3(-0.6, 1.3, 0)
	add_child(_left)

	_right = MeshInstance3D.new()
	var right_mesh := BoxMesh.new()
	right_mesh.size = Vector3(1.05, 2.6, 0.28)
	_right.mesh = right_mesh
	_right.material_override = mat.duplicate()
	_right.position = Vector3(0.6, 1.3, 0)
	add_child(_right)

	_status = MeshInstance3D.new()
	var status_mesh := BoxMesh.new()
	status_mesh.size = Vector3(1.0, 0.08, 0.06)
	_status.mesh = status_mesh
	_status.material_override = status_mat
	_status.position = Vector3(0, 2.35, -0.18)
	add_child(_status)

	_collision = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.5, 2.9, 0.5)
	_collision.shape = shape
	_collision.position = Vector3(0, 1.45, 0)
	add_child(_collision)

	for side in [-1, 1]:
		var post := MeshInstance3D.new()
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.22, 3.1, 0.4)
		post.mesh = post_mesh
		post.material_override = mat
		post.position = Vector3(side * 1.32, 1.55, 0)
		add_child(post)


func try_open() -> bool:
	if is_open:
		return true
	if requires.is_empty() or GameState.is_solved(requires):
		set_open(true)
		return true
	return false


func set_open(open_value: bool, animate: bool = true) -> void:
	is_open = open_value
	if _collision:
		_collision.disabled = open_value
	if _status:
		var status_mat := _status.material_override as StandardMaterial3D
		if status_mat:
			var color := Color(0.39, 0.84, 0.77) if open_value else Color(0.95, 0.48, 0.35)
			status_mat.albedo_color = color
			status_mat.emission = color
	if not animate:
		if _left:
			_left.position.x = -2.4 if open_value else -0.6
		if _right:
			_right.position.x = 2.4 if open_value else 0.6
		return
	var tween := create_tween().set_parallel(true)
	if _left:
		tween.tween_property(_left, "position:x", -2.4 if open_value else -0.6, 0.6).set_trans(Tween.TRANS_CUBIC)
	if _right:
		tween.tween_property(_right, "position:x", 2.4 if open_value else 0.6, 0.6).set_trans(Tween.TRANS_CUBIC)
