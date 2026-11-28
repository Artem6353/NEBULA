class_name CameraRig
extends Camera3D
## Fixed side view with soft horizontal follow; vertical drift is damped.

var target: Node3D
var height := 3.4
var distance := 13.0
var look_offset := 1.2
var _shake := 0.0


func setup(follow_target: Node3D, camera_height: float, camera_distance: float) -> void:
	target = follow_target
	height = camera_height
	distance = camera_distance
	if target:
		global_position = Vector3(target.global_position.x, height, distance)


func _process(delta: float) -> void:
	if target == null:
		return
	var desired_x := target.global_position.x
	var follow := 1.0 - pow(0.001, delta)
	var pos := global_position
	pos.x = lerpf(pos.x, desired_x + 1.2, follow)
	pos.y = lerpf(pos.y, height + (target.global_position.y - 1.0) * 0.18, follow)
	pos.z = distance
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 2.5)
		pos.x += randf_range(-_shake, _shake) * 0.25
		pos.y += randf_range(-_shake, _shake) * 0.25
	global_position = pos
	look_at(Vector3(pos.x, look_offset + (target.global_position.y - 1.0) * 0.1, 0.0))


func shake(amount: float = 0.5) -> void:
	_shake = maxf(_shake, amount)
