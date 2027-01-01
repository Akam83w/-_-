class_name Pitch
extends Node3D
## Builds a complete street venue: ground, walls, fences, goals, floodlights and city.

var v: Dictionary
var rng := RandomNumberGenerator.new()


func setup(venue_index: int) -> void:
	v = G.VENUES[venue_index]
	rng.seed = 100 + venue_index
	_environment()
	_ground()
	_walls()
	for s in [-1.0, 1.0]:
		_goal(s)
	_lights()
	_city(venue_index)
	_props()


func _mat(colour: Color, rough := 0.7, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = glow
	return m


func _shader(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _cyl(radius: float, height: float, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 10
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	add_child(mi)
	return mi


func _quad(size: Vector2, pos: Vector3, yaw: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _reference_panel(path: String, size: Vector2, pos: Vector3) -> void:
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.roughness = 0.42
	mat.metallic = 0.08
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission = Color(0.78, 0.86, 1.0)
	mat.emission_energy_multiplier = 0.24
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_quad(size, pos, 0.0, mat)


func _environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	var sc: Color = v["sky"]
	sm.sky_top_color = sc * 0.5
	sm.sky_horizon_color = sc.lerp(v["accent"], 0.12)
	sm.ground_horizon_color = sm.sky_horizon_color
	sm.ground_bottom_color = sc * 0.3
	sm.sun_angle_max = 25.0
	sm.sun_curve = 0.18
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = v["lamp"].lerp(Color(0.48, 0.54, 0.72), 0.35)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.18
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.08
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.04
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	env.fog_enabled = true
	env.fog_light_color = sm.sky_horizon_color
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _ground() -> void:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(110, 90)
	mi.mesh = plane
	mi.material_override = _shader("res://shaders/ground.gdshader", {
		"base": v["ground"], "paint": v["paint"], "line_col": v["line"], "wet": v["wet"]})
	add_child(mi)


func _walls() -> void:
	var hl := G.HALF_L
	var hw := G.HALF_W
	var wall := _shader("res://shaders/wall.gdshader", {"brick": v["wall"], "accent": v["accent"]})
	var cap := _mat(Color(0.25, 0.26, 0.28), 0.8)
	var steel := _mat(Color(0.2, 0.22, 0.25), 0.35, 0.8)
	var fence := _shader("res://shaders/fence.gdshader", {"opacity": 0.5})
	var near_fence := _shader("res://shaders/fence.gdshader", {"opacity": 0.22})
	var strip := _mat(v["accent"], 0.5, 0.0, 1.6)
	# side walls
	for s in [-1.0, 1.0]:
		var h := 1.5 if s < 0 else 0.9
		_box(Vector3(hl * 2 + 0.8, h, 0.4), Vector3(0, h * 0.5, s * (hw + 0.2)), wall)
		_box(Vector3(hl * 2 + 0.9, 0.08, 0.5), Vector3(0, h + 0.04, s * (hw + 0.2)), cap)
		_box(Vector3(hl * 2, 0.04, 0.03), Vector3(0, h - 0.12, s * (hw - 0.02)), strip, false)
		_quad(Vector2(hl * 2 + 0.8, 4.6 - h), Vector3(0, h + (4.6 - h) * 0.5, s * (hw + 0.2)), 0.0, fence if s < 0 else near_fence)
		for i in 11:
			var x := -hl + i * hl / 5.0
			_cyl(0.045 if s < 0 else 0.018, 4.6, Vector3(x, 2.3, s * (hw + 0.25)), steel)  # thin near side: camera
		_cyl(0.035, hl * 2 + 0.8, Vector3(0, 4.6, s * (hw + 0.25)), steel, Vector3(0, 0, PI / 2))
	# end walls, split around the goal mouth
	var seg := hw - G.GOAL_HALF
	for s in [-1.0, 1.0]:
		var h := 1.5 if s > 0 else 0.9
		for z in [-1.0, 1.0]:
			var cz: float = z * (G.GOAL_HALF + seg * 0.5)
			_box(Vector3(0.4, h, seg), Vector3(s * (hl + 0.2), h * 0.5, cz), wall)
			_box(Vector3(0.5, 0.08, seg), Vector3(s * (hl + 0.2), h + 0.04, cz), cap)
			_box(Vector3(0.03, 0.04, seg), Vector3(s * (hl - 0.02), h - 0.12, cz), strip, false)
			_quad(Vector2(seg, 4.6 - h), Vector3(s * (hl + 0.2), h + (4.6 - h) * 0.5, cz), PI / 2, fence if s > 0 else near_fence)
			for i in 4:
				_cyl(0.045, 4.6, Vector3(s * (hl + 0.25), 2.3, z * (G.GOAL_HALF + seg * i / 3.0)), steel)
		_quad(Vector2(G.GOAL_HALF * 2, 4.6 - G.GOAL_H), Vector3(s * (hl + 0.2), (4.6 + G.GOAL_H) * 0.5, 0), PI / 2, fence if s > 0 else near_fence)


func _goal(s: float) -> void:
	var white := _mat(Color(0.9, 0.92, 0.95), 0.3, 0.2, 0.08)
	var x := s * G.HALF_L
	var g := G.GOAL_HALF
	for z in [-g, g]:
		_cyl(0.07, G.GOAL_H, Vector3(x, G.GOAL_H * 0.5, z), white)
		_cyl(0.04, 1.3, Vector3(x + s * 0.65, G.GOAL_H, z), white, Vector3(0, 0, PI / 2))
	_cyl(0.07, g * 2 + 0.14, Vector3(x, G.GOAL_H, 0), white, Vector3(PI / 2, 0, 0))
	var net := _shader("res://shaders/fence.gdshader", {"opacity": 0.6, "cell": 0.14, "wire": Color(0.8, 0.82, 0.85)})
	_quad(Vector2(g * 2, G.GOAL_H), Vector3(x + s * 1.3, G.GOAL_H * 0.5, 0), PI / 2, net)
	for z in [-g, g]:
		_quad(Vector2(1.3, G.GOAL_H), Vector3(x + s * 0.65, G.GOAL_H * 0.5, z), 0.0, net)


func _lights() -> void:
	var lamp: Color = v["lamp"]
	var key := DirectionalLight3D.new()
	key.light_color = lamp
	key.light_energy = 1.18
	key.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-38), 0)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 55.0
	key.shadow_blur = 1.5
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_color = v["accent"]
	fill.light_energy = 0.38
	fill.rotation = Vector3(deg_to_rad(-25), deg_to_rad(140), 0)
	add_child(fill)
	var pole := _mat(Color(0.12, 0.13, 0.15), 0.4, 0.7)
	var bulb := _mat(lamp, 0.3, 0.0, 4.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var base := Vector3(sx * (G.HALF_L - 3.0), 0, sz * (G.HALF_W + 1.4))
			_cyl(0.1, 8.0, base + Vector3(0, 4.0, 0), pole)
			_box(Vector3(1.3, 0.35, 0.25), base + Vector3(0, 8.1, 0), pole)
			for i in 3:
				_box(Vector3(0.34, 0.26, 0.05), base + Vector3(-0.42 + i * 0.42, 8.1, -sz * 0.16), bulb, false)
			var o := OmniLight3D.new()
			o.position = base + Vector3(0, 6.5, -sz * 3.0)
			o.light_color = lamp
			o.light_energy = 2.4
			o.omni_range = 19.0
			o.omni_attenuation = 0.9
			add_child(o)


func _city(venue_index: int) -> void:
	for i in 46:
		var ang := TAU * i / 46.0 + rng.randf_range(-0.05, 0.05)
		var dist := Vector2(cos(ang) * 38.0, sin(ang) * 31.0) * rng.randf_range(1.0, 1.3)
		var h := rng.randf_range(5.0, 17.0)
		var base_y := 0.0
		if venue_index == 1:
			h = rng.randf_range(4.0, 9.0)
		if venue_index == 2:  # rooftop: towers start below the deck
			base_y = -14.0
			h = rng.randf_range(12.0, 34.0)
		var tint := Color(0.03, 0.035, 0.05)
		if venue_index == 1:
			tint = Color(0.14, 0.10, 0.065)
		var m := _shader("res://shaders/building.gdshader", {"body_col": tint, "seed_v": float(i) * 3.1})
		_box(Vector3(rng.randf_range(4, 8), h, rng.randf_range(4, 8)), Vector3(dist.x, base_y + h * 0.5, dist.y), m, false)
		if venue_index == 1 and i % 5 == 0:  # domes over the old quarter
			var d := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 2.0
			s.height = 2.4
			s.is_hemisphere = true
			d.mesh = s
			d.material_override = _mat(Color(0.05, 0.20, 0.22), 0.35, 0.5)
			d.position = Vector3(dist.x * 0.92, h, dist.y * 0.92)
			add_child(d)


func _props() -> void:
	# strings of bulbs, benches, barrels and containers around the cage
	var bulb := _mat(Color(1.0, 0.75, 0.4), 0.5, 0.0, 3.0)
	var wire := _mat(Color(0.02, 0.02, 0.02))
	var board := _mat(v["accent"], 0.36, 0.12, 1.25)
	_reference_panel("res://assets/players/1798776534929.jpg", Vector2(7.2, 4.0),
			Vector3(-9.8, 3.8, -G.HALF_W - 0.48))
	_reference_panel("res://assets/players/1798776536241.jpg", Vector2(7.2, 4.0),
			Vector3(9.8, 3.8, -G.HALF_W - 0.48))
	for i in 3:
		var x := -13.0 + i * 13.0
		_box(Vector3(9.8, 1.15, 0.12), Vector3(x, 2.05, -G.HALF_W - 0.45), board)
		_box(Vector3(10.2, 0.12, 0.16), Vector3(x, 1.38, -G.HALF_W - 0.48), wire)
		_box(Vector3(10.2, 0.12, 0.16), Vector3(x, 2.72, -G.HALF_W - 0.48), wire)
	for x in [-10.0, 10.0]:
		for i in 25:
			var t := i / 24.0
			var z := lerpf(-G.HALF_W - 0.3, G.HALF_W + 0.3, t)
			var y := 10.4 - sin(t * PI) * 1.0
			var m := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.055
			s.height = 0.11
			s.radial_segments = 6
			s.rings = 3
			m.mesh = s
			m.material_override = bulb
			m.position = Vector3(x, y, z)
			add_child(m)
		for z in [-1.0, 1.0]:
			_cyl(0.04, 10.4, Vector3(x, 5.2, z * (G.HALF_W + 0.35)), wire)
	var colours := [Color(0.35, 0.08, 0.05), Color(0.05, 0.16, 0.25), Color(0.28, 0.2, 0.04)]
	for i in 6:
		var pos := Vector3(-17.0 + i * 6.8, 1.2, -G.HALF_W - 3.6 - rng.randf() * 1.5)
		var c := _box(Vector3(5.2, 2.4, 2.2), pos, _mat(colours[i % 3], 0.6, 0.35))
		c.rotation.y = rng.randf_range(-0.08, 0.08)
		for k in 14:
			_box(Vector3(0.07, 2.25, 0.06), pos + Vector3(-2.35 + k * 0.36, 0, 1.13), _mat(colours[i % 3] * 0.7, 0.6, 0.35), false)
	for i in 10:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * (G.HALF_L + rng.randf_range(1.6, 3.0)), 0.5, rng.randf_range(4.0, 11.0) * (1 if i < 5 else -1))
		_cyl(0.38, 1.0, p, _mat(colours[rng.randi() % 3], 0.5, 0.5))
	# spectators as dim silhouettes behind the far fence
	var crowd := _mat(Color(0.035, 0.04, 0.055), 1.0)
	for i in 38:
		var p := Vector3(rng.randf_range(-19, 19), 0.0, -G.HALF_W - rng.randf_range(0.9, 1.9))
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.24
		cap.height = 1.45
		body.mesh = cap
		body.material_override = crowd
		body.position = p + Vector3(0, 0.75, 0)
		add_child(body)
		var head := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.14
		s.height = 0.3
		head.mesh = s
		head.material_override = crowd
		head.position = p + Vector3(0, 1.62, 0)
		add_child(head)
