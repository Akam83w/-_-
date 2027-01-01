extends Node
## Screen flow: main menu -> squad -> venue -> match (with pause and full-time).

var world: Node3D
var ui: CanvasLayer
var ui_root: Control   # carries the theme: a CanvasLayer does not pass it down
var match_node: Match
var menu_cam: Camera3D
var showcase: Array = []
var picked: Array = []
var screen := ""
var pause_panel: Control
var crowd: AudioStreamPlayer
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	picked = G.team_home.duplicate()
	var args := OS.get_cmdline_user_args()
	crowd = G.play("crowd", -17.0)
	show_menu()
	if args.size() > 0:
		var test: Node = load("res://scripts/autotest.gd").new()
		add_child(test)
		test.run(self, args)


# ------------------------------------------------------------------ helpers
func _clear_ui() -> void:
	if ui:
		ui.queue_free()
	ui = CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = G.theme()
	ui.add_child(ui_root)
	pause_panel = null


func _clear_world() -> void:
	Engine.time_scale = 1.0  # a Street Surge may have been interrupted
	if world:
		remove_child(world)
		world.queue_free()
	world = null
	match_node = null
	showcase.clear()


func _lbl(parent: Control, text: String, size: int, colour := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	parent.add_child(l)
	return l


func _btn(parent: Control, text: String, action: Callable, min_w := 300.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 56)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## Column anchored to the right side of the screen (Arabic reading order).
func _column(width: float, top := 40.0) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = -width - 48
	c.offset_right = -48
	c.offset_top = top
	c.offset_bottom = -30
	c.add_theme_constant_override("separation", 12)
	ui_root.add_child(c)
	return c


func _backdrop() -> void:
	_clear_world()
	world = Node3D.new()
	add_child(world)
	var pitch := Pitch.new()
	world.add_child(pitch)
	pitch.setup(G.venue)
	var ball := Ball.new()
	world.add_child(ball)
	ball.position = Vector3(0.45, Ball.R, 0.5)
	menu_cam = Camera3D.new()
	menu_cam.fov = 38.0
	world.add_child(menu_cam)
	menu_cam.current = true


func _show_players(ids: Array, team_index := 0, clear_existing := true) -> void:
	if clear_existing:
		for p in showcase:
			p.queue_free()
		showcase.clear()
	var spots := [Vector3(0, 0, 0), Vector3(-1.15, 0, -0.7), Vector3(1.2, 0, -0.9), Vector3(-2.2, 0, -1.6), Vector3(2.35, 0, -1.9)]
	var kit_id: int = G.home_kit if team_index == 0 else G.away_kit
	var kit: Dictionary = G.TEAM_KITS[kit_id]
	var gk := G.keeper_slot(ids) if ids.size() == 5 else -1
	for i in ids.size():
		var m := PlayerModel.new()
		world.add_child(m)
		var shirt: Color = kit["keeper"] if i == gk else kit["shirt"]
		m.setup(G.ROSTER[ids[i]], shirt, kit["shorts"], kit["trim"], i + 1)
		m.position = spots[i]
		m.rotation.y = -spots[i].x * 0.12
		showcase.append(m)


func _process(delta: float) -> void:
	_t += delta
	if menu_cam and screen != "match":
		if screen == "intro":
			var approach := clampf(_t / 2.8, 0.0, 1.0)
			var eased := 1.0 - pow(1.0 - approach, 3.0)
			menu_cam.position = Vector3(0.4 + sin(_t * 0.35) * 0.18, 2.0 - eased * 0.25, 8.2 - eased * 1.7)
			menu_cam.look_at(Vector3(0.0, 0.95, -0.25))
			var formation := [
				Vector3(-0.7, 0, -0.2), Vector3(-1.8, 0, -1.0), Vector3(0.5, 0, -1.1), Vector3(-2.7, 0, -1.8), Vector3(1.5, 0, -2.0),
				Vector3(0.7, 0, 0.2), Vector3(1.8, 0, 1.0), Vector3(-0.5, 0, 1.1), Vector3(2.7, 0, 1.8), Vector3(-1.5, 0, 2.0)
			]
			for i in showcase.size():
				var target: Vector3 = formation[i] if i < formation.size() else Vector3.ZERO
				var start_pos := Vector3((i % 5 - 2) * 2.4, 0, -4.0 if i < 5 else 4.0)
				showcase[i].position = start_pos.lerp(target, eased)
				var facing := 0.0 if i < 5 else PI
				showcase[i].rotation.y = lerp_angle(facing - 0.35, facing, eased)
				showcase[i].animate(delta, 0.0, "move" if approach < 0.96 else "idle", _t + i, {})
		else:
			var x := sin(_t * 0.25) * 0.5
			if screen == "menu":
				menu_cam.position = Vector3(x + 1.0, 1.35, 5.4)
				menu_cam.look_at(Vector3(1.25, 1.0, 0))
			else:
				menu_cam.position = Vector3(x * 0.4 + 2.1, 1.5, 6.4)
				menu_cam.look_at(Vector3(2.1, 0.95, 0))
			for i in showcase.size():
				showcase[i].animate(delta, 0.0, "move", _t + i, {})


# ------------------------------------------------------------------ screens
func show_menu() -> void:
	screen = "menu"
	get_tree().paused = false
	Engine.time_scale = 1.0
	_clear_ui()
	_backdrop()
	_show_players([0, 5, 2, 3, 4])
	var eyebrow := _lbl(ui_root, "UNDERGROUND  /  STREET LEAGUE", 16, Color(0.35, 0.82, 0.96))
	eyebrow.anchor_left = 0.06
	eyebrow.anchor_top = 0.12
	eyebrow.anchor_right = 0.58
	eyebrow.anchor_bottom = 0.12
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	eyebrow.offset_bottom = 30
	var title := _lbl(ui_root, "STREET\nFOOTBALL", 62, Color(1.0, 0.78, 0.22))
	title.anchor_left = 0.06
	title.anchor_top = 0.20
	title.anchor_right = 0.60
	title.anchor_bottom = 0.20
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.offset_bottom = 150
	var subtitle := _lbl(ui_root, "كرة الشوارع  |  العب بأسلوبك", 24, Color(0.88, 0.92, 1.0))
	subtitle.anchor_left = 0.06
	subtitle.anchor_top = 0.43
	subtitle.anchor_right = 0.60
	subtitle.anchor_bottom = 0.43
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	subtitle.offset_bottom = 42
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -500
	panel.offset_right = -54
	panel.offset_top = -235
	panel.offset_bottom = 235
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(0.015, 0.025, 0.045, 0.91)
	skin.border_color = Color(0.95, 0.68, 0.16, 0.8)
	skin.set_border_width_all(1)
	skin.border_width_left = 5
	skin.set_corner_radius_all(10)
	skin.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", skin)
	ui_root.add_child(panel)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 15)
	panel.add_child(c)
	_lbl(c, "ليلتك. ملعبك. فريقك.", 30, Color(1.0, 0.78, 0.22))
	_lbl(c, "اختر طاقمك وادخل الساحة.", 19, Color(0.72, 0.80, 0.91))
	var gap := Control.new()
	gap.custom_minimum_size.y = 22
	c.add_child(gap)
	var play := _btn(c, "ابدأ مشوار الشوارع  →", show_teams, 350)
	play.custom_minimum_size.y = 68
	play.add_theme_font_size_override("font_size", 25)
	play.grab_focus()
	_btn(c, "مباراة استعراضية", func() -> void: start_match(true), 350)
	_btn(c, "طريقة اللعب", show_help, 350)
	if not OS.has_feature("web"):
		_btn(c, "خروج", func() -> void: get_tree().quit(), 350)


