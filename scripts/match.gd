class_name Match
extends Node3D
## 5-a-side rules, possession, actions, Street Surge meter, team AI and camera.

signal finished

const FORMATION := [Vector2(-18.5, 0), Vector2(-10, -6), Vector2(-10, 6), Vector2(-3, -3.5), Vector2(-1.2, 2.5)]

var demo := false             # AI controls both teams
var players: Array[Footballer] = []
var ball: Ball
var hud: HUD
var camera: Camera3D
var owner_p: Footballer = null
var last_touch: Footballer = null
var active: Footballer = null
var score := [0, 0]
var meter := [0.0, 0.0]
var respect := [0, 0]       # arcade style points earned by humiliating skill moves
var camera_shake := 0.0
var camera_shake_strength := 0.0
var time_left := 180.0
var golden := false
var over := false
var pause_t := 1.6            # kick-off / celebration timer
var pending_kickoff := -1
var shot_charge := -1.0        # 0..1 while a kick button is held
var charge_kind := "shoot"    # shoot / pass / lob / through
var queued := {}              # first-time action pressed before the ball arrived
var pass_point := Vector3.ZERO
var pass_from_team := -1
var _path: Array = []         # predicted flight of the loose ball, refreshed every frame
var cam_mode := 0
var touch_phase := 0.0
var skill_note := {}
var last_skill := ["", ""]
var pass_target: Footballer = null
var super_ball := -1          # team that owns the flying super shot
var keeper_hold := 0.0
var cinematic_t := 0.0
var stats := {"shots": [0, 0], "passes": [0, 0], "tackles": [0, 0], "skills": [0, 0], "saves": [0, 0], "surges": [0, 0], "lobs": [0, 0], "through": [0, 0], "headers": [0, 0], "completed": [0, 0]}
var rng := RandomNumberGenerator.new()


func setup(home: Array, away: Array, venue: int) -> void:
	rng.randomize()
	var pitch := Pitch.new()
	add_child(pitch)
	pitch.setup(venue)
	ball = Ball.new()
	add_child(ball)
	ball.scored.connect(_on_goal)
	for team in 2:
		var ids: Array = home if team == 0 else away
		var gk := G.keeper_slot(ids)
		var slot := 1
		for i in ids.size():
			var p := Footballer.new()
			add_child(p)
			p.setup(G.ROSTER[ids[i]], team, i == gk, i + 1 if team == 0 else i + 6)
			var f: Vector2 = FORMATION[0] if i == gk else FORMATION[slot]
			if i != gk:
				slot += 1
			p.home_pos = Vector3(f.x, 0, f.y) if team == 0 else Vector3(-f.x, 0, -f.y)
			players.append(p)
	camera = Camera3D.new()
	camera.fov = 56.0
	add_child(camera)
	camera.current = true
	time_left = G.match_seconds
	_kickoff(0)
	camera.position = Vector3(-13, 6, 0)
	camera.look_at(Vector3(0, 0.8, 0))


func attack_dir(team: int) -> float:
	return 1.0 if team == 0 else -1.0


func goal_of(team: int) -> Vector3:
	return Vector3(-attack_dir(team) * G.HALF_L, 0, 0)


func target_goal(team: int) -> Vector3:
	return Vector3(attack_dir(team) * G.HALF_L, 0, 0)


func mates(p: Footballer) -> Array:
	return players.filter(func(o: Footballer) -> bool: return o.team == p.team and o != p)


func opponents(team: int) -> Array:
	return players.filter(func(o: Footballer) -> bool: return o.team != team)


func nearest(list: Array, pos: Vector3) -> Footballer:
	var best: Footballer = null
	var bd := INF
	for p: Footballer in list:
		var d := p.position.distance_to(pos)
		if d < bd:
			bd = d
			best = p
	return best


func _kickoff(team: int) -> void:
	for p in players:
		p.position = p.home_pos
		p.vel = Vector3.ZERO
		p.want = Vector3.ZERO
		p.set_state("move", 0.0)
		p.face_towards(Vector3(0, 0, p.position.z * 0.3))
		p.cooldown = 0.0
	var starters := players.filter(func(o: Footballer) -> bool: return o.team == team and not o.is_keeper)
	var taker: Footballer = starters[starters.size() - 1]
	taker.position = Vector3(-attack_dir(team) * 0.5, 0, 0)
	taker.face_towards(Vector3(0, 0, 0))
	ball.position = Vector3(0, Ball.R, 0)
	ball.vel = Vector3.ZERO
	ball.frozen = false
	ball.trail.emitting = false
	owner_p = taker
	last_touch = taker
	super_ball = -1
	shot_charge = -1.0
	pass_target = null
	queued = {}
	pass_from_team = -1
	var ours := players.filter(func(o: Footballer) -> bool: return o.team == 0 and not o.is_keeper)
	active = taker if team == 0 else nearest(ours, ball.position)
	pause_t = 1.4


# ------------------------------------------------------------------ main loop
func _physics_process(delta: float) -> void:
	cinematic_t = maxf(0.0, cinematic_t - delta)
	if over:
		for p in players:
			p.step(delta, false)
			p.carrying_ball = p == owner_p
			p.animate(delta)
		_camera(delta)
		return
	if pause_t > 0.0:
		pause_t -= delta
		if pending_kickoff >= 0:
			ball.step(delta)
			if pause_t <= 0.0:
				var t := pending_kickoff
				pending_kickoff = -1
				Engine.time_scale = 1.0
				if golden and score[0] != score[1]:
					_end()
				else:
					_kickoff(t)
		for p in players:
			p.step(delta, false)
			p.carrying_ball = p == owner_p
			p.animate(delta)
		_camera(delta)
		_update_hud(delta)
		return

	if not golden:
		time_left = maxf(0.0, time_left - delta)
		if time_left <= 0.0:
			if score[0] == score[1]:
				golden = true
				hud.banner("الهدف الذهبي!", Color(1, 0.8, 0.1), 2.0)
			else:
				_end()
				return

	_path = ball.predict(2.2) if owner_p == null else []
	for p in players:
		p.think -= delta
		if p == active and not demo and not p.is_keeper:
			_control(p, delta)
		elif p.is_keeper:
			_keeper_ai(p, delta)
		else:
			_ai(p)
	for p in players:
		p.step(delta, p == owner_p)
	_separate()
	_resolve_skill()
	_resolve_tackles()
	_update_ball(delta)
	_pick_active()
	for p in players:
		p.carrying_ball = p == owner_p
		p.animate(delta)
		p.ring.visible = p == active and not demo
	_camera(delta)
	_update_hud(delta)


func _separate() -> void:
	for i in players.size():
		for j in range(i + 1, players.size()):
			var a := players[i]
			var b := players[j]
			var d := b.position - a.position
			d.y = 0
			var l := d.length()
			if l < 0.7 and l > 0.001:
				var push := d / l * (0.7 - l) * 0.5
				a.position -= push
				b.position += push


