class_name Footballer
extends Node3D
## One player: momentum-based movement, turning, action states and animation.

var info: Dictionary
var team := 0
var is_keeper := false
var home_pos := Vector3.ZERO
var vel := Vector3.ZERO
var facing := 0.0
var want := Vector3.ZERO      # desired direction (length 0..1)
var sprinting := false
var stamina := 1.0
var state := "move"
var state_t := 0.0
var state_dur := 0.0
var extra := {}
var cooldown := 0.0           # delay before this player may take the ball again
var tackle_cd := 0.0
var think := 0.0
var model: PlayerModel
var ring: MeshInstance3D
var _anim_prev_vel := Vector3.ZERO
var carrying_ball := false


func setup(data: Dictionary, team_id: int, keeper: bool, number: int) -> void:
	info = data
	team = team_id
	is_keeper = keeper
	model = PlayerModel.new()
	add_child(model)
	var kit: Dictionary = G.TEAM_KITS[G.home_kit] if team_id == 0 else G.TEAM_KITS[G.away_kit]
	var shirt: Color = kit["shirt"]
	var shorts: Color = kit["shorts"]
	var trim: Color = kit["trim"]
	if keeper:
		shirt = kit["keeper"]
		trim = Color(0.035, 0.04, 0.055)
	model.setup(info, shirt, shorts, trim, number)
	ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.48
	t.outer_radius = 0.56
	ring.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.8, 0.1)
	ring.material_override = m
	ring.scale.y = 0.15
	ring.position.y = 0.03
	ring.visible = false
	add_child(ring)


func fwd() -> Vector3:
	return Vector3(sin(facing), 0, cos(facing))


func max_speed() -> float:
	var base: float = 5.0 + info["spd"] * 0.013
	if sprinting and stamina > 0.05:
		base = 6.2 + info["spd"] * 0.024
	return base


func busy() -> bool:
	return state != "move"


func set_state(s: String, duration: float, data := {}) -> void:
	state = s
	state_t = 0.0
	state_dur = duration
	extra = data


func face_towards(p: Vector3) -> void:
	var d := p - position
	if Vector2(d.x, d.z).length() > 0.05:
		facing = atan2(d.x, d.z)


func step(delta: float, has_ball: bool) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	tackle_cd = maxf(0.0, tackle_cd - delta)
	state_t += delta
	if state != "move" and state_dur > 0.0 and state_t >= state_dur:
		set_state("move", 0.0)
	var speed := vel.length()
	if sprinting and speed > 3.0:
		stamina = maxf(0.0, stamina - delta * 0.09)
	else:
		stamina = minf(1.0, stamina + delta * 0.07)

	match state:
		"move":
			var target := want * max_speed()
			if has_ball:
				target *= 0.9 + info["drb"] * 0.0006
			if want.length() > 0.1:
				var desired := atan2(want.x, want.z)
				var diff := absf(angle_difference(facing, desired))
				# faster players turn wider; sharp reversals need a planted foot
				var rate := lerpf(13.0, 5.0, clampf(speed / 9.0, 0.0, 1.0))
				rate *= 0.85 + info["drb"] * 0.003
				facing = rotate_toward(facing, desired, rate * delta)
				if diff > 1.9 and speed > 3.5:
					target *= 0.15
			var accel: float = 11.0 + info["spd"] * 0.05 if target.length() > speed else 19.0
			vel = vel.move_toward(target, accel * delta)
		"kick":
			vel = vel.move_toward(Vector3.ZERO, 9.0 * delta)
		"trap":
			vel = vel.move_toward(want * 3.0, 12.0 * delta)
			if want.length() > 0.1:
				facing = rotate_toward(facing, atan2(want.x, want.z), 7.0 * delta)
		"header":
			vel = vel.move_toward(Vector3.ZERO, 5.0 * delta)
		"tackle":
			vel = vel.move_toward(Vector3.ZERO, 11.0 * delta)
		"slide":
			# Preserve the initial burst, then let turf friction slow the player naturally.
			var slide_drag := 2.8 if state_t < 0.30 else (6.5 if state_t < 0.72 else 13.0)
			vel = vel.move_toward(Vector3.ZERO, slide_drag * delta)
			if want.length() > 0.2 and state_t < 0.24:
				var steer := want.normalized() * 0.8
				vel.x = lerpf(vel.x, maxf(0.0, vel.length()) * steer.x + vel.x * 0.25, 0.35 * delta)
				vel.z = lerpf(vel.z, maxf(0.0, vel.length()) * steer.z + vel.z * 0.25, 0.35 * delta)
		"stumble", "charge", "celebrate":
			vel = vel.move_toward(Vector3.ZERO, 12.0 * delta)
		"dive":
			if state_t > 0.5:
				vel = vel.move_toward(Vector3.ZERO, 14.0 * delta)
		"skill":
			pass  # velocity is scripted by the match
	position += vel * delta
	var lim_x := G.HALF_L - 0.45
	var lim_z := G.HALF_W - 0.45
	position.x = clampf(position.x, -lim_x, lim_x)
	position.z = clampf(position.z, -lim_z, lim_z)


func animate(delta: float) -> void:
	var yaw := facing
	if state == "skill" and extra.get("kind", "") == "roulette":
		yaw += TAU * smoothstep(0.0, 1.0, state_t / state_dur)
	var turn := angle_difference(model.rotation.y, yaw)
	model.rotation.y = yaw
	if state == "move" and delta > 0.0:
		var bank := clampf(-turn / delta * vel.length() * 0.006, -0.22, 0.22)
		model.rotation.z = lerpf(model.rotation.z, bank, 1.0 - exp(-8.0 * delta))
	else:
		model.rotation.z = lerpf(model.rotation.z, 0.0, 1.0 - exp(-8.0 * delta))
	var anim := state
	if is_keeper and state == "move" and vel.length() < 1.0:
		anim = "ready_keeper"
	var data := extra.duplicate()
	data["dur"] = state_dur
	var local := vel.rotated(Vector3.UP, -yaw)
	var local_accel := Vector3.ZERO
	if delta > 0.0001:
		local_accel = ((vel - _anim_prev_vel) / delta).rotated(Vector3.UP, -yaw)
	_anim_prev_vel = vel
	if local.length() > 0.1:
		data["move_dir"] = Vector2(local.x, local.z).normalized()
	data["local_accel"] = Vector2(local_accel.x, local_accel.z)
	data["turn_rate"] = turn / maxf(delta, 0.0001)
	data["has_ball"] = carrying_ball
	model.animate(delta, vel.length(), anim, state_t, data)
