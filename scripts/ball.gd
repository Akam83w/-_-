class_name Ball
extends Node3D
## Lightweight custom ball physics: gravity, bounce, rolling friction, walls, posts and goals.

signal scored(goal_side: float)

const R := 0.12
const PREDICT_STEP := 0.05
var vel := Vector3.ZERO
var frozen := false
var mesh: MeshInstance3D
var trail: CPUParticles3D


func _ready() -> void:
	mesh = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = R
	s.height = R * 2
	mesh.mesh = s
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
varying vec3 n;
void vertex() { n = normalize(VERTEX); }
void fragment() {
	vec3 k[6] = { vec3(1,0,0), vec3(-1,0,0), vec3(0,1,0), vec3(0,-1,0), vec3(0,0,1), vec3(0,0,-1) };
	float d = 0.0;
	for (int i = 0; i < 6; i++) { d = max(d, dot(n, k[i])); }
	ALBEDO = mix(vec3(0.9), vec3(0.03), step(0.9, d));
	ALBEDO = mix(ALBEDO, vec3(1.0, 0.45, 0.02), step(0.975, d));
	ROUGHNESS = 0.35;
	EMISSION = ALBEDO * 0.12;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	mesh.material_override = m
	add_child(mesh)
	trail = CPUParticles3D.new()
	trail.emitting = false
	trail.amount = 90
	trail.lifetime = 0.5
	trail.local_coords = false
	trail.spread = 180.0
	trail.gravity = Vector3(0, 1.5, 0)
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 1.2
	var pm := SphereMesh.new()
	pm.radius = 0.09
	pm.height = 0.18
	pm.radial_segments = 6
	pm.rings = 3
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.albedo_color = Color(1.0, 0.55, 0.08, 0.7)
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.material = tm
	trail.mesh = pm
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1.0))
	curve.add_point(Vector2(1, 0.0))
	trail.scale_amount_curve = curve
	add_child(trail)
	position = Vector3(0, R, 0)


func roll_visual(delta: float) -> void:
	var flat := Vector3(vel.x, 0, vel.z)
	if flat.length() > 0.05:
		var axis := Vector3.UP.cross(flat).normalized()
		mesh.rotate(axis, flat.length() * delta / R)


func step(delta: float) -> void:
	if frozen:
		return
	var old := position
	var airborne := position.y > R + 0.02 or absf(vel.y) > 0.6
	if airborne:
		vel.y -= 9.81 * delta
		vel -= vel * 0.06 * delta
	else:
		var flat := Vector2(vel.x, vel.z)
		var sp := flat.length()
		if sp > 0.0:
			flat *= maxf(0.0, sp - (2.4 + sp * 0.08) * delta) / sp
			vel.x = flat.x
			vel.z = flat.y
	position += vel * delta
	if position.y < R:
		position.y = R
		if vel.y < -1.4:
			vel.y = -vel.y * 0.62
			vel.x *= 0.86
			vel.z *= 0.86
		else:
			vel.y = 0.0
	roll_visual(delta)
	_posts()
	var hl := G.HALF_L
	var hw := G.HALF_W
	if absf(position.z) > hw - R:
		position.z = signf(position.z) * (hw - R)
		_bounce_sound(absf(vel.z))
		vel.z = -vel.z * 0.72
	if absf(position.x) > hl - R:
		var in_mouth := absf(position.z) < G.GOAL_HALF and position.y < G.GOAL_H
		if in_mouth or absf(old.x) > hl:
			if absf(old.x) <= hl and absf(position.x) > hl:
				scored.emit(signf(position.x))
			if absf(position.x) > hl + 1.15:  # net
				position.x = signf(position.x) * (hl + 1.15)
				vel *= 0.15
			if absf(old.x) > hl:
				position.z = clampf(position.z, -G.GOAL_HALF + R, G.GOAL_HALF - R)
		else:
			position.x = signf(position.x) * (hl - R)
			_bounce_sound(absf(vel.x))
			vel.x = -vel.x * 0.72


## Where the ball will be over the next seconds (gravity, bounces, friction, walls).
func predict(seconds: float) -> Array:
	var out: Array = []
	var p := position
	var v := vel
	var dt := PREDICT_STEP
	for i in int(seconds / dt):
		if p.y > R + 0.02 or absf(v.y) > 0.6:
			v.y -= 9.81 * dt
			v -= v * 0.06 * dt
		else:
			var flat := Vector2(v.x, v.z)
			var sp := flat.length()
			if sp > 0.0:
				flat *= maxf(0.0, sp - (2.4 + sp * 0.08) * dt) / sp
				v.x = flat.x
				v.z = flat.y
		p += v * dt
		if p.y < R:
			p.y = R
			if v.y < -1.4:
				v = Vector3(v.x * 0.86, -v.y * 0.62, v.z * 0.86)
			else:
				v.y = 0.0
		if absf(p.z) > G.HALF_W - R:
			p.z = signf(p.z) * (G.HALF_W - R)
			v.z = -v.z * 0.72
		if absf(p.x) > G.HALF_L - R:
			p.x = signf(p.x) * (G.HALF_L - R)
			v.x = -v.x * 0.72
		out.append(p)
	return out


func _posts() -> void:
	for sx in [-1.0, 1.0]:
		var x: float = sx * G.HALF_L
		if absf(position.x - x) > 0.4:
			continue
		for z in [-G.GOAL_HALF, G.GOAL_HALF]:
			var d := Vector2(position.x - x, position.z - z)
			if position.y < G.GOAL_H and d.length() < R + 0.07 and d.length() > 0.001:
				var n := d.normalized()
				var v2 := Vector2(vel.x, vel.z).bounce(n) * 0.75
				vel.x = v2.x
				vel.z = v2.y
				position.x = x + n.x * (R + 0.075)
				position.z = z + n.y * (R + 0.075)
				_bounce_sound(12.0)
		var c := Vector2(position.x - x, position.y - G.GOAL_H)
		if absf(position.z) < G.GOAL_HALF and c.length() < R + 0.07 and c.length() > 0.001:
			var nc := c.normalized()
			var vc := Vector2(vel.x, vel.y).bounce(nc) * 0.75
			vel.x = vc.x
			vel.y = vc.y
			position.x = x + nc.x * (R + 0.075)
			position.y = G.GOAL_H + nc.y * (R + 0.075)
			_bounce_sound(12.0)


func _bounce_sound(speed: float) -> void:
	if speed > 4.0:
		G.play("wall", linear_to_db(clampf(speed / 22.0, 0.1, 1.0)))
