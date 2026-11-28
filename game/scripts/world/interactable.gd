class_name Interactable
extends Area3D
## Anything the player can face and use: logs, artifacts, puzzle consoles, echo nodes.

signal activated(interactable: Interactable)

var kind := "artifact"
var entry_id := ""
var payload: Dictionary = {}
var prompt_key := ""
var activated_once := false

var _visual: Node3D
var _glow: MeshInstance3D
var _hidden_for_echo := false
var _reveal_left := 0.0
var _time := 0.0

const ECHO_REVEAL_SECONDS := 4.0
const ICON_FOR_KIND := {
	"terminal": "document",
	"artifact": "shard",
	"puzzle": "circuit",
	"echo_node": "pulse",
	"finale": "beacon",
}


func configure(data: Dictionary) -> void:
	kind = str(data.get("type", "artifact"))
	entry_id = str(data.get("id", ""))
	payload = data
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.9
	shape.shape = sphere
	add_child(shape)
	position = Vector3(float(data.get("x", 0.0)), float(data.get("y", 1.0)), float(data.get("z", 0.0)))
	_hidden_for_echo = kind == "artifact" and bool(data.get("echo_only", false))
	_build_visual()
	if _hidden_for_echo:
		_visual.visible = false


func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var icon_name: String = ICON_FOR_KIND.get(kind, "shard")
	var icon_path := "res://assets/sprites/icons/%s.png" % icon_name
	var sprite := Sprite3D.new()
	if ResourceLoader.exists(icon_path):
		sprite.texture = load(icon_path)
	sprite.pixel_size = 0.006
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.modulate = Color(1, 1, 1, 0.92)
	sprite.position = Vector3(0, 0.55, 0)
	_visual.add_child(sprite)

	_glow = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	mesh.radial_segments = 12
	mesh.rings = 6
	_glow.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.39, 0.84, 0.77)
	mat.emission_enabled = true
	mat.emission = Color(0.39, 0.84, 0.77)
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.7
	_glow.material_override = mat
	_glow.position = Vector3(0, 0.25, 0)
	_visual.add_child(_glow)


func reveal_for_echo(seconds: float = ECHO_REVEAL_SECONDS) -> void:
	_reveal_left = maxf(_reveal_left, seconds)
	_visual.visible = true


func is_revealed() -> bool:
	return not _hidden_for_echo or _reveal_left > 0.0


func activate() -> void:
	if not is_revealed():
		return
	activated_once = true
	activated.emit(self)


func _process(delta: float) -> void:
	_time += delta
	if _hidden_for_echo and _reveal_left > 0.0:
		_reveal_left -= delta
		if _reveal_left <= 0.0:
			_visual.visible = false
	if _visual and _visual.visible:
		_visual.position.y = sin(_time * 2.0) * 0.06
		if _glow:
			_glow.rotation.y += delta * 1.4
