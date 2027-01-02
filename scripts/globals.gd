extends Node
## Global data: roster, venues, selections, input map, UI theme and synthesised audio.

const HALF_L := 20.0
const HALF_W := 13.0
const GOAL_HALF := 2.4
const GOAL_H := 2.3

# speed, dribble (skill), shot, passing, defence, keeper  (0..100)
const ROSTER := [
	{"name": "سيف", "nick": "الصقر", "model": "a", "skin": Color(0.72, 0.50, 0.38), "hair": Color(0.06, 0.04, 0.03), "h": 1.00, "spd": 86, "drb": 90, "sht": 80, "pas": 84, "def": 55, "gk": 20},
	{"name": "كرّار", "nick": "المدفع", "model": "d", "skin": Color(0.66, 0.45, 0.33), "hair": Color(0.05, 0.03, 0.02), "h": 1.02, "spd": 74, "drb": 72, "sht": 93, "pas": 80, "def": 64, "gk": 30},
	{"name": "يونس", "nick": "الجدار", "model": "b", "skin": Color(0.36, 0.22, 0.15), "hair": Color(0.03, 0.02, 0.02), "h": 1.05, "spd": 72, "drb": 60, "sht": 70, "pas": 66, "def": 91, "gk": 62},
	{"name": "مصطفى", "nick": "البرق", "model": "c", "skin": Color(0.78, 0.57, 0.43), "hair": Color(0.08, 0.05, 0.03), "h": 0.97, "spd": 95, "drb": 82, "sht": 72, "pas": 74, "def": 50, "gk": 15},
	{"name": "حيدر", "nick": "القفاز", "model": "a", "skin": Color(0.68, 0.47, 0.35), "hair": Color(0.04, 0.03, 0.02), "h": 1.06, "spd": 66, "drb": 55, "sht": 58, "pas": 62, "def": 70, "gk": 92},
	{"name": "آلان", "nick": "الساحر", "model": "c", "skin": Color(0.80, 0.60, 0.47), "hair": Color(0.22, 0.13, 0.06), "h": 0.98, "spd": 82, "drb": 95, "sht": 75, "pas": 93, "def": 45, "gk": 18},
	{"name": "عمر", "nick": "المحرّك", "model": "d", "skin": Color(0.55, 0.36, 0.25), "hair": Color(0.04, 0.02, 0.02), "h": 1.00, "spd": 83, "drb": 76, "sht": 78, "pas": 88, "def": 80, "gk": 35},
	{"name": "إيثان", "nick": "الصخرة", "model": "b", "skin": Color(0.45, 0.29, 0.20), "hair": Color(0.02, 0.02, 0.02), "h": 1.03, "spd": 80, "drb": 68, "sht": 82, "pas": 70, "def": 84, "gk": 40},
	{"name": "رامي", "nick": "القناص", "model": "a", "skin": Color(0.76, 0.54, 0.41), "hair": Color(0.14, 0.08, 0.04), "h": 0.99, "spd": 79, "drb": 80, "sht": 89, "pas": 78, "def": 52, "gk": 22},
	{"name": "زيد", "nick": "الأخطبوط", "model": "d", "skin": Color(0.70, 0.49, 0.37), "hair": Color(0.07, 0.04, 0.03), "h": 1.04, "spd": 70, "drb": 58, "sht": 60, "pas": 60, "def": 66, "gk": 86},
]

const VENUES := [
	{"name": "ساحة الحديد", "desc": "إسفلت مبلل، جدران طابوق وأضواء كاشفة", "ground": Color(0.085, 0.095, 0.11), "paint": Color(0.16, 0.30, 0.34), "line": Color(0.86, 0.88, 0.9), "wall": Color(0.27, 0.10, 0.07), "accent": Color(0.15, 0.85, 0.95), "sky": Color(0.012, 0.018, 0.045), "lamp": Color(0.82, 0.90, 1.0), "wet": 0.6},
	{"name": "الزقاق العتيق", "desc": "حجر دافئ وفوانيس بأجواء المدينة القديمة", "ground": Color(0.20, 0.15, 0.11), "paint": Color(0.33, 0.13, 0.08), "line": Color(0.93, 0.85, 0.66), "wall": Color(0.48, 0.36, 0.22), "accent": Color(1.0, 0.65, 0.2), "sky": Color(0.04, 0.022, 0.05), "lamp": Color(1.0, 0.80, 0.55), "wet": 0.1},
	{"name": "سطح المدينة", "desc": "عشب صناعي أزرق فوق ناطحات السحاب", "ground": Color(0.03, 0.10, 0.17), "paint": Color(0.05, 0.16, 0.25), "line": Color(0.95, 0.97, 1.0), "wall": Color(0.09, 0.10, 0.13), "accent": Color(1.0, 0.2, 0.55), "sky": Color(0.02, 0.01, 0.06), "lamp": Color(0.90, 0.88, 1.0), "wet": 0.25},
]