# ------------------------------------------------------------------ human input
func _input_dir() -> Vector3:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if cam_mode == 0:   # behind the attack: screen up = +X
		return Vector3(-v.y, 0, v.x)
	return Vector3(v.x, 0, v.y)


func _control(p: Footballer, delta: float) -> void:
	var dir := _input_dir()
	var have := owner_p == p
	var receiving := pass_target == p and owner_p == null
	p.want = dir
	p.sprinting = Input.is_action_pressed("sprint")
	if receiving and dir.length() < 0.2:  # receive assist: meet the ball
		_run_to(p, intercept_point(p))
	if Input.is_action_just_pressed("camera"):
		cam_mode = 1 - cam_mode
	var free := not p.busy() or p.state == "trap"
	var aerial := owner_p == null and ball.position.y > 0.5 and _flat_dist(p, ball.position) < 2.2
	if shot_charge < 0.0 and free:
		if have and Input.is_action_just_pressed("street"):
			do_skill(p, _street_skill_for(p, dir))
		elif have and Input.is_action_just_pressed("skill"):
			do_skill(p, _skill_for(p, dir))
		else:
			for kind in ["shoot", "pass", "lob", "through"]:
				if not Input.is_action_just_pressed(kind):
					continue
				if have or receiving or aerial:
					charge_kind = kind
					shot_charge = 0.0
				elif kind == "pass":
					_switch_player()
				elif kind == "shoot":
					do_tackle(p, p.sprinting and p.vel.length() > 5.0)
				break
			if not have and not receiving and Input.is_action_just_pressed("skill"):
				do_tackle(p, p.sprinting and p.vel.length() > 5.0)
	if shot_charge >= 0.0:
		shot_charge = minf(1.0, shot_charge + delta * 1.5)
		if not Input.is_action_pressed(charge_kind):
			if owner_p == p:
				_kick(p, charge_kind, shot_charge, dir)
			else:  # pressed early: play it first time on contact
				queued = {"p": p, "kind": charge_kind, "power": shot_charge, "dir": dir, "ttl": 0.9}
			shot_charge = -1.0
		elif owner_p != null and owner_p != p:
			shot_charge = -1.0


func _kick(p: Footballer, kind: String, power: float, dir: Vector3) -> void:
	if kind == "shoot":
		if meter[p.team] >= 100.0:
			do_surge(p) # the ordinary shoot button becomes the finisher when the street meter is full
		else:
			var aim := dir.z * 2.1 if absf(dir.z) > 0.3 else _best_corner(p)
			do_shot(p, power, aim)
	else:
		do_pass(p, dir, "ground" if kind == "pass" else kind, power)


func _flat_dist(p: Footballer, point: Vector3) -> float:
	return Vector2(point.x - p.position.x, point.z - p.position.z).length()


func _run_to(p: Footballer, target: Vector3) -> void:
	var to := target - p.position
	to.y = 0
	p.want = to.normalized() * clampf(to.length() / 0.8, 0.0, 1.0) if to.length() > 0.2 else Vector3.ZERO
	p.sprinting = to.length() > 2.5
	if p.want == Vector3.ZERO:
		p.face_towards(ball.position)


## First point on the ball's predicted path that this player can reach in time.
func intercept_point(p: Footballer) -> Vector3:
	if _path.is_empty():
		return ball.position
	var speed: float = 6.2 + p.info["spd"] * 0.02
	for i in _path.size():
		var q: Vector3 = _path[i]
		var t := (i + 1) * Ball.PREDICT_STEP
		if q.y < 1.35 and _flat_dist(p, q) <= speed * maxf(0.0, t - 0.15) + 0.5:
			return Vector3(q.x, 0, q.z)
	var last: Vector3 = _path[_path.size() - 1]
	return Vector3(last.x, 0, last.z)


func _skill_for(p: Footballer, dir: Vector3) -> String:
	# Directional street moves: the same skill button selects a move from stick direction
	# and defender spacing, rather than exposing a row of separate buttons.
	var forward := p.fwd()
	var side := Vector3(forward.z, 0.0, -forward.x)
	var nearest_defender := nearest(opponents(p.team), p.position)
	var to_defender := nearest_defender.position - p.position
	to_defender.y = 0.0
	var distance := to_defender.length()
	var in_front := distance > 0.01 and forward.dot(to_defender.normalized()) > 0.68
	if in_front and distance < 1.65 and p.info["drb"] >= 68:
		return "nutmeg"
	if dir.length() < 0.3:
		return "stepover"
	var d := dir.normalized()
	var forward_dot := d.dot(forward)
	var side_dot := d.dot(side)
	if forward_dot < -0.62:
		return "dragback"
	if forward_dot > 0.72:
		return "heel_flick" if p.info["drb"] >= 88 else "rainbow"
	if absf(side_dot) > 0.68:
		return "elastico"
	if forward_dot > 0.15:
		return "body_feint"
	return "roulette"


func _street_skill_for(p: Footballer, dir: Vector3) -> String:
	# Advanced freestyle set inspired by Brazilian street-football flair.
	# The stick direction selects the trick; defender distance changes the risk/reward.
	var forward := p.fwd()
	var side := Vector3(forward.z, 0.0, -forward.x)
	var d := dir.normalized() if dir.length() > 0.25 else Vector3.ZERO
	var nearest_defender := nearest(opponents(p.team), p.position)
	var to_defender := nearest_defender.position - p.position
	to_defender.y = 0.0
	var close := to_defender.length() < 2.0
	if close and forward.dot(to_defender.normalized()) > 0.55:
		return "triple_elastico" if p.info["drb"] >= 82 else "hocus_pocus"
	if d == Vector3.ZERO:
		return "around_world"
	var fd := d.dot(forward)
	var sd := d.dot(side)
	if fd > 0.55:
		return "sombrero"
	if fd < -0.55:
		return "hocus_pocus"
	if absf(sd) > 0.55:
		return "air_elastico"
	return "seal_dribble" if p.info["drb"] >= 90 else "neymar_chop"


func _switch_player() -> void:
	var list := players.filter(func(o: Footballer) -> bool: return o.team == 0 and not o.is_keeper and o != active)
	var next := nearest(list, ball.position + ball.vel * 0.3)
	if next:
		active = next


func _pick_active() -> void:
	if owner_p and owner_p.team == 0 and not owner_p.is_keeper:
		active = owner_p
	elif pass_target and pass_target.team == 0 and not pass_target.is_keeper:
		active = pass_target
	elif demo or active == null:
		var list := players.filter(func(o: Footballer) -> bool: return o.team == 0 and not o.is_keeper)
		active = nearest(list, ball.position)