func show_help() -> void:
	screen = "help"
	_clear_ui()
	var c := _column(620, 60)
	_lbl(c, "طريقة اللعب", 36, Color(1.0, 0.76, 0.12))
	for line in ["الحركة: WASD أو الأسهم — الجري: Shift", "تمرير أرضي / تبديل اللاعب: J — عالية: I — بينية: O", "اضغط مطولاً لتمريرة أقوى وأبعد",
			"للتمرير أو التسديد من لمسة واحدة: اضغط قبل وصول الكرة", "الكرة العالية: اضغط تسديد لضربة الرأس",
			"تسديد (اضغط مطولاً للقوة) / افتكاك: K", "مهارة: L أو المسافة",
			"مع L: للأمام قوس قزح، للخلف روليت، للجانب إيلاستيكو، بدون اتجاه ستيب أوفر",
			"انفجار الشارع: U عندما يمتلئ المقياس", "الكاميرا: C — إيقاف مؤقت: Esc",
			"على الهاتف: عصا لمسية يسار الشاشة وأزرار يمينها"]:
		var l := _lbl(c, line, 20)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn(c, "رجوع", show_menu).grab_focus()


func show_teams() -> void:
	screen = "teams"
	_clear_ui()
	if world == null:
		_backdrop()
	_show_players(picked if picked.size() == 5 else [0, 5, 2, 3, 4])
	var panel := _panel("اختيار طاقم الشوارع")
	_lbl(panel, "اختر فريقك والخصم قبل تحديد التشكيلة", 18, Color(0.72, 0.82, 0.94)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	panel.add_child(columns)
	var home_col := VBoxContainer.new()
	home_col.custom_minimum_size.x = 340
	home_col.add_theme_constant_override("separation", 8)
	columns.add_child(home_col)
	_lbl(home_col, "فريقك", 23, Color(1.0, 0.78, 0.22))
	var away_buttons: Array[Button] = []
	var home_group := ButtonGroup.new()
	for i in G.TEAM_KITS.size():
		var kit_index := i
		var kit: Dictionary = G.TEAM_KITS[kit_index]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = home_group
		b.button_pressed = kit_index == G.home_kit
		b.custom_minimum_size = Vector2(330, 52)
		b.text = "%s   /   %s" % [kit["name"], kit["district"]]
		b.add_theme_color_override("font_color", kit["shirt"])
		b.pressed.connect(func() -> void:
			G.home_kit = kit_index
			if G.away_kit == kit_index:
				G.away_kit = (kit_index + 1) % G.TEAM_KITS.size()
			for j in away_buttons.size():
				away_buttons[j].disabled = j == G.home_kit
				away_buttons[j].button_pressed = j == G.away_kit
			_show_players(picked if picked.size() == 5 else [0, 5, 2, 3, 4]))
		home_col.add_child(b)
	var away_col := VBoxContainer.new()
	away_col.custom_minimum_size.x = 340
	away_col.add_theme_constant_override("separation", 8)
	columns.add_child(away_col)
	_lbl(away_col, "الفريق المنافس", 23, Color(0.45, 0.78, 1.0))
	var away_group := ButtonGroup.new()
	for i in G.TEAM_KITS.size():
		var kit_index := i
		var kit: Dictionary = G.TEAM_KITS[kit_index]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = away_group
		b.button_pressed = kit_index == G.away_kit
		b.custom_minimum_size = Vector2(330, 52)
		b.text = "%s   /   %s" % [kit["name"], kit["district"]]
		b.add_theme_color_override("font_color", kit["shirt"])
		b.disabled = kit_index == G.home_kit
		b.pressed.connect(func() -> void: G.away_kit = kit_index)
		away_buttons.append(b)
		away_col.add_child(b)
	var note := _lbl(panel, "كل طاقم له ألوانه وهويته. بعد الاختيار تحدد خمسة لاعبين من القائمة.", 16, Color(0.72, 0.80, 0.91))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn(panel, "التالي: اختيار اللاعبين", show_squad, 340).grab_focus()
	_btn(panel, "رجوع للقائمة", show_menu, 340)


func _player_overall(info: Dictionary) -> int:
	if info["gk"] >= 80:
		return int(round((info["gk"] * 0.45 + info["def"] * 0.2 + info["pas"] * 0.15 + info["spd"] * 0.2)))
	return int(round((info["spd"] + info["drb"] + info["sht"] + info["pas"] + info["def"]) / 5.0))


func _player_role(info: Dictionary) -> String:
	if info["gk"] >= 80:
		return "حارس مرمى"
	if info["def"] >= 85:
		return "مدافع"
	if info["sht"] >= 88:
		return "مهاجم هدّاف"
	if info["pas"] >= 90:
		return "صانع لعب"
	if info["spd"] >= 90:
		return "جناح سريع"
	if info["drb"] >= 90:
		return "مراوغ"
	return "لاعب متكامل"


func show_squad() -> void:
	screen = "squad"
	_clear_ui()
	if world == null:
		_backdrop()
	var c := _column(640, 24)
	_lbl(c, "اختر خمسة لاعبين", 32, Color(1.0, 0.76, 0.12))
	var count := _lbl(c, "", 18, Color(0.8, 0.88, 1.0))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	c.add_child(grid)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_END
	nav.add_theme_constant_override("separation", 12)
	c.add_child(nav)
	_btn(nav, "رجوع", show_teams, 200)
	var next := _btn(nav, "التالي: الملعب", show_venue, 300)
	var update := func() -> void:
		count.text = "التشكيلة %d / 5     |     اختر لاعبين بمراكز ومهارات مختلفة" % picked.size()
		next.disabled = picked.size() != 5
		_show_players(picked)
	for i in G.ROSTER.size():
		var r: Dictionary = G.ROSTER[i]
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = picked.has(i)
		b.custom_minimum_size = Vector2(315, 88)
		b.add_theme_font_size_override("font_size", 16)
		var role := _player_role(r)
		var overall := _player_overall(r)
		b.text = "%s  «%s»     %d OVR\n%s\nسرعة %d  مراوغة %d  تسديد %d  تمرير %d  دفاع %d" % [r["name"], r["nick"], overall, role, r["spd"], r["drb"], r["sht"], r["pas"], r["def"]]
		if picked.has(i):
			b.add_theme_color_override("font_color", G.TEAM_KITS[G.home_kit]["shirt"])
		else:
			b.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96))
		b.toggled.connect(func(on: bool) -> void:
			if on:
				if picked.size() >= 5:
					b.set_pressed_no_signal(false)
					return
				picked.append(i)
			else:
				picked.erase(i)
			update.call())
		grid.add_child(b)
	update.call()


