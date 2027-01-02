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
		elif a.begins_with("--passes="):
			_passes(int(a.split("=")[1]))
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
	main.show_teams()
	await _wait(12)
	await _snap(dir, "02_teams")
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
	await get_tree().create_timer(0.52, false, true).timeout
	await _wait(8)
	await _snap(dir, "06_surge")
	match_node.cam_mode = 1
	await _wait(120)
	await _snap(dir, "07_broadcast")
	get_tree().quit(0)


## Random human input (keys and touches) through pause and full time, to catch script errors.
func _fuzz(seconds: int) -> void:
	G.match_seconds = maxf(1.0, seconds * 0.5)
	RenderingServer.render_loop_enabled = false
	main.start_match(false)
	var m: Match = main.match_node
	m.score[0] = 1
	var t := TouchControls.new()
	m.hud.touch = t
	m.hud.add_child(t)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var actions := ["move_up", "move_down", "move_left", "move_right", "sprint", "pass", "lob", "through", "shoot", "skill", "street", "camera"]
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
		await get_tree().physics_frame
		if main.match_node == null:
			break
	var ok: bool = main.match_node != null and main.match_node.over
	print("FUZZ %s score=%s stats=%s" % ["OK" if ok else "(match still running)", m.score, m.stats])
	main.show_menu()
	main.show_teams()
	main.show_help()
	RenderingServer.render_loop_enabled = true
	await _wait(5)
	get_tree().quit(0)


## Pass accuracy with no opponents in the way: does the chosen team-mate receive it?
func _passes(tries: int) -> void:
	main.start_match(true)
	var m: Match = main.match_node
	m.rng.seed = 11
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	await get_tree().physics_frame
	var failed := false
	for kind in ["ground", "lob", "through"]:
		var got := 0
		for i in tries:
			m.pause_t = 0.0
			for p in m.players:
				p.position = Vector3(-18, 0, -12 + 2.5 * m.players.find(p))
				p.vel = Vector3.ZERO
				p.set_state("move", 0.0)
				p.cooldown = 99.0
			var from: Footballer = m.players[1]
			var to: Footballer = m.players[3]
			for p in [from, to]:
				p.cooldown = 0.0
			from.position = Vector3(rng.randf_range(-6, 0), 0, rng.randf_range(-8, 8))
			to.position = from.position + Vector3(rng.randf_range(5, 13), 0, rng.randf_range(-6, 6))
			to.position.z = clampf(to.position.z, -11.0, 11.0)
			m.owner_p = from
			m.ball.position = from.position + Vector3(0.5, Ball.R, 0)
			m.meter = [0.0, 0.0]
			m.do_pass(from, to.position - from.position, kind)
			var chosen: Footballer = m.pass_target
			chosen.cooldown = 0.0
			from.think = 99.0
			for f in 240:
				await get_tree().physics_frame
				if m.owner_p != null:
					break
			if m.owner_p == chosen:
				got += 1
		print("PASS %s: received %d/%d" % [kind, got, tries])
		failed = failed or got < tries * 0.85
	get_tree().quit(1 if failed else 0)
