extends Control

## On-screen touch controls for the Android build.
##
## Layout:
##   - left half  : dynamic movement joystick (appears where you put your thumb)
##   - right half : drag to orbit the camera
##   - bottom-right circle : jump (tap twice for the double jump)
##   - two fingers : pinch to zoom
##
## It feeds the project's existing input actions (move_*, camera_*, jump, zoom_*)
## with Input.action_press(), so player.gd and view.gd stay untouched and the
## keyboard / gamepad controls keep working on PC.

@export_group("Joystick")
@export var joystick_radius: float = 130.0
@export var joystick_dead_zone: float = 0.18

@export_group("Camera")
## Screen pixels -> action strength. Higher = faster camera.
@export var look_sensitivity: float = 0.06
@export var zoom_sensitivity: float = 0.02

@export_group("Jump button")
@export var jump_button_radius: float = 95.0
## Distance of the jump button's centre from the bottom-right corner.
@export var jump_button_margin: Vector2 = Vector2(170.0, 170.0)

@export_group("Debug")
## Draw and run the controls even on a device without a touchscreen.
@export var force_enabled: bool = false

# Every finger currently on the screen: touch index -> position.
var _touches: Dictionary = {}

# Movement joystick
var _move_index: int = -1
var _move_origin: Vector2 = Vector2.ZERO
var _move_vector: Vector2 = Vector2.ZERO

# Camera / zoom fingers (right half of the screen)
var _look_indices: Array[int] = []
var _look_delta: Vector2 = Vector2.ZERO
var _pinch_distance: float = -1.0
var _zoom_amount: float = 0.0

# Jump button
var _jump_index: int = -1
var _jump_hold_frames: int = 0

# Actions this node is currently holding down, so it never releases an action
# that the keyboard or a gamepad is holding.
var _held: Dictionary = {}

var _enabled: bool = false


func _ready() -> void:
	_enabled = force_enabled or DisplayServer.is_touchscreen_available()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(_enabled)
	set_process_input(_enabled)


# --- Input -------------------------------------------------------------------


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
	elif event is InputEventScreenDrag:
		_touch_drag(event.index, event.position, event.relative)


func _touch_down(index: int, position: Vector2) -> void:
	_touches[index] = position

	if _jump_index == -1 and position.distance_to(_jump_button_center()) <= jump_button_radius:
		_jump_index = index
		_press_jump()
		return

	if _move_index == -1 and position.x < size.x * 0.5:
		_move_index = index
		_move_origin = position
		_move_vector = Vector2.ZERO
		return

	_look_indices.append(index)
	if _look_indices.size() == 2:
		_pinch_distance = _touch_position(_look_indices[0]).distance_to(_touch_position(_look_indices[1]))


func _touch_up(index: int) -> void:
	_touches.erase(index)

	if index == _move_index:
		_move_index = -1
		_move_vector = Vector2.ZERO

	if index == _jump_index:
		_jump_index = -1

	_look_indices.erase(index)
	if _look_indices.size() < 2:
		_pinch_distance = -1.0


func _touch_drag(index: int, position: Vector2, relative: Vector2) -> void:
	_touches[index] = position

	if index == _move_index:
		var vector := (position - _move_origin) / joystick_radius
		if vector.length() > 1.0:
			vector = vector.normalized()
			# Let the joystick's centre trail the thumb once it hits the edge.
			_move_origin = position - vector * joystick_radius
		_move_vector = vector
		return

	if _look_indices.size() >= 2:
		var distance := _touch_position(_look_indices[0]).distance_to(_touch_position(_look_indices[1]))
		if _pinch_distance > 0.0:
			_zoom_amount += (_pinch_distance - distance) * zoom_sensitivity
		_pinch_distance = distance
	elif _look_indices.size() == 1 and index == _look_indices[0]:
		_look_delta += relative


# --- Driving the input actions ----------------------------------------------


