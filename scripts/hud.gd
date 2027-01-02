class_name HUD
extends CanvasLayer
## Match overlay: scoreboard, Surge meters, power bar, radar, banners and touch controls.

var draw_node: Control
var banner_l: Label
var popup_l: Label
var m: Match
var _banner_t := 0.0
var _popup_t := 0.0
var _impact_t := 0.0
var _impact_strength := 0.0
var _impact_colour := Color.WHITE
var touch: Control


func _ready() -> void:
	draw_node = Control.new()
	draw_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw_node.draw.connect(_paint)
	add_child(draw_node)
	banner_l = _label(54, 0.2)
	popup_l = _label(28, 0.31)
	# Some Android devices/drivers report touchscreen availability as false.
	# Android must always receive the on-screen controls.
	if OS.has_feature("android") or DisplayServer.is_touchscreen_available():
		touch = TouchControls.new()
		touch.name = "TouchControls"
		touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		touch.mouse_filter = Control.MOUSE_FILTER_STOP
		touch.z_index = 20
		add_child(touch)
		touch.visible = true


func _label(size: int, anchor: float) -> Label:
	var l := Label.new()
	l.anchor_right = 1.0
	l.anchor_top = anchor
	l.anchor_bottom = anchor
	l.offset_bottom = 90
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", G.font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 12)
	add_child(l)
	return l


func banner(text: String, colour: Color, seconds: float) -> void:
	banner_l.text = text
	banner_l.modulate = colour
	_banner_t = seconds


func popup(text: String) -> void:
	popup_l.text = text
	popup_l.modulate = Color(1, 0.9, 0.4)
	_popup_t = 1.3


func impact(colour: Color, strength := 0.18) -> void:
	_impact_colour = colour
	_impact_strength = clampf(strength, 0.0, 0.35)
	_impact_t = 0.20


func _process(delta: float) -> void:
	_banner_t -= delta
	_popup_t -= delta
	_impact_t = maxf(0.0, _impact_t - delta)
	banner_l.visible = _banner_t > 0.0
	popup_l.visible = _popup_t > 0.0
	if _impact_t > 0.0:
		draw_node.queue_redraw()


func refresh(the_match: Match) -> void:
	m = the_match
	if touch is TouchControls:
		touch.match_ref = m
		touch.queue_redraw()
	draw_node.queue_redraw()