const TEAM_KITS := [
	{"name": "الصقور", "tag": "FALCONS", "district": "الحي الشرقي", "shirt": Color(0.72, 0.045, 0.075), "shorts": Color(0.035, 0.045, 0.065), "trim": Color(0.98, 0.72, 0.18), "keeper": Color(0.96, 0.58, 0.04)},
	{"name": "الذئاب", "tag": "WOLVES", "district": "الميناء القديم", "shirt": Color(0.88, 0.90, 0.92), "shorts": Color(0.035, 0.10, 0.24), "trim": Color(0.20, 0.62, 0.95), "keeper": Color(0.04, 0.58, 0.37)},
	{"name": "العاصفة", "tag": "STORM", "district": "وسط المدينة", "shirt": Color(0.035, 0.25, 0.62), "shorts": Color(0.025, 0.045, 0.10), "trim": Color(0.25, 0.82, 0.98), "keeper": Color(0.92, 0.30, 0.08)},
	{"name": "النمور", "tag": "TIGERS", "district": "السوق الليلي", "shirt": Color(0.96, 0.48, 0.035), "shorts": Color(0.075, 0.065, 0.055), "trim": Color(1.0, 0.83, 0.32), "keeper": Color(0.42, 0.16, 0.62)}
]

var home_kit := 0
var away_kit := 1
var team_home: Array = [0, 1, 2, 3, 4]
var venue := 0
var match_seconds := 180.0
var goal_limit := 7
var font: Font
var _sounds := {}


func _ready() -> void:
	font = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	ThemeDB.fallback_font = font  # Arabic glyphs everywhere, including the web build
	_setup_input()
	_build_sounds()


func away_team(home: Array) -> Array:
	var rest: Array = []
	for i in ROSTER.size():
		if not home.has(i):
			rest.append(i)
	return rest.slice(0, 5)


## Index (inside the team array) of the best goalkeeper.
func keeper_slot(team: Array) -> int:
	var best := 0
	for i in team.size():
		if ROSTER[team[i]]["gk"] > ROSTER[team[best]]["gk"]:
			best = i
	return best


func _setup_input() -> void:
	var map := {
		"move_up": [[KEY_W, KEY_UP], [], [JOY_AXIS_LEFT_Y, -1.0]],
		"move_down": [[KEY_S, KEY_DOWN], [], [JOY_AXIS_LEFT_Y, 1.0]],
		"move_left": [[KEY_A, KEY_LEFT], [], [JOY_AXIS_LEFT_X, -1.0]],
		"move_right": [[KEY_D, KEY_RIGHT], [], [JOY_AXIS_LEFT_X, 1.0]],
		"sprint": [[KEY_SHIFT], [JOY_BUTTON_RIGHT_SHOULDER], []],
		"pass": [[KEY_J], [JOY_BUTTON_A], []],
		"lob": [[KEY_I], [JOY_BUTTON_LEFT_SHOULDER], []],
		"through": [[KEY_O], [JOY_BUTTON_Y], []],
		"shoot": [[KEY_K], [JOY_BUTTON_X], []],
		"skill": [[KEY_L, KEY_SPACE], [JOY_BUTTON_B], []],
		"street": [[KEY_H], [], []],
		"camera": [[KEY_C], [JOY_BUTTON_BACK], []],
		"pause": [[KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], []],
	}
	for action in map:
		InputMap.add_action(action, 0.25)
		for k in map[action][0]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
		for b in map[action][1]:
			var j := InputEventJoypadButton.new()
			j.button_index = b
			InputMap.action_add_event(action, j)
		var axis: Array = map[action][2]
		if axis.size() == 2:
			var m := InputEventJoypadMotion.new()
			m.axis = axis[0]
			m.axis_value = axis[1]
			InputMap.action_add_event(action, m)


