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


func _show_players(ids: Array) -> void:
	for p in showcase:
		p.queue_free()
	showcase.clear()
	var spots := [Vector3(0, 0, 0), Vector3(-1.15, 0, -0.7), Vector3(1.2, 0, -0.9), Vector3(-2.2, 0, -1.6), Vector3(2.35, 0, -1.9)]
	var gk := G.keeper_slot(ids) if ids.size() == 5 else -1
	for i in ids.size():
		var m := PlayerModel.new()
		world.add_child(m)
		var shirt := Color(0.95, 0.62, 0.03) if i == gk else Color(0.72, 0.05, 0.07)
		m.setup(G.ROSTER[ids[i]], shirt, Color(0.05, 0.05, 0.07), Color(0.95, 0.76, 0.2), i + 1)
		m.position = spots[i]
		m.rotation.y = -spots[i].x * 0.12
		showcase.append(m)


func _process(delta: float) -> void:
	_t += delta
	if menu_cam and screen != "match":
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
	_show_players([0, 5, 2])
	var c := _column(430, 90)
	_lbl(c, "STREET FOOTBALL", 44, Color(1.0, 0.76, 0.12))
	_lbl(c, "كرة الشوارع  ·  خمسة ضد خمسة", 22, Color(0.8, 0.88, 1.0))
	var gap := Control.new()
	gap.custom_minimum_size.y = 40
	c.add_child(gap)
	var play := _btn(c, "ابدأ المباراة", show_squad)
	play.grab_focus()
	_btn(c, "مباراة استعراضية (مشاهدة)", func() -> void: start_match(true))
	_btn(c, "طريقة اللعب", show_help)
	if not OS.has_feature("web"):
		_btn(c, "خروج", func() -> void: get_tree().quit())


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
	_btn(nav, "رجوع", show_menu, 200)
	var next := _btn(nav, "التالي: الملعب", show_venue, 300)
	var update := func() -> void:
		count.text = "تم اختيار %d من 5 — أفضل حارس بينهم يقف في المرمى" % picked.size()
		next.disabled = picked.size() != 5
		_show_players(picked)
	for i in G.ROSTER.size():
		var r: Dictionary = G.ROSTER[i]
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = picked.has(i)
		b.custom_minimum_size = Vector2(315, 74)
		b.add_theme_font_size_override("font_size", 17)
		b.text = "%s «%s»\nسرعة %d  مهارة %d  تسديد %d\nتمرير %d  دفاع %d  حراسة %d" % [r["name"], r["nick"], r["spd"], r["drb"], r["sht"], r["pas"], r["def"], r["gk"]]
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
	var start := _btn(c, "انطلق!", func() -> void: start_match(false), 520)
	start.add_theme_font_size_override("font_size", 30)
	start.grab_focus()
	_btn(c, "رجوع", show_squad, 520)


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
	hud.banner("انطلقوا!", Color.WHITE, 1.4)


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
		title = "فاز الصقور!"
	elif s[1] > s[0]:
		title = "فاز الذئاب"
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