# ------------------------------------------------------------------ actions
func _release(p: Footballer, v: Vector3, cool := 0.35) -> void:
	owner_p = null
	queued = {}
	pass_from_team = -1
	ball.vel = v
	p.cooldown = cool
	last_touch = p
	G.play("kick", linear_to_db(clampf(v.length() / 22.0, 0.25, 1.0)))


func _impact(pos: Vector3, colour: Color, strength: float, particles := 20) -> void:
	camera_shake = maxf(camera_shake, minf(0.34, 0.18 + strength * 0.16))
	camera_shake_strength = maxf(camera_shake_strength, strength * 0.24)
	if not demo and hud:
		hud.impact(colour, minf(0.35, strength * 0.32))
		if OS.has_feature("android") or OS.has_feature("ios"):
			Input.vibrate_handheld(int(70.0 + strength * 150.0))
	if particles <= 0:
		return
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = particles
	burst.lifetime = 0.65
	burst.local_coords = false
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 0.28
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 165.0
	burst.initial_velocity_min = 2.2
	burst.initial_velocity_max = 7.0 + strength * 2.0
	burst.gravity = Vector3(0, -5.5, 0)
	burst.scale_amount_min = 0.035
	burst.scale_amount_max = 0.12 + strength * 0.025
	burst.color = colour
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.08
	particle_mesh.height = 0.16
	particle_mesh.radial_segments = 6
	particle_mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = 1.8
	particle_mesh.material = material
	burst.mesh = particle_mesh
	add_child(burst)
	burst.global_position = pos
	burst.finished.connect(burst.queue_free)
	burst.emitting = true


## kind: ground / lob / through.  power 0..1 is how long the button was held (tap = automatic).
func do_pass(p: Footballer, dir: Vector3, kind := "ground", power := 0.0) -> void:
	var first_time := owner_p == p and p.state == "trap"
	var aim := dir.normalized() if dir.length() > 0.3 else p.fwd()
	var wanted := lerpf(6.0, 28.0, clampf((power - 0.15) / 0.85, 0.0, 1.0))
	var ad := attack_dir(p.team)
	var best: Footballer = null
	var score_best := INF
	for m: Footballer in mates(p):
		var to := m.position - p.position
		var dist := maxf(to.length(), 0.1)
		var s := aim.angle_to(to) * 2.4 + dist * 0.025 + (2.5 if m.is_keeper else 0.0)
		if power > 0.25:
			s += absf(dist - wanted) * 0.09
		if kind == "through":
			s -= to.x * ad * 0.05
		if kind != "lob":
			for o: Footballer in opponents(p.team):  # blocked lane
				var t := clampf((o.position - p.position).dot(to) / (dist * dist), 0.0, 1.0)
				if o.position.distance_to(p.position + to * t) < 1.0:
					s += 0.7
		if s < score_best:
			score_best = s
			best = m
	if best == null:
		return
	var target := best.position
	if kind == "through":  # into the space ahead of the runner
		var run := Vector3(ad, 0, 0)
		if best.vel.length() > 1.5:
			run = (run + best.vel.normalized()).normalized()
		target += run * (3.5 + power * 6.0)
	else:
		var eta := p.position.distance_to(best.position) / 13.0
		target += best.vel * minf(eta, 1.0) * 0.85
	target.x = clampf(target.x, -G.HALF_L + 2.0, G.HALF_L - 2.0)
	target.z = clampf(target.z, -G.HALF_W + 1.2, G.HALF_W - 1.2)
	var d := target - ball.position
	d.y = 0
	var dist2 := d.length()
	var pressure := 1.0 if nearest(opponents(p.team), p.position).position.distance_to(p.position) < 1.6 else 0.0
	var error: float = (100.0 - p.info["pas"]) * 0.0007 + pressure * 0.022 + (0.025 if first_time else 0.0)
	var flat := d.normalized().rotated(Vector3.UP, rng.randfn(0.0, error))
	var v: Vector3
	if kind == "lob":
		var flight := clampf(0.8 + dist2 * 0.033, 0.95, 1.6)
		v = flat * (dist2 * 0.93 / flight * (1.0 + flight * 0.03))
		v.y = (Ball.R - ball.position.y) / flight + 0.5 * 9.81 * flight * 1.03
		stats["lobs"][p.team] += 1
	else:
		var arrive := 6.0 if kind == "ground" else 3.0
		var speed := sqrt(arrive * arrive + 6.4 * dist2)
		speed *= 1.0 + maxf(0.0, power - 0.5) * 0.25
		v = flat * clampf(speed, 8.0, 21.0)
		if kind == "through":
			stats["through"][p.team] += 1
	p.face_towards(target)
	p.set_state("kick", 0.34, {"power": 0.55 if kind == "lob" else 0.2})
	p.state_t = 0.09
	pass_point = target
	_release(p, v)
	pass_target = best
	pass_from_team = p.team
	stats["passes"][p.team] += 1


## Header (ball above the waist) or volley.
func do_header(p: Footballer, shoot: bool, dir: Vector3) -> void:
	var high := ball.position.y > 1.15
	if high:
		p.set_state("header", 0.6)
		stats["headers"][p.team] += 1
	else:
		p.set_state("kick", 0.4, {"power": 0.8})
		p.state_t = 0.1
	var goal := target_goal(p.team)
	queued = {}
	pass_from_team = -1
	if shoot:
		var aim_z := dir.z * 2.0 if absf(dir.z) > 0.3 else _best_corner(p)
		var flat := goal + Vector3(0, 0, aim_z) - ball.position
		flat.y = 0
		var speed: float = (12.0 if high else 17.0) + p.info["sht"] * 0.06
		var v := flat.normalized().rotated(Vector3.UP, rng.randfn(0.0, (100.0 - p.info["sht"]) * 0.0018)) * speed
		var t := flat.length() / speed
		v.y = (0.8 - ball.position.y) / t + 4.9 * t
		p.face_towards(goal)
		pass_target = null
		_release(p, v, 0.6)
		stats["shots"][p.team] += 1
	else:
		do_pass(p, dir, "ground", 0.0)
		if high:  # a headed pass stays in the air and drops to the receiver
			ball.vel *= 0.75
			ball.vel.y = 1.2
			p.set_state("header", 0.6)


func _best_corner(p: Footballer) -> float:
	var keepers := opponents(p.team).filter(func(o: Footballer) -> bool: return o.is_keeper)
	var kz: float = keepers[0].position.z if keepers.size() > 0 else 0.0
	return -1.75 if kz > 0.0 else 1.75


