class_name TouchControls
extends Control
## Virtual joystick and buttons for phones (drives the same input actions as a keyboard).

const BUTTONS := [
	["shoot", "تسديد", Vector2(-120, -120), 62.0],
	["pass", "تمرير", Vector2(-260, -95), 52.0],
	["skill", "مهارة", Vector2(-130, -265), 52.0],
	["lob", "عالية", Vector2(-385, -212), 46.0],
	["through", "بينية", Vector2(-395, -95), 46.0],
	["sprint", "جري", Vector2(-270, -225), 50.0],
	["surge", "انفجار", Vector2(-75, -385), 44.0],
	["pause", "II", Vector2(-50, -560), 28.0],
]

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _held := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _button_at(p: Vector2) -> String:
	for b in BUTTONS:
		if p.distance_to(size + b[2]) < b[3] + 14.0:
			return b[0]
	return ""


func _set_stick(v: Vector2) -> void:
	_stick = v
	for pair in [["move_left", -v.x], ["move_right", v.x], ["move_up", -v.y], ["move_down", v.y]]:
		if pair[1] > 0.15:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var p: Vector2 = make_input_local(event).position
		if event.pressed:
			var b := _button_at(p)
			if b != "":
				_held[event.index] = b
				Input.action_press(b)
			elif p.x < size.x * 0.45 and _stick_id < 0:
				_stick_id = event.index
				_stick_origin = p
		else:
			if event.index == _stick_id:
				_stick_id = -1
				_set_stick(Vector2.ZERO)
			elif _held.has(event.index):
				Input.action_release(_held[event.index])
				_held.erase(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_id:
		var p2: Vector2 = make_input_local(event).position
		_set_stick(((p2 - _stick_origin) / 80.0).limit_length(1.0))
		queue_redraw()


func _exit_tree() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "shoot", "pass", "lob", "through", "skill", "sprint", "surge", "pause"]:
		Input.action_release(a)


func _draw() -> void:
	var base := _stick_origin if _stick_id >= 0 else Vector2(170, size.y - 190)
	draw_circle(base, 85, Color(1, 1, 1, 0.08))
	draw_arc(base, 85, 0, TAU, 40, Color(1, 1, 1, 0.3), 2.0)
	draw_circle(base + _stick * 70.0, 36, Color(1, 1, 1, 0.35))
	for b in BUTTONS:
		var c: Vector2 = size + b[2]
		var on: bool = _held.values().has(b[0])
		draw_circle(c, b[3], Color(1.0, 0.7, 0.1, 0.6) if on else Color(0.02, 0.04, 0.08, 0.5))
		draw_arc(c, b[3], 0, TAU, 40, Color(1, 1, 1, 0.45), 2.0)
		draw_string(G.font, c + Vector2(-60, 7), b[1], HORIZONTAL_ALIGNMENT_CENTER, 120, 19, Color.WHITE)