func _text(pos: Vector2, text: String, size: int, colour: Color, width := 200.0) -> void:
	draw_node.draw_string(G.font, pos - Vector2(width * 0.5, 0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, colour)


func _slant(x: float, y: float, w: float, h: float, colour: Color) -> void:
	draw_node.draw_colored_polygon(PackedVector2Array([Vector2(x + 10, y), Vector2(x + w + 10, y), Vector2(x + w, y + h), Vector2(x, y + h)]), colour)


func _paint() -> void:
	if m == null:
		return
	var size := draw_node.size
	var cx := size.x * 0.5
	# scoreboard
	var home_kit: Dictionary = G.TEAM_KITS[G.home_kit]
	var away_kit: Dictionary = G.TEAM_KITS[G.away_kit]
	_slant(cx - 235, 18, 150, 46, home_kit["shirt"])
	_slant(cx - 80, 18, 150, 46, Color(0.03, 0.04, 0.07, 0.95))
	_slant(cx + 75, 18, 150, 46, away_kit["shirt"])
	_text(Vector2(cx - 155, 50), home_kit["name"], 21, Color.WHITE)
	_text(Vector2(cx + 155, 50), away_kit["name"], 21, Color(0.05, 0.1, 0.25))
	_text(Vector2(cx, 53), "%d  -  %d" % [m.score[0], m.score[1]], 34, Color.WHITE)
	var clock := "ذهبي" if m.golden else "%d:%02d" % [int(m.time_left) / 60, int(m.time_left) % 60]
	_slant(cx - 45, 66, 80, 26, Color(0.95, 0.72, 0.1, 0.95))
	_text(Vector2(cx, 86), clock, 18, Color(0.05, 0.05, 0.08))
	# surge meters
	var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.012)
	for team in 2:
		var x := 28.0 if team == 0 else size.x - 328.0
		var y := 22.0
		var v: float = m.meter[team] / 100.0
		_slant(x, y, 300, 22, Color(0, 0, 0, 0.65))
		for i in 20:
			if v * 20.0 >= i + 0.5:
				var c := Color(1.0, 0.75 - i * 0.025, 0.05)
				if v >= 1.0:
					c = Color(1.0, 0.35 + 0.5 * pulse, 0.05)
				_slant(x + 4 + i * 14.7, y + 4, 11, 14, c)
		_text(Vector2(x + 155, y + 46), "طاقة الضربة القاضية" + ("  جاهز — اضغط تسديد!" if v >= 1.0 else ""), 16, Color(1, 0.85, 0.5), 300)
	# active player card
	if not m.demo and m.active:
		_slant(28, size.y - 82, 250, 56, Color(0.03, 0.04, 0.07, 0.85))
		_text(Vector2(158, size.y - 54), m.active.info["name"] + " «" + m.active.info["nick"] + "»", 20, Color.WHITE, 240)
		draw_node.draw_rect(Rect2(48, size.y - 40, 200, 7), Color(1, 1, 1, 0.15))
		draw_node.draw_rect(Rect2(48, size.y - 40, 200 * m.active.stamina, 7), Color(0.25, 0.9, 0.45))
	if m.shot_charge >= 0.0:
		draw_node.draw_rect(Rect2(cx - 130, size.y - 150, 260, 16), Color(0, 0, 0, 0.7))
		var c := Color(0.3, 0.9, 0.3) if m.shot_charge < 0.85 else Color(1.0, 0.2, 0.1)
		draw_node.draw_rect(Rect2(cx - 127, size.y - 147, 254 * m.shot_charge, 10), c)
		var names := {"shoot": "تسديدة", "pass": "تمريرة أرضية", "lob": "تمريرة عالية", "through": "تمريرة بينية"}
		_text(Vector2(cx, size.y - 156), names[m.charge_kind], 18, Color.WHITE, 300)
	# radar
	var rw := 190.0
	var rh := rw * G.HALF_W / G.HALF_L
	var origin := Vector2(cx - rw * 0.5, size.y - rh - 14)
	draw_node.draw_rect(Rect2(origin, Vector2(rw, rh)), Color(0, 0, 0, 0.45))
	draw_node.draw_rect(Rect2(origin, Vector2(rw, rh)), Color(1, 1, 1, 0.35), false, 1.0)
	draw_node.draw_line(origin + Vector2(rw * 0.5, 0), origin + Vector2(rw * 0.5, rh), Color(1, 1, 1, 0.25))
	var to_map := func(p: Vector3) -> Vector2:
		return origin + Vector2((p.x / G.HALF_L + 1.0) * rw * 0.5, (p.z / G.HALF_W + 1.0) * rh * 0.5)
	for p in m.players:
		var c: Color = G.TEAM_KITS[G.home_kit]["shirt"] if p.team == 0 else G.TEAM_KITS[G.away_kit]["shirt"]
		draw_node.draw_circle(to_map.call(p.position), 4.0, c)
		if p == m.active and not m.demo:
			draw_node.draw_arc(to_map.call(p.position), 6.5, 0, TAU, 16, Color(1, 0.8, 0.1), 2.0)
	draw_node.draw_circle(to_map.call(m.ball.position), 3.0, Color(1, 0.65, 0.05))
	if touch == null and not m.demo and m.time_left > G.match_seconds - 12.0:
		_text(Vector2(cx, size.y - rh - 30), "WASD حركة · Shift جري · J أرضية · I عالية · O بينية · K تسديد · L مراوغة · H حركة شارع", 17, Color(1, 1, 1, 0.85), 900)
	if not m.demo:
		_text(Vector2(158, size.y - 12), "الاحترام: %d" % m.respect[0], 16, Color(1.0, 0.78, 0.22), 220)
	if _impact_t > 0.0:
		var flash_alpha := _impact_strength * clampf(_impact_t / 0.20, 0.0, 1.0)
		draw_node.draw_rect(Rect2(Vector2.ZERO, size), Color(_impact_colour.r, _impact_colour.g, _impact_colour.b, flash_alpha))
	if m.cinematic_t > 0.0:
		var amount := clampf(m.cinematic_t / 0.8, 0.0, 1.0)
		var bar_h := 18.0 * amount
		draw_node.draw_rect(Rect2(0, 0, size.x, bar_h), Color(0.01, 0.015, 0.025, 0.82))
		draw_node.draw_rect(Rect2(0, size.y - bar_h, size.x, bar_h), Color(0.01, 0.015, 0.025, 0.82))
		if m.super_ball >= 0:
			_text(Vector2(cx, bar_h + 92.0), "ضربة الشارع القاضية", 20, Color(1.0, 0.72, 0.16, amount), 360)
