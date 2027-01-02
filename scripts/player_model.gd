class_name PlayerModel
extends Node3D
## Visual human: loads a rigged GLB, dresses it and animates the skeleton procedurally.
## Any replacement GLB with the same bone and material names works unchanged.

const BONES := ["hips", "spine", "chest", "neck", "head",
	"clav_L", "uarm_L", "farm_L", "hand_L", "thigh_L", "shin_L", "foot_L", "toe_L",
	"clav_R", "uarm_R", "farm_R", "hand_R", "thigh_R", "shin_R", "foot_R", "toe_R"]

var skel: Skeleton3D
var body: Node3D
var phase := 0.0
var _id := {}
var _down := {}
var _cur := {}
var _tgt := {}
var _hip_rest := Vector3.ZERO
var _foot_rest := 0.0
var _leg_rest := {}  # per side: hip joint, thigh/shin lengths and rest angles
var _t := 0.0
var _last_state := "move"
var _kick_left := false


func setup(info: Dictionary, shirt: Color, shorts: Color, trim: Color, number: int) -> void:
	body = (load("res://assets/players/player_%s.glb" % info["model"]) as PackedScene).instantiate()
	add_child(body)
	body.scale = Vector3.ONE * float(info["h"])
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	for b in BONES:
		_id[b] = skel.find_bone(b)
		_cur[b] = Quaternion.IDENTITY
	_hip_rest = skel.get_bone_rest(_id["hips"]).origin
	_foot_rest = skel.get_bone_global_rest(_id["foot_L"]).origin.y
	for side in ["L", "R"]:
		var a := skel.get_bone_global_rest(_id["uarm_" + side]).origin
		var b := skel.get_bone_global_rest(_id["farm_" + side]).origin
		var s := 1.0 if side == "L" else -1.0
		_down[side] = Quaternion((b - a).normalized(), Vector3(s * 0.2, -0.98, 0.0).normalized())
	for side in ["L", "R"]:
		var hip := skel.get_bone_global_rest(_id["thigh_" + side]).origin
		var knee := skel.get_bone_global_rest(_id["shin_" + side]).origin
		var ankle := skel.get_bone_global_rest(_id["foot_" + side]).origin
		_leg_rest[side] = {"hip": hip, "ankle": ankle,
			"a": Vector2(knee.z - hip.z, knee.y - hip.y).length(),
			"b": Vector2(ankle.z - knee.z, ankle.y - knee.y).length(),
			"ta": atan2(knee.z - hip.z, hip.y - knee.y),
			"sa": atan2(ankle.z - knee.z, knee.y - ankle.y)}
	var colours := {"skin": info["skin"], "jersey": shirt, "shorts": shorts, "socks": trim,
		"boots": Color(0.05, 0.05, 0.06), "hair": info["hair"], "eyes": Color.WHITE}
	if number % 2 == 0:
		colours["boots"] = Color(0.82, 0.84, 0.86)
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mi as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh: Mesh = mesh_instance.mesh
		for i in mesh.get_surface_count():
			var surface_material := mesh.surface_get_material(i)
			var key := surface_material.resource_name if surface_material != null else ""
			var m := StandardMaterial3D.new()
			m.albedo_color = colours.get(key, Color.WHITE)
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.roughness = {"skin": 0.54, "jersey": 0.72, "shorts": 0.78, "boots": 0.28, "hair": 0.68, "eyes": 0.12}.get(key, 0.82)
			m.metallic_specular = 0.32 if key == "skin" else 0.48
			if key == "jersey" or key == "skin":
				m.rim_enabled = true
				m.rim = 0.35
				m.rim_tint = 0.7
			if key == "jersey" or key == "shorts":
				m.clearcoat_enabled = true
				m.clearcoat = 0.15
				m.clearcoat_roughness = 0.7
			if key == "skin":
				m.rim = 0.28
				m.rim_tint = 0.35
			if key == "eyes":
				m.metallic = 0.05
				m.metallic_specular = 0.7
			(mi as MeshInstance3D).set_surface_override_material(i, m)
	_add_label(str(number), Vector3(0, 0.04, -0.19), PI, 96, trim)
	_add_label(str(number), Vector3(0.08, 0.06, 0.197), 0.0, 40, trim)