func show_venue() -> void:
	screen = "venue"
	G.team_home = picked.duplicate()
	_clear_ui()
	var c := _column(520, 70)
	_lbl(c, "اختر الملعب", 34, Color(1.0, 0.76, 0.12))
	var group := ButtonGroup.new()
	for i in G.VENUES.size():
		var v: Dictionary = G.VENUES[i]
		var b := _btn(c, v["name"] + "\n" + v["desc"], func() -> void: pass, 520)
		b.custom_minimum_size.y = 92
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == G.venue
		b.pressed.connect(func() -> void:
			if G.venue != i:
				G.venue = i
				_backdrop()
				_show_players(picked))
	var start := _btn(c, "معاينة المواجهة  →", show_match_intro, 520)
	start.add_theme_font_size_override("font_size", 27)
	start.grab_focus()
	_btn(c, "رجوع", show_squad, 520)


func show_match_intro() -> void:
	screen = "intro"
	_t = 0.0
	_clear_ui()
	if world == null:
		_backdrop()
	_show_players(G.team_home, 0, true)
	_show_players(G.away_team(G.team_home), 1, false)
	var home: Dictionary = G.TEAM_KITS[G.home_kit]
	var away: Dictionary = G.TEAM_KITS[G.away_kit]
	var venue_info: Dictionary = G.VENUES[G.venue]
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(0.012, 0.022, 0.042, 0.94)
	skin.border_color = Color(0.95, 0.68, 0.16, 0.9)
	skin.set_border_width_all(2)
	skin.set_corner_radius_all(12)
	skin.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", skin)
	center.add_child(panel)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 15)
	panel.add_child(c)
	var eyebrow := _lbl(c, "STREET LEAGUE  /  MATCH NIGHT", 16, Color(0.35, 0.82, 0.96))
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var heading := _lbl(c, "تقديم المواجهة", 34, Color(1.0, 0.78, 0.22))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var teams := HBoxContainer.new()
	teams.alignment = BoxContainer.ALIGNMENT_CENTER
	teams.add_theme_constant_override("separation", 32)
	c.add_child(teams)
	var home_label := _lbl(teams, home["name"] + "\n" + home["tag"], 27, home["shirt"])
	home_label.custom_minimum_size.x = 250
	home_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var versus := _lbl(teams, "VS", 30, Color.WHITE)
	versus.custom_minimum_size.x = 90
	versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var away_label := _lbl(teams, away["name"] + "\n" + away["tag"], 27, away["shirt"])
	away_label.custom_minimum_size.x = 250
	away_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var venue_label := _lbl(c, "الساحة: " + venue_info["name"] + "  —  " + venue_info["desc"], 18, Color(0.76, 0.84, 0.95))
	venue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var home_names := PackedStringArray()
	for player_id in G.team_home:
		home_names.append(G.ROSTER[player_id]["name"] + " «" + G.ROSTER[player_id]["nick"] + "»")
	var away_names := PackedStringArray()
	for player_id in G.away_team(G.team_home):
		away_names.append(G.ROSTER[player_id]["name"] + " «" + G.ROSTER[player_id]["nick"] + "»")
	var home_lineup := _lbl(c, "تشكيلة " + home["name"] + ": " + "  •  ".join(home_names), 16, home["shirt"])
	home_lineup.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	home_lineup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var away_lineup := _lbl(c, "تشكيلة " + away["name"] + ": " + "  •  ".join(away_names), 16, away["shirt"])
	away_lineup.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	away_lineup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _lbl(c, "خمسة ضد خمسة • مباراة إلى 7 أهداف • ساحة الشوارع", 16, Color(0.55, 0.68, 0.82))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var enter := _btn(c, "دخول الساحة  →", func() -> void: start_match(false), 500)
	enter.custom_minimum_size.y = 68
	enter.add_theme_font_size_override("font_size", 28)
	enter.grab_focus()
	_btn(c, "العودة لتغيير الملعب", show_venue, 500)