func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 22
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.04, 0.06, 0.1, 0.86)
		s.border_color = Color(1, 1, 1, 0.12)
		s.set_border_width_all(1)
		s.border_width_right = 6
		s.set_corner_radius_all(4)
		s.set_content_margin_all(12)
		if state == "hover" or state == "focus":
			s.bg_color = Color(0.08, 0.14, 0.2, 0.95)
			s.border_color = Color(1.0, 0.76, 0.12)
		if state == "pressed":
			s.bg_color = Color(0.95, 0.68, 0.08, 0.95)
			s.border_color = Color.WHITE
		t.set_stylebox(state, "Button", s)
	t.set_color("font_pressed_color", "Button", Color(0.05, 0.05, 0.08))
	t.set_color("font_hover_pressed_color", "Button", Color(0.05, 0.05, 0.08))
	return t


# ------------------------------------------------------------------ audio
func _make(seconds: float, gen: Callable, loop := false) -> AudioStreamWAV:
	var rate := 22050
	var n := int(seconds * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var low := [0.0]
	for i in n:
		var v: float = gen.call(float(i) / rate, rng, low)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w


func _build_sounds() -> void:
	_sounds["kick"] = _make(0.18, func(t: float, r: RandomNumberGenerator, _l: Array) -> float:
		return (sin(TAU * (130.0 - 300.0 * t) * t) * 0.8 + r.randf_range(-0.5, 0.5) * exp(-t * 60.0)) * exp(-t * 22.0))
	_sounds["wall"] = _make(0.25, func(t: float, r: RandomNumberGenerator, _l: Array) -> float:
		return (sin(TAU * 210.0 * t) * 0.3 + r.randf_range(-0.3, 0.3)) * exp(-t * 18.0))
	_sounds["horn"] = _make(0.9, func(t: float, _r: RandomNumberGenerator, _l: Array) -> float:
		return (signf(sin(TAU * 220.0 * t)) + signf(sin(TAU * 277.0 * t))) * 0.16 * minf(1.0, (0.9 - t) * 6.0))
	_sounds["surge"] = _make(1.2, func(t: float, r: RandomNumberGenerator, _l: Array) -> float:
		return (sin(TAU * (80.0 + 500.0 * t * t) * t) * 0.35 + r.randf_range(-0.2, 0.2) * t) * minf(1.0, (1.2 - t) * 4.0))
	_sounds["flair"] = _make(0.34, func(t: float, r: RandomNumberGenerator, _l: Array) -> float:
		return (sin(TAU * (520.0 - 260.0 * t) * t) * 0.28 + r.randf_range(-0.22, 0.22) * exp(-t * 14.0)) * exp(-t * 8.0))
	_sounds["panna"] = _make(0.82, func(t: float, r: RandomNumberGenerator, _l: Array) -> float:
		var hit := sin(TAU * 92.0 * t) * exp(-t * 10.0) * 0.42
		var crowd := (sin(TAU * 660.0 * t) + sin(TAU * 880.0 * t)) * exp(-t * 4.0) * 0.12
		return hit + crowd + r.randf_range(-0.12, 0.12) * exp(-t * 18.0))
	_sounds["cheer"] = _make(2.5, func(t: float, r: RandomNumberGenerator, l: Array) -> float:
		l[0] += (r.randf_range(-1.0, 1.0) - l[0]) * 0.25
		return l[0] * minf(t * 5.0, 1.0) * minf(1.0, (2.5 - t)) * 0.9)
	_sounds["crowd"] = _make(3.0, func(t: float, r: RandomNumberGenerator, l: Array) -> float:
		l[0] += (r.randf_range(-1.0, 1.0) - l[0]) * 0.07
		return l[0] * (0.5 + 0.12 * sin(TAU * t / 3.0 * 2.0)), true)


func play(sound: String, db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _sounds[sound]
	p.volume_db = db
	add_child(p)
	p.play()
	if sound != "crowd":
		p.finished.connect(p.queue_free)
	return p