func do_shot(p: Footballer, power: float, aim_z: float, is_super := false) -> void:
	var goal := target_goal(p.team) + Vector3(0, 0, aim_z)
	var dist := p.position.distance_to(goal)
	var skill: float = p.info["sht"] / 100.0
	var pressure := 1.0 if nearest(opponents(p.team), p.position).position.distance_to(p.position) < 1.8 else 0.0
	var error := (1.0 - skill) * 1.7 + pressure * 0.5 + maxf(0.0, power - 0.85) * 4.0 + dist * 0.015
	var speed := 13.0 + power * (8.0 + skill * 7.0)
	var height := 0.25 + power * 1.25
	if is_super:
		error = 0.1
		speed = 36.0
		height = 1.6
	goal.z += rng.randfn(0.0, error * 0.5)
	height = maxf(0.15, height + rng.randfn(0.0, error * 0.22))
	var flat := goal - ball.position
	flat.y = 0
	var t := flat.length() / (speed * 0.96)
	var vy := (height - ball.position.y) / t + 0.5 * 9.81 * t
	var v := flat.normalized() * speed
	v.y = vy
	p.face_towards(goal)
	if not is_super:
		p.set_state("kick", 0.45, {"power": power})
		p.state_t = 0.1
	pass_target = null
	_release(p, v, 0.6)
	if is_super:
		cinematic_t = 1.8
		_impact(ball.position, Color(1.0, 0.36, 0.04), 1.0, 42)
	elif power >= 0.72:
		_impact(ball.position, Color(1.0, 0.78, 0.25), 0.22 + power * 0.24, 14)
	stats["shots"][p.team] += 1


func do_surge(p: Footballer) -> void:
	meter[p.team] = 0.0
	stats["surges"][p.team] += 1
	skill_note = {}
	var finishers := ["bicycle", "double_bicycle", "self_lift_bicycle", "volley", "header"]
	var finisher: String = finishers[rng.randi_range(0, finishers.size() - 1)]
	# Use a header naturally when the incoming ball is already high; otherwise the
	# player sets the ball up for an aerial finishing animation.
	if ball.position.y > 1.55 and rng.randf() < 0.65:
		finisher = "header"
	var finisher_names := {
		"bicycle": "مقصية خلفية!",
		"double_bicycle": "مقصية مزدوجة!",
		"self_lift_bicycle": "يرفعها لنفسه — مقصية!",
		"volley": "ضربة طائرة!",
		"header": "ضربة رأسية قاضية!"
	}
	var duration := 1.22 if finisher == "double_bicycle" else 1.08
	p.face_towards(target_goal(p.team))
	p.set_state("kick", duration, {"power": 1.0, "finisher_kind": finisher})
	hud.banner(finisher_names[finisher], Color(1.0, 0.5, 0.05), 1.5)
	G.play("surge")
	cinematic_t = 0.9
	_impact(p.position + Vector3(0, 0.6, 0), Color(1.0, 0.35, 0.04), 0.72, 36)
	ball.trail.emitting = true
	# Hold the ball at the striking point during the acrobatic wind-up.
	ball.frozen = true
	var forward := p.fwd()
	ball.position = p.position + forward * (0.42 if finisher == "self_lift_bicycle" else 0.78)
	ball.position.y = 0.48 if finisher == "self_lift_bicycle" else (1.9 if finisher == "header" else 1.48)
	Engine.time_scale = 0.42
	if finisher == "self_lift_bicycle":
		await get_tree().create_timer(0.20, false, true).timeout
		if not is_inside_tree() or not is_instance_valid(p) or owner_p != p:
			Engine.time_scale = 1.0
			ball.frozen = false
			return
		ball.position = p.position + forward * 0.78
		ball.position.y = 1.48
	await get_tree().create_timer(0.28, false, true).timeout
	Engine.time_scale = 1.0
	if not is_inside_tree() or not is_instance_valid(p) or owner_p != p:
		ball.frozen = false
		return
	ball.frozen = false
	super_ball = p.team
	var aim := _best_corner(p)
	if finisher == "header":
		do_shot(p, 1.0, aim, true)
	else:
		do_shot(p, 1.0, aim, true)


func do_skill(p: Footballer, kind: String) -> void:
	var durations := {"stepover": 0.62, "roulette": 0.7, "elastico": 0.5, "rainbow": 0.8, "body_feint": 0.46, "dragback": 0.58, "nutmeg": 0.64, "heel_flick": 0.72, "sombrero": 0.82, "hocus_pocus": 0.78, "air_elastico": 0.72, "triple_elastico": 0.9, "around_world": 1.05, "seal_dribble": 0.95, "neymar_chop": 0.62}
	var dur: float = durations.get(kind, 0.6)
	var near := nearest(opponents(p.team), p.position)
	var contested := near.position.distance_to(p.position) < 3.6
	var f := p.fwd()
	var side := Vector3(f.z, 0, -f.x)  # player's left
	if p.want.length() > 0.3 and p.want.dot(side) < -0.2:
		side = -side
	p.set_state("skill", dur, {"kind": kind, "side": side, "speed": maxf(p.vel.length(), 2.5)})
	p.cooldown = 0.0
	skill_note = {"p": p, "kind": kind, "contested": contested, "near": near, "start_pos": p.position, "start_forward": p.fwd(), "near_start": near.position}
	stats["skills"][p.team] += 1


