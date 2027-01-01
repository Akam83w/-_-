shader_type spatial;
// City backdrop blocks with randomly lit windows.
uniform vec3 body_col : source_color = vec3(0.03, 0.035, 0.05);
uniform float seed_v = 0.0;
varying vec3 wp;
varying vec3 wn;
float hash(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec2 uv = vec2(abs(wn.x) > 0.5 ? wp.z : wp.x, wp.y);
	vec2 g = uv / vec2(0.85, 1.15);
	vec2 f = fract(g);
	float win = step(0.18, f.x) * step(f.x, 0.82) * step(0.22, f.y) * step(f.y, 0.82) * (1.0 - step(0.5, abs(wn.y)));
	float h = hash(floor(g) + seed_v);
	float lit = step(0.74, h);
	vec3 warm = mix(vec3(1.0, 0.72, 0.38), vec3(0.55, 0.75, 1.0), step(0.92, h));
	ALBEDO = mix(body_col, vec3(0.01), win);
	EMISSION = warm * win * lit * (0.25 + 0.5 * hash(floor(g) * 1.7));
	ROUGHNESS = 0.8;
}