func _process(_delta: float) -> void:
	# Movement
	if _move_index != -1:
		_set_axis("move_left", "move_right", _move_vector.x, joystick_dead_zone)
		_set_axis("move_forward", "move_back", _move_vector.y, joystick_dead_zone)
	else:
		_release_axis("move_left", "move_right")
		_release_axis("move_forward", "move_back")

	# Camera rotation — the delta is rebuilt from drag events every frame, so it
	# falls back to zero on its own as soon as the thumb stops moving.
	var look := _look_delta * look_sensitivity
	_set_axis("camera_left", "camera_right", clampf(look.x, -1.0, 1.0), 0.0)
	_set_axis("camera_up", "camera_down", clampf(look.y, -1.0, 1.0), 0.0)
	_look_delta = Vector2.ZERO

	# Pinch zoom
	_set_axis("zoom_in", "zoom_out", clampf(_zoom_amount, -1.0, 1.0), 0.0)
	_zoom_amount = 0.0

	# Jump needs to stay down for a couple of frames so that
	# Input.is_action_just_pressed() in player.gd sees it.
	if _jump_hold_frames > 0:
		_jump_hold_frames -= 1
		if _jump_hold_frames == 0:
			_set_action("jump", 0.0)

	queue_redraw()


func _press_jump() -> void:
	_set_action("jump", 1.0)
	_jump_hold_frames = 3


func _set_axis(negative_action: StringName, positive_action: StringName, value: float, dead_zone: float) -> void:
	if value < -dead_zone:
		_set_action(positive_action, 0.0)
		_set_action(negative_action, absf(value))
	elif value > dead_zone:
		_set_action(negative_action, 0.0)
		_set_action(positive_action, absf(value))
	else:
		_release_axis(negative_action, positive_action)


func _release_axis(negative_action: StringName, positive_action: StringName) -> void:
	_set_action(negative_action, 0.0)
	_set_action(positive_action, 0.0)


func _set_action(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
		_held[action] = true
	elif _held.has(action):
		Input.action_release(action)
		_held.erase(action)


func _touch_position(index: int) -> Vector2:
	return _touches.get(index, Vector2.ZERO)


func _jump_button_center() -> Vector2:
	return size - jump_button_margin


# --- Drawing -----------------------------------------------------------------


func _draw() -> void:
	if not _enabled:
		return

	_draw_jump_button()

	if _move_index != -1:
		_draw_joystick(_move_origin, _move_vector)
	else:
		# Faint hint of where the joystick lives before the thumb lands.
		var hint := Vector2(joystick_radius + 60.0, size.y - joystick_radius - 60.0)
		draw_arc(hint, joystick_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 4.0, true)
		draw_circle(hint, joystick_radius * 0.33, Color(1, 1, 1, 0.12))


func _draw_joystick(center: Vector2, vector: Vector2) -> void:
	draw_circle(center, joystick_radius, Color(0, 0, 0, 0.12))
	draw_arc(center, joystick_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.3), 4.0, true)
	draw_circle(center + vector * joystick_radius, joystick_radius * 0.33, Color(1, 1, 1, 0.45))


func _draw_jump_button() -> void:
	var center := _jump_button_center()
	var pressed := _jump_index != -1
	var alpha := 0.45 if pressed else 0.25

	draw_circle(center, jump_button_radius, Color(0, 0, 0, 0.12))
	draw_arc(center, jump_button_radius, 0.0, TAU, 48, Color(1, 1, 1, alpha), 5.0, true)

	# Up arrow
	var arrow := jump_button_radius * 0.42
	var color := Color(1, 1, 1, alpha + 0.15)
	draw_polyline(
		PackedVector2Array([
			center + Vector2(-arrow, arrow * 0.45),
			center + Vector2(0.0, -arrow * 0.6),
			center + Vector2(arrow, arrow * 0.45),
		]),
		color,
		6.0,
		true
	)
