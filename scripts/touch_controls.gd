class_name TouchControls
extends Control
## Compact FIFA Street-inspired mobile layout with possession-aware PES-style actions.
## Layout is stored per device in user://street_touch_layout.cfg.

const ACTIONS := ["shoot", "pass", "skill", "street", "sprint"]
const DEFAULT_POS := {
	"shoot": Vector2(0.91, 0.60),
	"pass": Vector2(0.77, 0.86),
	"skill": Vector2(0.91, 0.86),
	"street": Vector2(0.77, 0.70),
	"sprint": Vector2(0.77, 0.60)
}
const DEFAULT_SIZE := {"shoot": 46.0, "pass": 42.0, "skill": 40.0, "street": 36.0, "sprint": 36.0}

var match_ref: Match
var _positions: Dictionary = {}
var _sizes: Dictionary = {}
var _held: Dictionary = {}
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _edit_mode := false
var _selected := ""
var _drag_id := -1
var _drag_offset := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_load_layout()

func _load_layout() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://street_touch_layout.cfg") == OK:
		for key in ACTIONS:
			_positions[key] = cfg.get_value("layout", key + "_pos", DEFAULT_POS[key])
			_sizes[key] = cfg.get_value("layout", key + "_size", DEFAULT_SIZE[key])
	else:
		_positions = DEFAULT_POS.duplicate(true)
		_sizes = DEFAULT_SIZE.duplicate(true)

func _save_layout() -> void:
	var cfg := ConfigFile.new()
	for key in ACTIONS:
		cfg.set_value("layout", key + "_pos", _positions[key])
		cfg.set_value("layout", key + "_size", _sizes[key])
	cfg.save("user://street_touch_layout.cfg")

func _has_ball() -> bool:
	return match_ref != null and match_ref.owner_p != null and match_ref.owner_p.team == 0

func _center(key: String) -> Vector2:
	return Vector2(_positions[key]) * size

func _key_at(p: Vector2) -> String:
	for key in ACTIONS:
		if key in ["shoot", "street"] and not _has_ball() and not _edit_mode:
			continue
		if p.distance_to(_center(key)) <= float(_sizes[key]) + 12.0:
			return key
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
			if p.x < 82.0 and p.y < 82.0:
				_edit_mode = not _edit_mode
				_selected = ""
				queue_redraw()
				return
			if _edit_mode:
				if _selected != "":
					var c := _center(_selected)
					var r: float = _sizes[_selected]
					if p.distance_to(c + Vector2(r + 20, 0)) < 22.0:
						_sizes[_selected] = minf(86.0, r + 4.0)
						_save_layout()
						queue_redraw()
						return
					if p.distance_to(c + Vector2(-r - 20, 0)) < 22.0:
						_sizes[_selected] = maxf(30.0, r - 4.0)
						_save_layout()
						queue_redraw()
						return
				var picked := _key_at(p)
				if picked != "":
					_selected = picked
					_drag_id = event.index
					_drag_offset = _center(picked) - p
				queue_redraw()
				return
			var key := _key_at(p)
			if key != "":
				_held[event.index] = key
				Input.action_press(key)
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
			if event.index == _drag_id:
				_drag_id = -1
				_save_layout()
		queue_redraw()
	elif event is InputEventScreenDrag:
		var p2: Vector2 = make_input_local(event).position
		if _edit_mode and event.index == _drag_id and _selected != "":
			var c := p2 + _drag_offset
			_positions[_selected] = Vector2(clampf(c.x / size.x, 0.08, 0.97), clampf(c.y / size.y, 0.12, 0.97))
			queue_redraw()
		elif event.index == _stick_id:
			_set_stick(((p2 - _stick_origin) / 80.0).limit_length(1.0))
			queue_redraw()

func _exit_tree() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "shoot", "pass", "skill", "street", "sprint"]:
		Input.action_release(a)

func _label_for(key: String) -> String:
	var have := _has_ball()
	match key:
		"shoot": return "تسديد" if have or _edit_mode else ""
		"pass": return "تمرير" if have else "تبديل"
		"skill": return "مراوغة" if have else "افتكاك"
		"street": return "حركة شارع" if have else ""
		"sprint": return "ركض"
	return ""

func _draw() -> void:
	var base := _stick_origin if _stick_id >= 0 else Vector2(150, size.y - 145)
	draw_circle(base, 72, Color(1, 1, 1, 0.07))
	draw_arc(base, 72, 0, TAU, 40, Color(1, 1, 1, 0.28), 2.0)
	draw_circle(base + _stick * 58.0, 29, Color(1, 1, 1, 0.34))
	draw_circle(Vector2(42, 42), 23, Color(0.02, 0.04, 0.08, 0.72))
	draw_string(G.font, Vector2(29, 49), "⚙", HORIZONTAL_ALIGNMENT_LEFT, 30, 20, Color.WHITE)
	for key in ACTIONS:
		if key == "shoot" and not _has_ball() and not _edit_mode:
			continue
		var c := _center(key)
		var r: float = _sizes[key]
		var active: bool = _held.values().has(key)
		var selected: bool = _edit_mode and _selected == key
		var fill := Color(1.0, 0.67, 0.12, 0.78) if active else Color(0.02, 0.04, 0.08, 0.58)
		draw_circle(c, r, fill)
		draw_arc(c, r, 0, TAU, 40, Color(1, 1, 1, 0.65 if selected else 0.38), 2.5 if selected else 1.8)
		draw_string(G.font, c + Vector2(-r, 7), _label_for(key), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 18, Color.WHITE)
		if selected:
			draw_circle(c + Vector2(r + 20, 0), 18, Color(0.1, 0.65, 0.25, 0.95))
			draw_string(G.font, c + Vector2(r + 14, 7), "+", HORIZONTAL_ALIGNMENT_LEFT, 20, 20, Color.WHITE)
			draw_circle(c + Vector2(-r - 20, 0), 18, Color(0.7, 0.18, 0.12, 0.95))
			draw_string(G.font, c + Vector2(-r - 26, 7), "-", HORIZONTAL_ALIGNMENT_LEFT, 20, 20, Color.WHITE)
	if _edit_mode:
		draw_string(G.font, Vector2(90, 128), "اسحب الزر لتغيير مكانه — حدده ثم +/- للحجم", HORIZONTAL_ALIGNMENT_LEFT, size.x - 110, 18, Color(1, 0.85, 0.35))
