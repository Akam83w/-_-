extends Node
## Developer checks, enabled only by command line arguments:
##   godot --headless --fixed-fps 60 --path . -- --sim=5
##   godot --path . -- --shots=/tmp/shots

var main: Node


func run(m: Node, args: PackedStringArray) -> void:
	main = m
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in args:
		if a.begins_with("--sim="):
			_sim(int(a.split("=")[1]))
		elif a.begins_with("--fuzz="):
			_fuzz(int(a.split("=")[1]))
		elif a.begins_with("--shots="):
			_shots(a.split("=")[1])


func _fail(msg: String) -> void:
	printerr("FAIL: " + msg)
	get_tree().quit(1)


func _sim(count: int) -> void:
	var totals := {}
	var goals := 0
	for i in count:
		G.venue = i % G.VENUES.size()
		main.start_match(true)
		var m: Match = main.match_node
		m.rng.seed = 1000 + i
		var frames := 0
		while not m.over and frames < 60 * 600:
			await get_tree().physics_frame
			frames += 1
			if not m.ball.position.is_finite() or absf(m.ball.position.x) > G.HALF_L + 1.3 or absf(m.ball.position.z) > G.HALF_W:
				_fail("ball left the cage: %s" % m.ball.position)
				return
		if not m.over:
			_fail("match did not finish")
			return
		goals += m.score[0] + m.score[1]
		print("match %d  score %d-%d  game seconds %d  %s" % [i + 1, m.score[0], m.score[1], frames / 60, m.stats])
	print("SIM OK  matches=%d  goals=%d" % [count, goals])
	get_tree().quit(0)


func _wait(frames: int) -> void:
	for i in frames:
		# draw only the last frames before a screenshot (much faster without a GPU)
		RenderingServer.render_loop_enabled = i >= frames - 5
		await get_tree().process_frame


func _snap(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("shot ", name)


func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _wait(20)
	await _snap(dir, "01_menu")
	main.show_squad()
	await _wait(12)
	await _snap(dir, "02_squad")
	main.show_venue()
	await _wait(12)
	await _snap(dir, "03_venue")
	for v in 3:
		G.venue = v
		main.start_match(false)
		var m: Match = main.match_node
		await _wait(150)
		await _snap(dir, "04_match_venue%d" % v)
	var match_node: Match = main.match_node
	Input.action_press("move_up")
	Input.action_press("sprint")
	await _wait(45)
	await _snap(dir, "05_running")
	Input.action_release("sprint")
	Input.action_release("move_up")
	match_node.owner_p = match_node.active
	match_node.ball.position = match_node.active.position + Vector3(0.5, 0.1, 0)
	match_node.meter[0] = 100.0
	match_node.do_surge(match_node.active)
	await _wait(12)
	await _snap(dir, "06_surge")
	match_node.cam_mode = 1
	await _wait(120)
	await _snap(dir, "07_broadcast")
	get_tree().quit(0)


## Random human input (keys and touches) through pause and full time, to catch script errors.
func _fuzz(seconds: int) -> void:
	G.match_seconds = seconds * 0.8
	main.start_match(false)
	var m: Match = main.match_node
	var t := TouchControls.new()
	m.hud.touch = t
	m.hud.add_child(t)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var actions := ["move_up", "move_down", "move_left", "move_right", "sprint", "pass", "shoot", "skill", "surge", "camera"]
	for i in seconds * 60:
		if i % 7 == 0:
			var a: String = actions[rng.randi() % actions.size()]
			if Input.is_action_pressed(a):
				Input.action_release(a)
			else:
				Input.action_press(a)
		if i % 97 == 0:
			for pressed in [true, false]:
				var e := InputEventScreenTouch.new()
				e.position = Vector2(rng.randf_range(0, 1280), rng.randf_range(200, 720))
				e.pressed = pressed
				Input.parse_input_event(e)
		if i % 211 == 0 and m.owner_p == m.active:
			m.meter[0] = 100.0
		if i == 300:
			main.toggle_pause()
		if i == 360:
			main.toggle_pause()
		await get_tree().process_frame
		if main.match_node == null:
			break
	var ok: bool = main.match_node != null and main.match_node.over
	print("FUZZ %s score=%s stats=%s" % ["OK" if ok else "(match still running)", m.score, m.stats])
	main.show_menu()
	main.show_squad()
	main.show_help()
	await _wait(5)
	get_tree().quit(0)