func _add_label(text: String, offset: Vector3, yaw: float, size: int, colour: Color) -> void:
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "chest"
	var l := Label3D.new()
	l.text = text
	l.font = G.font
	l.font_size = size
	l.pixel_size = 0.0022
	l.modulate = colour
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.position = offset
	l.rotation.y = yaw
	att.add_child(l)


func _rx(a: float) -> Quaternion:
	return Quaternion(Vector3.RIGHT, a)


func _ry(a: float) -> Quaternion:
	return Quaternion(Vector3.UP, a)


func _rz(a: float) -> Quaternion:
	return Quaternion(Vector3.BACK, a)


## hip: forward swing, knee: bend, out: sideways, twist: toe direction
func _leg(side: String, hip: float, knee: float, out := 0.0, twist := 0.0, toe := 0.0) -> void:
	var s := 1.0 if side == "L" else -1.0
	_tgt["thigh_" + side] = _rz(s * out) * _rx(-hip) * _ry(s * twist)
	_tgt["shin_" + side] = _rx(knee)
	_tgt["foot_" + side] = _rx(clampf(hip - knee, -0.7, 0.5) + toe)


## swing: forward, out: away from body, elbow: bend
func _arm(side: String, swing: float, out: float, elbow: float) -> void:
	var s := 1.0 if side == "L" else -1.0
	var q: Quaternion = _rx(-swing) * _rz(s * out) * _down[side]
	_tgt["uarm_" + side] = q
	_tgt["farm_" + side] = q.inverse() * _rx(-elbow) * q


func _torso(lean: float, twist := 0.0, side := 0.0) -> void:
	_tgt["spine"] = _rx(lean * 0.5) * _ry(twist * 0.5) * _rz(side * 0.5)
	_tgt["chest"] = _rx(lean * 0.4) * _ry(twist * 0.5) * _rz(side * 0.5)
	_tgt["neck"] = _rx(-lean * 0.3) * _ry(-twist * 0.4)
	_tgt["head"] = _rx(-lean * 0.35) * _ry(-twist * 0.4)


## Feet follow the ground: while planted, a foot travels backwards (relative to the body)
## exactly as fast as the body travels forwards. Returns how far the hips must drop.
func _gait(speed: float, dir: Vector2) -> float:
	var h: float = body.scale.y
	var cycle := _cycle_length(speed)
	var duty := _duty(speed)
	var travel := duty * cycle / h  # distance covered by a planted foot, model units
	var feet := {}
	var drop := 0.05
	for side in ["L", "R"]:
		var u := fposmod(phase / TAU + (0.0 if side == "L" else 0.5), 1.0)
		var along := 0.0
		var lift := 0.0
		var pitch := 0.0
		if u < duty:  # stance
			along = travel * (0.5 - u / duty)
		else:  # swing: starts and ends at ground speed, so touch-down does not skid
			var k := (u - duty) / (1.0 - duty)
			var m := -travel / duty * (1.0 - duty)
			var k2 := k * k
			var k3 := k2 * k
			along = (2 * k3 - 3 * k2 + 1) * (-travel * 0.5) + (k3 - 2 * k2 + k) * m \
					+ (-2 * k3 + 3 * k2) * (travel * 0.5) + (k3 - k2) * m
			lift = pow(sin(PI * k), 1.2) * lerpf(0.09, 0.38, clampf((speed - 1.5) / 6.0, 0.0, 1.0))
			pitch = sin(PI * k) * 0.5
		feet[side] = [along, lift, pitch]
		if u < duty:
			var r: Dictionary = _leg_rest[side]
			var reach: float = (r["a"] + r["b"]) * 0.985
			var z: float = along * dir.y
			var x: float = along * dir.x
			var standing: float = r["hip"].y - r["ankle"].y
			drop = maxf(drop, standing - sqrt(maxf(0.1, reach * reach - z * z - x * x)))
	for side in ["L", "R"]:
		var r: Dictionary = _leg_rest[side]
		var along: float = feet[side][0]
		var x: float = along * dir.x
		var down: float = r["hip"].y - drop - (r["ankle"].y + feet[side][1])
		var roll := atan2(x, down)  # sideways part of the step
		var dz: float = r["ankle"].z - r["hip"].z + along * dir.y
		var dy := sqrt(down * down + x * x)
		var a: float = r["a"]
		var b: float = r["b"]
		var c := clampf(sqrt(dz * dz + dy * dy), absf(a - b) + 0.01, a + b - 0.002)
		var thigh := atan2(dz, dy) + acos(clampf((a * a + c * c - b * b) / (2 * a * c), -1.0, 1.0))
		var bend := PI - acos(clampf((a * a + b * b - c * c) / (2 * a * b), -1.0, 1.0))
		var hip_d: float = thigh - r["ta"]
		var knee_d: float = bend - (r["ta"] - r["sa"])
		_tgt["thigh_" + side] = _rz(roll) * _rx(-hip_d)
		_tgt["shin_" + side] = _rx(knee_d)
		_tgt["foot_" + side] = _rx(hip_d - knee_d + feet[side][2]) * _rz(-roll)
	return drop