## Moves the player and the ball during a skill move.
func _skill_motion(p: Footballer) -> Vector3:
	var k := clampf(p.state_t / p.state_dur, 0.0, 1.0)
	var f := p.fwd()
	var side: Vector3 = p.extra["side"]
	var sp: float = p.extra["speed"]
	var pos := p.position + f * 0.55
	match p.extra["kind"]:
		"stepover":
			p.vel = f * sp * (0.4 if k < 0.65 else 1.25) + side * (1.8 if k > 0.65 else 0.0)
		"roulette":
			p.vel = f * sp * 0.85 + side * sin(k * PI) * 2.2
			var a := TAU * smoothstep(0.0, 1.0, k)
			pos = p.position + f.rotated(Vector3.UP, a) * 0.45
		"elastico":
			p.vel = f * sp * 0.6 + side * (-1.6 if k < 0.45 else 4.2)
			pos += side * (-0.45 if k < 0.45 else 0.35)
		"body_feint":
			var fake_side := side * (-1.0 if k < 0.38 else 1.0)
			p.vel = f * sp * (0.45 if k < 0.38 else 1.18) + fake_side * (2.8 if k < 0.38 else 1.2)
			pos += fake_side * (0.5 if k < 0.38 else -0.35)
		"dragback":
			p.vel = f * (sp * 0.25 if k < 0.58 else maxf(sp, 4.8)) - side * sin(k * PI) * 0.7
			pos = p.position + f * lerpf(0.42, -0.42, minf(k * 1.45, 1.0))
		"nutmeg":
			var burst := 0.35 if k < 0.42 else 1.35
			p.vel = f * sp * burst + side * (0.4 if k < 0.42 else 1.1)
			pos = p.position + f * lerpf(0.35, 1.15, k) + side * sin(k * PI) * 0.22
		"heel_flick":
			p.vel = f * (sp * 0.45 if k < 0.45 else maxf(sp, 5.8))
			var heel_u := clampf(k, 0.0, 1.0)
			pos = p.position + f * lerpf(-0.35, 0.95, heel_u)
			pos.y = Ball.R + sin(heel_u * PI) * 1.65
			return pos
		"rainbow":
			p.vel = f * (sp * 0.5 if k < 0.45 else maxf(sp, 5.5))
			var u := clampf((k - 0.25) / 0.75, 0.0, 1.0)
			pos = p.position + f * lerpf(-0.25, 0.8, u)
			pos.y = Ball.R + sin(u * PI) * 2.3
			return pos
		"sombrero":
			p.vel = f * (sp * 0.35 if k < 0.42 else maxf(sp, 5.2))
			var u := clampf((k - 0.12) / 0.88, 0.0, 1.0)
			pos = p.position + f * lerpf(-0.3, 1.05, u)
			pos.y = Ball.R + sin(u * PI) * 2.0
			return pos
		"hocus_pocus":
			var fake := -1.0 if k < 0.48 else 1.0
			p.vel = f * sp * (0.42 if k < 0.48 else 1.12) + side * fake * (2.0 if k < 0.48 else 3.4)
			pos = p.position + f * 0.42 + side * fake * (0.42 if k < 0.48 else -0.28)
		"air_elastico":
			p.vel = f * sp * 0.72 + side * (sin(k * TAU) * 1.7)
			pos = p.position + f * 0.48 + side * sin(k * TAU) * 0.5
			pos.y = Ball.R + sin(k * PI) * 1.05
			return pos
		"triple_elastico":
			var wave := sin(k * TAU * 1.5)
			p.vel = f * sp * 0.82 + side * wave * 2.5
			pos = p.position + f * 0.48 + side * wave * 0.42
		"around_world":
			var orbit := k * TAU
			p.vel = f * sp * 0.55
			pos = p.position + f * 0.48 + side * cos(orbit) * 0.48
			pos.y = Ball.R + 0.22 + absf(sin(orbit)) * 0.78
			return pos
		"seal_dribble":
			p.vel = f * maxf(sp, 3.4)
			pos = p.position + f * 0.32
			pos.y = 1.72 + sin(k * TAU * 1.5) * 0.12
			return pos
		"neymar_chop":
			var chop := smoothstep(0.18, 0.68, k)
			p.vel = f * sp * lerpf(0.38, 1.22, chop) - side * sin(k * PI) * 1.8
			pos = p.position + f * lerpf(0.28, 0.72, chop) - side * sin(k * PI) * 0.35
	pos.y = Ball.R
	return pos


func _resolve_skill() -> void:
	if skill_note.is_empty():
		return
	var p: Footballer = skill_note["p"]
	if owner_p != p:
		skill_note = {}
		return
	if p.state == "skill":
		return
	var gain := 3.0
	var move_names := {"stepover": "ستيب أوفر", "roulette": "روليت", "elastico": "إيلاستيكو", "rainbow": "قوس قزح", "body_feint": "خداع بالجسم", "dragback": "سحب للخلف", "nutmeg": "كوبري", "heel_flick": "رفع بالكعب", "sombrero": "سمبريرو", "hocus_pocus": "هوكس بوكس", "air_elastico": "إيلاستيكو هوائي", "triple_elastico": "إيلاستيكو ثلاثي", "around_world": "حول العالم", "seal_dribble": "مراوغة الفقمة", "neymar_chop": "قصّة نيمار"}
	var move_name: String = move_names.get(skill_note["kind"], "مهارة")
	var text := move_name
	var near: Footballer = skill_note["near"]
	var contested: bool = skill_note["contested"]
	var beaten := false
	var panna := false
	if contested:
		gain = 11.0
		text = "راوغه بـ " + move_name
		if is_instance_valid(near):
			var start_forward: Vector3 = skill_note["start_forward"]
			var start_pos: Vector3 = skill_note["start_pos"]
			var near_start: Vector3 = skill_note["near_start"]
			var defender_was_ahead: bool = (near_start - start_pos).dot(start_forward) > 0.25
			var defender_is_behind: bool = (near.position - p.position).dot(start_forward) < -0.10
			var lateral_gap: Vector3 = (near.position - p.position) - start_forward * (near.position - p.position).dot(start_forward)
			panna = skill_note["kind"] == "nutmeg" and defender_was_ahead and defender_is_behind and lateral_gap.length() < 1.55
			if panna:
				gain = 30.0
				text = "كاو! مرّرها بين قدميه!"
				near.set_state("stumble", 0.82)
				near.vel = -start_forward * 2.8 + Vector3(0.0, 0.0, 0.0)
				respect[p.team] += 100
				_impact(p.position + Vector3(0, 0.8, 0), Color(1.0, 0.68, 0.08), 0.95, 42)
				G.play("panna", 0.0)
				if p.team == 0 and not demo:
					hud.banner("كاااو! إذلال في الشارع!", Color(1.0, 0.72, 0.12), 1.15)
			else:
				beaten = (near.position - p.position).dot(p.fwd()) < 0.0
				if beaten:
					gain = 17.0
					text = "تجاوز رهيب بـ " + move_name
					near.set_state("stumble", 0.58)
					near.vel = -p.fwd() * 2.2 + Vector3(0, 0, rng.randf_range(-0.8, 0.8))
				respect[p.team] += 18
				G.play("flair", -7.0)
				_impact(p.position + Vector3(0, 0.7, 0), Color(1.0, 0.72, 0.12) if beaten else Color(0.2, 0.88, 1.0), 0.52 if beaten else 0.18, 28 if beaten else 10)
	if last_skill[p.team] == skill_note["kind"] and not panna:
		gain *= 0.5
	last_skill[p.team] = skill_note["kind"]
	_add_meter(p.team, gain * (0.7 + p.info["drb"] * 0.004))
	if p.team == 0 and not demo:
		hud.popup(text + "  +" + str(gain) + ("  |  احترام +100" if panna else ""))
	skill_note = {}


func _add_meter(team: int, v: float) -> void:
	var before: float = meter[team]
	meter[team] = minf(100.0, before + v)
	if before < 100.0 and meter[team] >= 100.0 and team == 0 and not demo:
		hud.banner("الضربة القاضية جاهزة — اضغط تسديد", Color(1, 0.75, 0.1), 1.6)


func do_tackle(p: Footballer, slide: bool) -> void:
	if p.tackle_cd > 0.0 or p.is_keeper:
		return
	p.face_towards(ball.position)
	var dir := p.fwd()
	if slide:
		p.tackle_cd = 1.65
		p.set_state("slide", 1.05, {
			"done": false,
			"slide_dir": dir,
			"slide_origin": p.position,
			"slide_contact": false
		})
		# A committed, low tackle carries the player's momentum across the turf.
		p.vel = dir * maxf(8.8, p.vel.length() + 4.0)
	else:
		p.tackle_cd = 0.85
		p.set_state("tackle", 0.48, {"done": false})
		p.vel = dir * 5.2


