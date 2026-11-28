class_name TriggerArea
extends Area3D
## One-shot narrative trigger placed along the corridor.

signal fired(data: Dictionary)

var trigger_id := ""
var data: Dictionary = {}
var _used := false


func configure(entry: Dictionary) -> void:
	data = entry
	trigger_id = str(entry.get("id", ""))
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	position = Vector3(float(entry.get("x", 0.0)), float(entry.get("y", 1.2)), 0.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 3.0, 2.0)
	shape.shape = box
	add_child(shape)
	_used = bool(GameState.get_flag("trigger_" + trigger_id, false))
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _used or not body.is_in_group("player"):
		return
	_used = true
	GameState.set_flag("trigger_" + trigger_id, true)
	fired.emit(data)