func _cycle_length(speed: float) -> float:
	return clampf(0.95 + speed * 0.36, 1.2, 3.7)  # metres per full cycle (two steps)


func _duty(speed: float) -> float:
	return clampf(0.66 - speed * 0.065, 0.22, 0.6)  # share of the cycle a foot is planted


## state: move / kick / skill / tackle / slide / stumble / dive / celebrate
func animate(delta: float, speed: float, state: String, st: float, extra: Dictionary) -> void:
	_t += delta
	if state != _last_state and state == "kick":
		_kick_left = not _kick_left
	_last_state = state
	_tgt.clear()
	var hip_offset := Vector3.ZERO
	var grounded := true
	var body_rot := Vector3.ZERO
	var blend := 16.0
	var run := clampf(speed / 7.5, 0.0, 1.0)
	var move := clampf(speed / 1.2, 0.0, 1.0)
	# stride length grows with speed, so cadence stays human
	phase = fmod(phase + delta * speed / _cycle_length(speed) * TAU, TAU)

	# locomotion base pose
	var ready := 1.0 - move
	var breathe := sin(_t * 2.2) * 0.015
	var amp := (0.38 + 0.55 * run) * move
	for side in ["L", "R"]:
		var p := PI * 0.5 - phase + (0.0 if side == "L" else PI)
		var hip := sin(p) * amp + 0.12 * run + 0.2 * ready
		var lift := maxf(0.0, cos(p))
		var knee := (0.18 + lift * (0.7 + 1.35 * run)) * move + 0.34 * ready
		_leg(side, hip, knee, 0.09 * ready + 0.02, 0.1 * ready)
		_arm(side, -sin(p) * (0.35 + 0.7 * run) * move - 0.05, 0.05 + 0.16 * ready, 0.35 + 1.15 * run)
	var move_dir: Vector2 = extra.get("move_dir", Vector2(0.0, 1.0))
	var local_accel: Vector2 = extra.get("local_accel", Vector2.ZERO)
	var lateral := clampf(move_dir.x, -1.0, 1.0)
	var backward := clampf(-move_dir.y, 0.0, 1.0)
	var cut_load := clampf(absf(local_accel.x) / 18.0, 0.0, 1.0)
	var brake_load := clampf(-local_accel.y / 20.0, 0.0, 1.0)
	_torso(0.1 + 0.2 * run + breathe + brake_load * 0.28 - backward * 0.12,
		-sin(phase) * 0.16 * run - lateral * 0.18,
		-clampf(local_accel.x / 22.0, -0.32, 0.32))
	_arm("L", -sin(phase) * (0.35 + 0.7 * run) * move + lateral * 0.12, 0.05 + 0.16 * ready + cut_load * 0.25, 0.35 + 1.15 * run)
	_arm("R", -sin(phase + PI) * (0.35 + 0.7 * run) * move - lateral * 0.12, 0.05 + 0.16 * ready + cut_load * 0.25, 0.35 + 1.15 * run)
	if backward > 0.25:
		for side in ["L", "R"]:
			_leg(side, -0.12 + sin(phase + (0.0 if side == "L" else PI)) * 0.28, 0.45 + maxf(0.0, cos(phase)) * 0.32, 0.10)
	if cut_load > 0.15:
		body_rot.z = clampf(-local_accel.x * 0.012, -0.22, 0.22)
	hip_offset.y = run * maxf(0.0, -cos(phase * 2.0)) * 0.055

	match state:
		"kick":
			blend = 34.0
			var power: float = clampf(extra.get("power", 0.6), 0.0, 1.0)
			var dur: float = maxf(0.01, extra.get("dur", 0.4))
			var k := clampf(st / dur, 0.0, 1.0)
			var finisher_kind: String = extra.get("finisher_kind", "")
			if finisher_kind != "":
				match finisher_kind:
					"bicycle":
						var bicycle_hit := smoothstep(0.48, 0.78, k)
						var bicycle_scissor := sin(k * PI * 1.65)
						_leg("R", -0.9 + 2.0 * bicycle_hit + 0.72 * bicycle_scissor, 0.72 + 0.8 * (1.0 - bicycle_hit), 0.12, -0.18)
						_leg("L", 0.9 - 1.55 * bicycle_hit - 0.58 * bicycle_scissor, 0.48 + 0.6 * bicycle_hit, -0.12, 0.18)
						_torso(-0.82 + 0.24 * bicycle_hit, 0.0, 0.12 * bicycle_scissor)
						_arm("L", 0.35, 1.25, 0.5)
						_arm("R", -0.35, 1.25, 0.5)
					"double_bicycle":
						var double_phase := sin(k * TAU * 1.35)
						var double_hit := smoothstep(0.62, 0.86, k)
						_leg("R", -0.7 + 1.65 * maxf(0.0, double_phase) + 1.1 * double_hit, 0.72, 0.12)
						_leg("L", -0.55 + 1.65 * maxf(0.0, -double_phase) + 0.9 * double_hit, 0.8, -0.12)
						_torso(-0.72, 0.0, 0.16 * double_phase)
						_arm("L", 0.3, 1.25, 0.5)
						_arm("R", -0.3, 1.25, 0.5)
					"volley":
						var volley_load := smoothstep(0.12, 0.38, k)
						var volley_hit := smoothstep(0.48, 0.72, k)
						_leg("R", lerpf(-0.95, 1.9, volley_hit), lerpf(1.6, 0.18, volley_hit), 0.08)
						_leg("L", 0.38 + 0.35 * volley_load, 0.58, -0.08)
						_torso(0.18 + 0.22 * volley_load, -0.08)
						_arm("L", 0.35, 1.05, 0.5)
						_arm("R", -0.25, 0.95, 0.5)
					"header":
						var header_hit := smoothstep(0.48, 0.76, k)
						_torso(-0.28 + 0.92 * header_hit, 0.0, 0.0)
						_arm("L", 0.25, 1.2, 0.45)
						_arm("R", -0.25, 1.2, 0.45)
						_leg("L", 0.2 + 0.25 * header_hit, 0.48, 0.08)
						_leg("R", -0.18, 0.58, -0.08)
					"self_lift_bicycle":
						var lift_phase := smoothstep(0.0, 0.28, k)
						var aerial_phase := smoothstep(0.24, 0.42, k)
						var bicycle_hit := smoothstep(0.62, 0.84, k)
						var scissor := sin(maxf(0.0, k - 0.28) * PI * 2.1)
						_leg("R", lerpf(-0.15, -1.25, lift_phase) * (1.0 - aerial_phase) + (1.0 - 1.5 * bicycle_hit) * aerial_phase, 0.45 + 1.15 * lift_phase * (1.0 - aerial_phase) + 0.35 * aerial_phase, 0.08, -0.12)
						_leg("L", 0.12 + 0.72 * aerial_phase - 0.8 * bicycle_hit - 0.35 * scissor, 0.5 + 0.6 * aerial_phase, -0.08, 0.12)
						_torso(0.18 - 0.88 * aerial_phase + 0.18 * bicycle_hit, 0.0, 0.12 * scissor)
						_arm("L", 0.25, 1.2, 0.5)
						_arm("R", -0.25, 1.2, 0.5)
			else:
				var leg := "L" if _kick_left else "R"
				var support := "R" if _kick_left else "L"
				# Approach/plant, backswing, whip-like downswing, impact and follow-through.
				var backswing := smoothstep(0.08, 0.34, k) * (1.0 - smoothstep(0.43, 0.58, k))
				var strike := smoothstep(0.38, 0.76, k) * (1.0 - smoothstep(0.78, 1.0, k))
				var follow := smoothstep(0.68, 1.0, k)
				var kick_hip := lerpf(-0.12, -1.0 - power * 0.28, backswing) + strike * (1.55 + power * 0.45)
				var kick_knee := lerpf(0.32, 1.75, backswing) * (1.0 - strike) + 0.18 * strike + 0.42 * follow
				_leg(leg, kick_hip, kick_knee, 0.04, -0.28 * strike, -0.2 * strike)
				_leg(support, 0.18 + 0.12 * backswing, 0.32 + 0.42 * strike, 0.06)
				_torso(0.12 + 0.38 * strike, lerpf(0.18, -0.48, strike), 0.10 * strike)
				_arm("L", lerpf(0.25, -0.55, strike), 1.0, 0.35)
				_arm("R", lerpf(-0.2, 0.78, strike), 0.95, 0.42)
		"skill":
			blend = 24.0
			var kind: String = extra.get("kind", "stepover")
			var k: float = st / maxf(0.01, extra.get("dur", 0.6))
			match kind:
				"stepover":
					var a := sin(k * TAU * 1.5)
					var r := maxf(a, 0.0)
					var l := maxf(-a, 0.0)
					_leg("R", 0.75 * r + 0.15, 0.7 * r + 0.4, 0.45 * sin(k * TAU * 3.0) * r + 0.1, -0.6 * r)
					_leg("L", 0.75 * l + 0.15, 0.7 * l + 0.4, 0.45 * sin(k * TAU * 3.0) * l + 0.1, -0.6 * l)
					_torso(0.3, a * 0.35, -a * 0.25)
					_arm("L", 0.1, 0.8, 0.6)
					_arm("R", 0.1, 0.8, 0.6)
				"roulette":
					_leg("R", 0.55 * sin(k * PI), 0.9, 0.15)
					_leg("L", -0.2 * sin(k * PI), 0.5, 0.1)
					_torso(0.2)
					_arm("L", 0.0, 1.0, 0.5)
					_arm("R", 0.0, 1.0, 0.5)
				"elastico":
					var s := -1.0 if k < 0.45 else 1.0
					_leg("R", 0.5, 0.35, 0.5 if s < 0 else -0.35, -0.5 * s)
					_leg("L", 0.0, 0.6, 0.18)
					_torso(0.25, 0.0, 0.35 * s)
					_arm("L", 0.2, 0.9, 0.4)
					_arm("R", -0.2, 0.9, 0.4)
				"rainbow":
					if k < 0.6:
						_leg("R", -0.5, 2.2, 0.0, 0.0, 0.5)
						_leg("L", 0.35, 0.3)
						_torso(0.45)
					_arm("L", -0.3, 0.9, 0.5)
					_arm("R", -0.3, 0.9, 0.5)
				"body_feint":
					var side := -1.0 if k < 0.48 else 1.0
					var fake := sin(k * PI)
					_leg("R", 0.28 + 0.48 * fake, 0.62, -0.32 * side)
					_leg("L", -0.12, 0.42, 0.12 * side)
					_torso(0.28 * fake, 0.12, 0.38 * side * fake)
					_arm("L", 0.12, 0.95, 0.45)
					_arm("R", -0.12, 0.95, 0.45)
				"dragback":
					var pull := smoothstep(0.0, 0.42, k) * (1.0 - smoothstep(0.55, 1.0, k))
					_leg("R", lerpf(0.25, -0.78, pull), lerpf(0.42, 1.42, pull), 0.12, 0.65 * pull)
					_leg("L", 0.12, 0.55, 0.10)
					_torso(0.36, -0.24 * pull)
					_arm("L", 0.35, 0.85, 0.55)
					_arm("R", -0.35, 0.85, 0.55)
				"nutmeg":
					var poke := smoothstep(0.12, 0.52, k) * (1.0 - smoothstep(0.58, 0.92, k))
					_leg("R", 0.35 + 0.82 * poke, 0.28 + 0.2 * (1.0 - poke), 0.08)
					_leg("L", -0.18, 0.72, 0.20)
					_torso(0.18, 0.22 * poke)
					_arm("L", 0.15, 1.05, 0.5)
					_arm("R", -0.15, 1.05, 0.5)
				"heel_flick":
					var flick := smoothstep(0.18, 0.48, k) * (1.0 - smoothstep(0.56, 0.88, k))
					_leg("R", lerpf(-0.18, -1.0, flick), lerpf(0.45, 1.8, flick), 0.0, 0.25, 0.72 * flick)
					_leg("L", 0.2, 0.48, 0.08)
					_torso(0.38, -0.1)
					_arm("L", 0.25, 0.9, 0.45)
					_arm("R", -0.25, 0.9, 0.45)
				"sombrero":
					var lift := smoothstep(0.08, 0.42, k) * (1.0 - smoothstep(0.62, 0.95, k))
					_leg("R", lerpf(0.1, -0.95, lift), lerpf(0.5, 1.85, lift), 0.08, 0.0, 0.72 * lift)
					_leg("L", -0.12, 0.58, 0.1)
					_torso(0.34 + 0.12 * lift, -0.08)
					_arm("L", -0.35, 1.1, 0.45)
					_arm("R", -0.45, 1.1, 0.45)
				"hocus_pocus":
					var phase_h := sin(k * TAU)
					_leg("R", 0.38 + 0.42 * phase_h, 0.72, 0.22 * phase_h, -0.48 * phase_h)
					_leg("L", 0.18 - 0.28 * phase_h, 0.62, -0.18 * phase_h)
					_torso(0.26, 0.18, 0.42 * phase_h)
					_arm("L", 0.2, 1.0, 0.45)
					_arm("R", -0.2, 1.0, 0.45)
				"air_elastico":
					var air := sin(k * TAU)
					_leg("R", 0.52 + 0.35 * air, 0.85, 0.2, -0.65 * air)
					_leg("L", 0.12, 0.52, 0.1)
					_torso(0.22, 0.0, 0.2 * air)
					_arm("L", 0.15, 0.95, 0.5)
					_arm("R", -0.15, 0.95, 0.5)
				"triple_elastico":
					var triple := sin(k * TAU * 1.5)
					_leg("R", 0.48 + 0.34 * triple, 0.75, 0.16, -0.55 * triple)
					_leg("L", 0.18 - 0.2 * triple, 0.62, 0.1)
					_torso(0.24, 0.0, 0.25 * triple)
					_arm("L", 0.25, 1.0, 0.45)
					_arm("R", -0.25, 1.0, 0.45)
				"around_world":
					var orbit := k * TAU
					_leg("R", 0.5 + 0.35 * sin(orbit), 0.95, 0.25 * cos(orbit), -0.45 * cos(orbit))
					_leg("L", 0.12, 0.58, 0.08)
					_torso(0.16, 0.0, 0.12 * cos(orbit))
					_arm("L", 0.1, 1.05, 0.55)
					_arm("R", -0.1, 1.05, 0.55)
				"seal_dribble":
					var balance := sin(k * TAU * 1.5)
					_leg("R", 0.25 + 0.18 * balance, 0.62, 0.12)
					_leg("L", 0.2 - 0.15 * balance, 0.58, -0.08)
					_torso(-0.12, 0.0, 0.08 * balance)
					_arm("L", 0.65, 0.75, 0.45)
					_arm("R", 0.65, 0.75, 0.45)
				"neymar_chop":
					var chop := smoothstep(0.12, 0.65, k)
					_leg("R", lerpf(0.55, -0.28, chop), lerpf(0.45, 1.05, chop), 0.22, 0.45 * chop)
					_leg("L", 0.18, 0.62, 0.08)
					_torso(0.28, -0.12, 0.28 * (1.0 - chop))
					_arm("L", 0.2, 0.95, 0.45)
					_arm("R", -0.2, 0.95, 0.45)
		"trap":
			blend = 28.0
			var ball_h: float = extra.get("height", 0.12)
			if ball_h > 1.0:  # chest
				_torso(-0.3)
				_arm("L", -0.2, 0.9, 0.7)
				_arm("R", -0.2, 0.9, 0.7)
				_leg("L", 0.2, 0.45, 0.12)
				_leg("R", -0.05, 0.3, 0.12)
			elif ball_h > 0.4:  # thigh
				_leg("R", 1.25, 1.5, 0.05)
				_leg("L", 0.05, 0.2, 0.08)
				_torso(-0.05)
				_arm("L", 0.2, 0.8, 0.5)
				_arm("R", -0.2, 0.8, 0.5)
			else:  # inside of the foot
				_leg("R", 0.4, 0.45, 0.22, -0.9)
				_leg("L", 0.15, 0.5, 0.08)
				_torso(0.18, -0.15)
				_arm("L", 0.25, 0.5, 0.6)
				_arm("R", -0.25, 0.5, 0.6)
		"header":
			blend = 24.0
			grounded = false
			var air := sin(clampf(st / 0.55, 0.0, 1.0) * PI)
			hip_offset.y = 0.42 * air
			var nod := clampf((st - 0.18) / 0.12, 0.0, 1.0)
			_torso(lerpf(-0.35, 0.5, nod))
			_leg("L", -0.1 * air, 1.1 * air, 0.1)
			_leg("R", -0.35 * air, 1.5 * air, 0.1)
			_arm("L", 0.4, 1.0, 0.6)
			_arm("R", -0.2, 1.0, 0.6)
		"tackle":
			blend = 22.0
			_leg("R", 1.05, 0.2, 0.05, -0.3)
			_leg("L", -0.35, 0.95, 0.15)
			_torso(0.35, -0.2)
			_arm("L", 0.4, 0.8, 0.4)
			_arm("R", -0.6, 0.6, 0.4)
		"slide":
			blend = 24.0
			grounded = false
			var dur: float = maxf(0.01, extra.get("dur", 1.0))
			var k := clampf(st / dur, 0.0, 1.0)
			# Drop the hips first, extend the tackling leg through contact,
			# then draw the legs back and brace to get up.
			var extend := smoothstep(0.08, 0.32, k) * (1.0 - smoothstep(0.68, 0.94, k))
			var recover := smoothstep(0.72, 1.0, k)
			body_rot.x = lerpf(-0.72, -1.18, extend) * (1.0 - recover * 0.72)
			body_rot.z = sin(k * PI) * 0.16
			hip_offset.y = lerpf(-0.38, -0.78, extend) * (1.0 - recover * 0.65)
			_leg("R", lerpf(0.25, 1.18, extend), lerpf(0.72, 0.08, extend), 0.04, -0.22 * extend)
			_leg("L", lerpf(-0.12, -0.38, extend), lerpf(1.05, 1.72, extend), 0.42 * extend)
			_torso(lerpf(0.25, 0.62, extend), -0.12, 0.08 * sin(k * PI))
			_arm("L", lerpf(0.15, -0.85, extend), 0.95, 0.28)
			_arm("R", lerpf(-0.10, 0.55, extend), 1.05, 0.42)
			if recover > 0.0:
				_torso(lerpf(0.62, 0.18, recover))
				_arm("L", lerpf(-0.85, 0.1, recover), 0.7, 0.4)
				_arm("R", lerpf(0.55, -0.1, recover), 0.7, 0.4)
		"stumble":
			var k2 := sin(clampf(st / 0.8, 0.0, 1.0) * PI)
			_torso(0.75 * k2, 0.3 * k2, 0.3 * k2)
			_arm("L", 1.1 * k2, 0.9, 0.3)
			_arm("R", -0.4, 1.2, 0.3)
			_leg("L", 0.8 * k2, 1.2 * k2, 0.2)
			_leg("R", -0.3 * k2, 0.6, 0.2)
		"dive":
			blend = 20.0
			grounded = false
			var dir: float = extra.get("dir", 1.0)
			var k3 := clampf(st / 0.35, 0.0, 1.0)
			var back := clampf((st - 0.8) / 0.35, 0.0, 1.0)
			body_rot.z = -dir * 1.35 * k3 * (1.0 - back)
			var height: float = extra.get("height", 0.8)
			hip_offset.y = (clampf(height - 0.7, -0.6, 0.8) * sin(k3 * PI * 0.5)) * (1.0 - back)
			_arm("L", 2.9, 0.25, 0.1)
			_arm("R", 2.9, 0.25, 0.1)
			_leg("L", 0.15, 0.5, 0.2)
			_leg("R", -0.1, 0.25, 0.1)
			_torso(0.0)
		"ready_keeper":
			_leg("L", 0.35, 0.65, 0.3)
			_leg("R", 0.35, 0.65, 0.3)
			_torso(0.3)
			_arm("L", 0.5, 0.75, 0.7)
			_arm("R", 0.5, 0.75, 0.7)
		"celebrate":
			var c := sin(st * 7.0)
			_arm("L", 2.6 + c * 0.25, 0.45, 0.35)
			_arm("R", 2.6 - c * 0.25, 0.45, 0.35)
			_torso(-0.18)
		"charge":
			_torso(0.35)
			_leg("L", 0.4, 0.85, 0.35)
			_leg("R", -0.15, 0.7, 0.35)
			_arm("L", -0.5, 0.85, 0.9)
			_arm("R", -0.5, 0.85, 0.9)

	var walking := state == "move" and speed > 0.6
	if walking:
		hip_offset.y = -_gait(speed, extra.get("move_dir", Vector2(0, 1)))
		grounded = false
		if extra.get("has_ball", false):
			# Close-control touches: short alternating ankle/knee actions keep the ball near the stride.
			var touch := fposmod(phase / TAU, 1.0)
			var pulse := maxf(0.0, sin(touch * TAU * 2.0))
			_torso(0.14 + 0.08 * pulse, -0.06)
			if touch < 0.5:
				_leg("R", 0.12 + pulse * 0.22, 0.22 + pulse * 0.28, 0.04)
			else:
				_leg("L", 0.12 + pulse * 0.22, 0.22 + pulse * 0.28, 0.04)
	var w := 1.0 - exp(-blend * delta)
	for b in BONES:
		# legs must not lag behind the gait, otherwise the feet skate
		var leg: bool = b.begins_with("thigh") or b.begins_with("shin") or b.begins_with("foot")
		var wb := 1.0 if walking and leg and st > 0.15 else w
		_cur[b] = (_cur[b] as Quaternion).slerp(_tgt.get(b, Quaternion.IDENTITY), wb)
		skel.set_bone_pose_rotation(_id[b], _cur[b])
	var hips_id: int = _id["hips"]
	skel.set_bone_pose_position(hips_id, _hip_rest)
	if grounded:  # keep the lowest ankle on the floor
		var low := minf(skel.get_bone_global_pose(_id["foot_L"]).origin.y,
				skel.get_bone_global_pose(_id["foot_R"]).origin.y)
		hip_offset.y += _foot_rest - low
	skel.set_bone_pose_position(hips_id, _hip_rest + hip_offset)
	body.rotation.x = lerp_angle(body.rotation.x, body_rot.x, w)
	body.rotation.z = lerp_angle(body.rotation.z, body_rot.z, w)