func _distance_to_segment(point: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	ab.y = 0.0
	var ap := point - a
	ap.y = 0.0
	var denom := maxf(ab.length_squared(), 0.0001)
	var t := clampf(ap.dot(ab) / denom, 0.0, 1.0)
	return Vector2(point.x - (a.x + ab.x * t), point.z - (a.z + ab.z * t)).length()


func _resolve_tackles() -> void:
	for p in players:
		if (p.state != "tackle" and p.state != "slide") or p.extra.get("done", true):
			continue
		var sliding := p.state == "slide"
		var dir: Vector3 = p.extra.get("slide_dir", p.fwd()) if sliding else p.fwd()
		var start := p.position - dir * (0.30 if sliding else 0.0)
		var finish := p.position + dir * (1.30 if sliding else 0.62)
		# Sliding contact is swept along the extended leg, not a single point.
		var ball_contact := _distance_to_segment(ball.position, start, finish) < (0.72 if sliding else 0.48)
		var carrier_contact := owner_p != null and owner_p.team != p.team and _distance_to_segment(owner_p.position, start, finish) < (0.92 if sliding else 0.62)
		if sliding:
			# Give the tackle a real approach and recovery phase; contact is live mid-slide.
			if p.state_t < 0.12 or p.state_t > 0.78:
				continue
		elif p.state_t > 0.30:
			continue
		if not ball_contact and not carrier_contact:
			continue
		p.extra["done"] = true
		p.extra["slide_contact"] = true
		if owner_p == null:
			if ball_contact and ball.position.y <= 0.9:
				ball.vel = dir * (9.0 if sliding else 6.5) + Vector3(0.0, 0.8, 0.0)
				last_touch = p
			continue
		if owner_p.team == p.team or owner_p.is_keeper or owner_p.state == "charge":
			continue
		var victim := owner_p
		var chance: float = 0.50 + (p.info["def"] - victim.info["drb"]) * 0.006
		if sliding:
			chance += clampf(p.vel.length() * 0.025, 0.0, 0.20)
		if p.fwd().dot(victim.fwd()) > 0.6:
			chance -= 0.18
		if victim.state == "skill":
			chance = 0.08
		if rng.randf() < clampf(chance, 0.08, 0.88):
			stats["tackles"][p.team] += 1
			var loose_dir := dir if sliding else p.fwd()
			_release(victim, loose_dir * (6.0 if sliding else 5.0) + Vector3(rng.randf_range(-1.5, 1.5), 1.1, rng.randf_range(-1.5, 1.5)), 0.9)
			victim.set_state("stumble", 0.78)
			_impact(victim.position + Vector3(0, 0.7, 0), Color(1.0, 0.34, 0.12), 0.4, 18)
			skill_note = {}
			_add_meter(p.team, 5.0)
		else:
			p.set_state("stumble", 0.75)
			p.vel *= 0.3


# ------------------------------------------------------------------ ball
func _update_ball(delta: float) -> void:
	if owner_p:
		var p := owner_p
		var old := ball.position
		if p.state == "skill":
			var k := _skill_motion(p)
			ball.position = ball.position.lerp(k, 1.0 - exp(-28.0 * delta))
		elif p.is_keeper:
			ball.position = p.position + p.fwd() * 0.35 + Vector3(0, 1.05, 0)
		else:
			# rhythmic touches: the ball runs ahead and the player catches up
			var sp := p.vel.length()
			touch_phase += delta * (3.0 + sp * 1.25)
			var push := absf(sin(touch_phase)) * clampf(sp / 9.0, 0.0, 1.0)
			var loose: float = 0.5 + (100.0 - p.info["drb"]) * 0.006 + (0.35 if p.sprinting else 0.0)
			var target := p.position + p.fwd() * (0.48 + push * loose)
			target.y = Ball.R
			ball.position = ball.position.lerp(target, 1.0 - exp(-17.0 * delta))
		ball.position.x = clampf(ball.position.x, -G.HALF_L + 0.15, G.HALF_L - 0.15)
		ball.position.z = clampf(ball.position.z, -G.HALF_W + 0.15, G.HALF_W - 0.15)
		ball.vel = (ball.position - old) / maxf(delta, 0.001)
		ball.roll_visual(delta)
		if super_ball < 0:
			ball.trail.emitting = p.state == "charge"
		return
	ball.step(delta)
	if pending_kickoff >= 0:
		return
	if super_ball >= 0 and ball.vel.length() < 14.0:
		super_ball = -1
		ball.trail.emitting = false
	if not queued.is_empty():
		queued["ttl"] -= delta
		if queued["ttl"] <= 0.0:
			queued = {}
	if super_ball >= 0:
		# a super shot cannot be trapped by outfield players
		var gks := players.filter(func(o: Footballer) -> bool: return o.is_keeper and o.cooldown <= 0.0)
		for k: Footballer in gks:
			if _flat_dist(k, ball.position) < 0.78 and ball.position.y < 2.0 and ball.vel.length() <= 9.0:
				_take(k)
		return
	if _try_aerial():
		return
	# who can take a loose ball
	var best: Footballer = null
	var bd := INF
	for p in players:
		if p.cooldown > 0.0 or p.state in ["stumble", "slide", "dive", "celebrate", "header"]:
			continue
		var intended := pass_target == p
		var d := _flat_dist(p, ball.position)
		var max_h := 2.0 if p.is_keeper else (1.5 if intended else 1.1)
		var radius := 1.0 if intended else 0.75
		if p.is_keeper and ball.vel.length() > 9.0:
			continue  # fast balls have to be saved, not collected
		if d < radius and d - radius < bd and ball.position.y < max_h:
			bd = d - radius
			best = p
	if best == null:
		return
	var rel := (ball.vel - best.vel).length()
	if rel > (24.0 if pass_target == best else 17.0) and not best.is_keeper:  # too hot: deflection
		var n := (ball.position - best.position)
		n.y = 0
		ball.vel = ball.vel.bounce(n.normalized()) * 0.4
		best.cooldown = 0.3
		last_touch = best
		G.play("kick", -6.0)
		return
	_take(best)


## Possession changes hands: first touch, or the queued first-time action.
func _take(p: Footballer) -> void:
	var height := ball.position.y
	var rel := (ball.vel - p.vel).length()
	if pass_from_team == p.team:
		stats["completed"][p.team] += 1
	pass_from_team = -1
	owner_p = p
	last_touch = p
	pass_target = null
	keeper_hold = 0.8
	super_ball = -1
	ball.trail.emitting = false
	if not queued.is_empty() and queued["p"] == p:
		var q := queued
		queued = {}
		p.set_state("trap", 0.2, {"height": height})
		_kick(p, q["kind"], q["power"], q["dir"])
		return
	if not p.is_keeper and (rel > 7.0 or height > 0.4):
		# better dribblers kill the ball faster
		var dur: float = lerpf(0.4, 0.18, p.info["drb"] / 100.0) + (0.12 if height > 0.6 else 0.0)
		p.set_state("trap", dur, {"height": height})


## Balls above the knee can be headed or volleyed.
func _try_aerial() -> bool:
	var y := ball.position.y
	if y < 0.5 or y > 2.35:
		return false
	for p in players:
		if p.is_keeper or p.cooldown > 0.0 or (p.busy() and p.state != "trap"):
			continue
		if _flat_dist(p, ball.position) > 0.9:
			continue
		var human := p == active and not demo
		if human:
			if queued.is_empty() or queued["p"] != p:
				continue
			do_header(p, queued["kind"] == "shoot", queued["dir"])
			return true
		# the AI only heads when there is a reason: a chance to score, or a challenge
		var goal_dist := p.position.distance_to(target_goal(p.team))
		if goal_dist < 10.0 and y > 0.8:
			do_header(p, true, Vector3.ZERO)
			return true
		var pressed := nearest(opponents(p.team), p.position).position.distance_to(p.position) < 1.7
		if y > 1.3 and pressed:
			do_header(p, false, Vector3(attack_dir(p.team), 0, 0))
			return true
	return false


# ------------------------------------------------------------------ AI
func _ai(p: Footballer) -> void:
	if p.busy():
		return
	if owner_p == p:
		_ai_with_ball(p)
		return
	var ad := attack_dir(p.team)
	var chasers := players.filter(func(o: Footballer) -> bool: return o.team == p.team and not o.is_keeper)
	var lead_ball := ball.position + Vector3(ball.vel.x, 0, ball.vel.z) * 0.35
	chasers.sort_custom(func(a: Footballer, b: Footballer) -> bool:
		return a.position.distance_squared_to(lead_ball) < b.position.distance_squared_to(lead_ball))
	var rank: int = chasers.find(p)
	var target := p.home_pos
	var ours := owner_p != null and owner_p.team == p.team
	p.sprinting = false
	if pass_target == p and owner_p == null:
		_run_to(p, intercept_point(p))
		return
	if owner_p == null:
		lead_ball = intercept_point(p)
	if false:
		pass
	elif ours:
		# support: move ahead of the ball and stay wide
		var lane: float = [-8.0, 8.0, -3.0, 3.0][(players.find(p) % 5 + 3) % 4]
		var depth: float = [7.0, 5.0, -5.0, 10.0][rank % 4]
		target = Vector3(clampf(ball.position.x + ad * depth, -16, 16), 0, lane)
		p.sprinting = p.position.distance_to(target) > 7.0
	elif rank == 0 or (owner_p == null and rank == 1 and p.position.distance_to(ball.position) < 5.0):
		target = lead_ball
		p.sprinting = p.position.distance_to(target) > 3.0
		if owner_p and owner_p.team != p.team and not owner_p.is_keeper:
			var d := p.position.distance_to(owner_p.position)
			if d < 1.6 and p.think <= 0.0:
				p.think = rng.randf_range(0.35, 0.9) * (1.0 if p.team == 0 else 1.15)
				if rng.randf() < 0.55:
					do_tackle(p, d > 1.3 and rng.randf() < 0.15)
					return
	else:
		var own := goal_of(p.team)
		var marks := opponents(p.team).filter(func(o: Footballer) -> bool: return not o.is_keeper and o != owner_p)
		var mark := nearest(marks, p.home_pos.lerp(ball.position, 0.45))
		if rank == 1:
			target = ball.position.lerp(own, 0.35)
		elif mark:
			target = mark.position.lerp(own, 0.18)
		p.sprinting = p.position.distance_to(target) > 6.0
	var to := target - p.position
	to.y = 0
	p.want = to.normalized() * clampf(to.length() / 1.5, 0.0, 1.0) if to.length() > 0.35 else Vector3.ZERO
	if p.want == Vector3.ZERO:
		p.face_towards(ball.position)


func _ai_with_ball(p: Footballer) -> void:
	var goal := target_goal(p.team)
	var dist := p.position.distance_to(goal)
	var near := nearest(opponents(p.team), p.position)
	var nd := near.position.distance_to(p.position)
	var dir := (goal - p.position).normalized()
	if nd < 3.5:  # steer around the defender
		var away := p.position - near.position
		dir = (dir + away.normalized() * (3.5 - nd) * 0.45).normalized()
	if absf(p.position.z) > G.HALF_W - 2.5:
		dir.z -= signf(p.position.z) * 0.7
	p.want = dir.normalized()
	p.sprinting = nd > 3.0
	if p.think > 0.0:
		return
	p.think = rng.randf_range(0.25, 0.55)
	if meter[p.team] >= 100.0 and dist < 17.0:
		do_surge(p)
	elif dist < 12.0 and absf(p.position.z) < 9.0 and (nd > 1.4 or rng.randf() < 0.4):
		do_shot(p, rng.randf_range(0.45, 0.85), _best_corner(p))
	elif nd < 2.6 and rng.randf() < 0.18:
		var skill_kinds := ["stepover", "roulette", "elastico", "rainbow"]
		var skill_weights := PackedFloat32Array([0.15, 0.2, 0.35, 0.3])
		var roll := rng.randf()
		var skill_index := 0
		for i in skill_weights.size():
			roll -= skill_weights[i]
			if roll <= 0.0:
				skill_index = i
				break
		do_skill(p, skill_kinds[skill_index])
	elif (nd < 2.8 and rng.randf() < 0.6) or rng.randf() < 0.1:
		var roll := rng.randf()
		var kind := "ground"
		if roll < 0.22:
			kind = "through"
		elif roll < 0.38 and dist < 30.0:
			kind = "lob"
		do_pass(p, (goal - p.position).normalized(), kind, 0.0)


func _keeper_ai(p: Footballer, delta: float) -> void:
	var own := goal_of(p.team)
	var out := attack_dir(p.team)
	if owner_p == p:
		p.want = Vector3.ZERO
		p.face_towards(Vector3.ZERO)
		keeper_hold -= delta
		if keeper_hold <= 0.0 and not p.busy():
			do_pass(p, Vector3(out, 0, rng.randf_range(-0.6, 0.6)))
		return
	if p.state == "dive":
		_try_save(p)
		return
	if p.busy():
		return
	# incoming shot?
	if owner_p == null and ball.vel.x * out < -7.0:
		var t := (own.x + out * 0.6 - ball.position.x) / ball.vel.x
		if t > 0.0 and t < 0.75:
			var z := ball.position.z + ball.vel.z * t
			var y := maxf(0.1, ball.position.y + ball.vel.y * t - 4.9 * t * t)
			if absf(z) < G.GOAL_HALF + 0.6 and p.think <= 0.0 and not p.extra.get("armed", false):
				var reaction: float = maxf(0.055, 0.19 - p.info["gk"] * 0.00135)
				p.think = reaction
				p.extra = {"armed": true}
			if p.extra.get("armed", false) and p.think <= 0.0 and absf(z) < G.GOAL_HALF + 0.6:
				var side := z - p.position.z
				p.face_towards(p.position + Vector3(out, 0, 0))
				var local_dir := signf(side) * (1.0 if out > 0 else -1.0) * -1.0
				var reach := clampf(absf(side) / maxf(t, 0.15), 0.0, 4.6 + p.info["gk"] * 0.04)
				p.set_state("dive", 1.15, {"dir": local_dir, "height": y})
				p.vel = Vector3(0, 0, signf(side) * reach)
				return
		_try_save(p)
	elif p.extra.get("armed", false):
		p.extra = {}
	var depth := 1.1
	var target := own + Vector3(out * depth, 0, clampf(ball.position.z * 0.28, -1.7, 1.7))
	if owner_p == null and ball.position.distance_to(own) < 5.0 and ball.vel.length() < 6.0:
		target = ball.position
	var to := target - p.position
	to.y = 0
	p.want = to.normalized() * clampf(to.length(), 0.0, 1.0) if to.length() > 0.15 else Vector3.ZERO
	p.sprinting = false
	if p.want.length() < 0.5:
		p.face_towards(ball.position)
	var near_owner := owner_p != null and owner_p.team != p.team and owner_p.position.distance_to(p.position) < 1.5
	if near_owner and rng.randf() < 0.03:
		do_tackle(p, false)


func _try_save(p: Footballer) -> void:
	if owner_p != null or p.extra.get("saved", false):
		return
	var centre := p.position + Vector3(0, clampf(p.extra.get("height", 1.0), 0.3, 2.0), 0)
	var reach: float = 0.95 + p.info["gk"] * 0.0065
	if ball.position.distance_to(centre) > reach:
		return
	p.extra["saved"] = true
	if super_ball >= 0 and rng.randf() > 0.16:
		p.cooldown = 1.0
		return
	var speed := ball.vel.length()
	var out := attack_dir(p.team)
	stats["saves"][p.team] += 1
	super_ball = -1
	ball.trail.emitting = false
	last_touch = p
	_impact(ball.position, Color(0.2, 0.85, 0.55), 0.48, 24)
	if speed < 13.0 + p.info["gk"] * 0.04:
		owner_p = p
		keeper_hold = 1.4
		p.cooldown = 0.0
	else:
		ball.vel = Vector3(out * speed * 0.35, rng.randf_range(2.0, 5.0), rng.randf_range(-6.0, 6.0))
		p.cooldown = 0.5
	G.play("kick", -3.0)
	if not demo:
		hud.popup("تصدي رائع!")


# ------------------------------------------------------------------ goals & end
func _on_goal(side: float) -> void:
	if pending_kickoff >= 0 or over:
		return
	var team := 0 if side > 0 else 1
	score[team] += 1
	var scorer := last_touch
	var own_goal := scorer.team != team
	_impact(ball.position, Color(1.0, 0.72, 0.12) if team == 0 else Color(0.35, 0.68, 1.0), 0.9, 46)
	G.play("cheer")
	G.play("horn", -8.0)
	var text: String = "هــدف!  " + ("هدف عكسي" if own_goal else scorer.info["name"])
	hud.banner(text, Color(1, 0.8, 0.15) if team == 0 else Color(0.4, 0.75, 1.0), 2.6)
	for p in players:
		p.want = Vector3.ZERO
		if p.team == team:
			p.set_state("celebrate", 2.8)
	owner_p = null
	super_ball = -1
	ball.trail.emitting = false
	shot_charge = -1.0
	pending_kickoff = 1 - team
	pause_t = 2.8
	_add_meter(team, 5.0)
	if score[team] >= G.goal_limit:
		golden = true


func _end() -> void:
	over = true
	Engine.time_scale = 1.0
	G.play("horn")
	for p in players:
		p.want = Vector3.ZERO
		var won: bool = score[p.team] > score[1 - p.team]
		p.set_state("celebrate" if won else "move", 0.0)
	_update_hud(0.0)
	finished.emit()


# ------------------------------------------------------------------ camera & HUD
func _camera(delta: float) -> void:
	if delta <= 0.0:
		return
	var subject := active.position if active and not demo else ball.position
	var focus := subject.lerp(Vector3(ball.position.x, 0, ball.position.z), 0.45)
	var pos: Vector3
	var look: Vector3
	var fov := 56.0
	if cam_mode == 0:
		pos = Vector3(focus.x - 10.5, 6.4, focus.z * 0.72)
		look = Vector3(focus.x + 3.0, 0.4, focus.z * 0.85)
	else:
		pos = Vector3(focus.x * 0.75, 9.5, focus.z * 0.35 + 16.5)
		look = Vector3(focus.x * 0.85, 0.3, focus.z * 0.5)
		fov = 50.0
	var charging := owner_p != null and owner_p.state == "charge"
	if charging:
		var f := owner_p.fwd()
		pos = owner_p.position - f * 2.6 + Vector3(0, 1.7, 0) + Vector3(f.z, 0, -f.x) * 1.3
		look = owner_p.position + f * 3.0 + Vector3(0, 0.9, 0)
		fov = 48.0
	elif cinematic_t > 0.0 and super_ball >= 0:
		var attack := attack_dir(super_ball)
		pos = ball.position - Vector3(attack * 5.5, -3.6, -signf(ball.vel.z + 0.01) * 4.5)
		look = ball.position + ball.vel * 0.18
		fov = lerpf(48.0, 39.0, clampf(cinematic_t / 1.8, 0.0, 1.0))
	var w := 1.0 - exp(-(9.0 if charging else 4.5) * delta / maxf(Engine.time_scale, 0.1))
	camera_shake = maxf(0.0, camera_shake - delta)
	var shake_fade := camera_shake / 0.34 if camera_shake > 0.0 else 0.0
	if camera_shake <= 0.0:
		camera_shake_strength = 0.0
	var shake := sin(Time.get_ticks_msec() * 0.083) * camera_shake_strength * shake_fade
	pos += Vector3(shake, absf(shake) * 0.48, -shake * 0.32)
	camera.position = camera.position.lerp(pos, w)
	var current := camera.position - camera.global_basis.z * camera.position.distance_to(look)
	camera.look_at(current.lerp(look, minf(1.0, w * 1.8)))
	camera.fov = lerpf(camera.fov, fov + absf(shake) * 9.0, w)


func _update_hud(_delta: float) -> void:
	if hud:
		hud.refresh(self)
