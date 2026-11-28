class_name Player
extends CharacterBody3D
## Side-view astronaut: run, jump, and a limited echo pulse that reveals hidden traces.

signal interact_pressed
signal pulse_used(origin: Vector3, radius: float)
signal pulse_empty

const SPEED := 6.4
const ACCEL := 46.0
const AIR_ACCEL := 20.0
const JUMP_VELOCITY := 9.4
const GRAVITY := 26.0
const PIXEL_SIZE := 0.007
## The lowest opaque foot row is 251/256; placing it on the capsule foot keeps
## every idle/walk frame at or above the floor instead of letting a toe clip.
const SPRITE_Y := 0.961
const PULSE_RADIUS := 13.0

const ANIMS := {
	"idle": {"frames": 4, "fps": 7.0, "loop": true},
	"walk": {"frames": 6, "fps": 11.0, "loop": true},
	"jump": {"frames": 2, "fps": 5.0, "loop": false},
	"scan": {"frames": 4, "fps": 10.0, "loop": false},
	"interact": {"frames": 2, "fps": 6.0, "loop": false},
}

var input_locked := false
var max_charges := 2
var charges := 2
var facing := 1.0
var anim := "idle"

var _sprite: Sprite3D
var _strips: Dictionary = {}
var _frame_index := 0
var _frame_time := 0.0
var _state_timer := 0.0
var _step_timer := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	_build_body()
	_load_strips()
	max_charges = GameState.echo_max_charges
	charges = max_charges
	_apply_anim("idle")


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.6
	shape.shape = capsule
	shape.position = Vector3(0, 0.9, 0)
	add_child(shape)

	_sprite = Sprite3D.new()
	_sprite.pixel_size = PIXEL_SIZE
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector3(0, SPRITE_Y, 0.05)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(_sprite)

	var glow := OmniLight3D.new()
	glow.light_color = Color("#63d6c4")
	glow.light_energy = 0.35
	glow.omni_range = 3.2
	glow.position = Vector3(0, 1.1, 0.4)
	add_child(glow)


func _load_strips() -> void:
	for key: String in ANIMS.keys():
		var path := "res://assets/sprites/char_%s.png" % key
		if ResourceLoader.exists(path):
			_strips[key] = load(path)
	if _strips.has("idle"):
		_sprite.texture = _strips["idle"]


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var direction := 0.0
	if not input_locked:
		direction = Input.get_axis("move_left", "move_right")
	var target := direction * SPEED
	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, target, accel * delta)
	if absf(direction) > 0.01:
		facing = signf(direction)

	if not input_locked and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		AudioManager.play_sfx("sfx_jump", "SFX", randf_range(0.96, 1.04))

	move_and_slide()
	_update_animation(delta)


func _update_animation(delta: float) -> void:
	_state_timer = maxf(0.0, _state_timer - delta)
	var next := "idle"
	if _state_timer > 0.0:
		next = anim
	elif not is_on_floor():
		next = "jump"
	elif absf(velocity.x) > 0.6:
		next = "walk"
	if next != anim:
		_apply_anim(next)

	var config: Dictionary = ANIMS[anim]
	_frame_time += delta
	var frame_duration := 1.0 / float(config["fps"])
	if _frame_time >= frame_duration:
		_frame_time = 0.0
		_frame_index += 1
		if _frame_index >= int(config["frames"]):
			_frame_index = 0 if bool(config["loop"]) else int(config["frames"]) - 1
			if not bool(config["loop"]):
				_state_timer = 0.0
	_sprite.frame = _frame_index
	_sprite.flip_h = facing < 0.0

	if anim == "walk" and is_on_floor():
		_step_timer += delta
		if _step_timer > 0.32:
			_step_timer = 0.0
			AudioManager.play_sfx("sfx_step", "SFX", randf_range(0.9, 1.1))


func _apply_anim(name_value: String) -> void:
	if not ANIMS.has(name_value):
		return
	anim = name_value
	_frame_index = 0
	_frame_time = 0.0
	if _strips.has(name_value):
		_sprite.texture = _strips[name_value]
	_sprite.hframes = int(ANIMS[name_value]["frames"])
	_sprite.frame = 0
	if name_value in ["scan", "interact"]:
		_state_timer = 0.45


func _unhandled_input(event: InputEvent) -> void:
	if input_locked:
		return
	if event.is_action_pressed("interact"):
		interact_pressed.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("echo_pulse"):
		try_pulse()
		get_viewport().set_input_as_handled()


func try_pulse() -> void:
	if charges <= 0:
		pulse_empty.emit()
		AudioManager.play_sfx("sfx_error", "UI", 1.2)
		return
	charges -= 1
	_apply_anim("scan")
	AudioManager.play_sfx("sfx_pulse", "SFX", 1.0)
	pulse_used.emit(global_position, PULSE_RADIUS)


func recharge() -> void:
	charges = max_charges


func face_towards(world_x: float) -> void:
	facing = signf(world_x - global_position.x) if absf(world_x - global_position.x) > 0.2 else facing