func start_match(demo: bool) -> void:
	screen = "match"
	get_tree().paused = false
	_clear_ui()
	_clear_world()
	world = Node3D.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	match_node = Match.new()
	match_node.demo = demo
	var hud := HUD.new()
	match_node.hud = hud
	world.add_child(hud)
	world.add_child(match_node)
	match_node.setup(G.team_home, G.away_team(G.team_home), G.venue)
	match_node.finished.connect(_full_time)
	hud.banner(G.TEAM_KITS[G.home_kit]["name"] + "  ×  " + G.TEAM_KITS[G.away_kit]["name"], Color(1.0, 0.82, 0.34), 2.4)


func _panel(title: String) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(center)
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.02, 0.03, 0.06, 0.92)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(30)
	s.border_color = Color(1.0, 0.76, 0.12)
	s.border_width_top = 4
	p.add_theme_stylebox_override("panel", s)
	center.add_child(p)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 14)
	p.add_child(c)
	_lbl(c, title, 34, Color(1.0, 0.76, 0.12)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return c


func toggle_pause() -> void:
	if screen != "match" or match_node == null or match_node.over:
		return
	var tree := get_tree()
	tree.paused = not tree.paused
	if not tree.paused:
		if pause_panel:
			pause_panel.queue_free()
			pause_panel = null
		return
	var c := _panel("إيقاف مؤقت")
	pause_panel = c.get_parent().get_parent()
	_btn(c, "متابعة", toggle_pause).grab_focus()
	_btn(c, "إعادة المباراة", func() -> void: start_match(false))
	_btn(c, "القائمة الرئيسية", show_menu)


func _full_time() -> void:
	var s: Array = match_node.score
	var title := "تعادل"
	if s[0] > s[1]:
		title = "فاز " + G.TEAM_KITS[G.home_kit]["name"] + "!"
	elif s[1] > s[0]:
		title = "فاز " + G.TEAM_KITS[G.away_kit]["name"]
	var c := _panel(title)
	var st: Dictionary = match_node.stats
	var text := "%d  -  %d\n" % [s[0], s[1]]
	for row in [["التسديدات", "shots"], ["التمريرات", "passes"], ["المهارات", "skills"], ["الافتكاكات", "tackles"], ["التصديات", "saves"]]:
		text += "\n%d    %s    %d" % [st[row[1]][0], row[0], st[row[1]][1]]
	_lbl(c, text, 22).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn(c, "مباراة جديدة", func() -> void: start_match(match_node.demo)).grab_focus()
	_btn(c, "القائمة الرئيسية", show_menu)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
	elif Input.is_action_just_pressed("pause") and event is InputEventScreenTouch:
		toggle_pause()
