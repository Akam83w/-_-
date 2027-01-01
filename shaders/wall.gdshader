shader_type spatial;
// Brick / block wall with grime and abstract street paint.
uniform vec3 brick : source_color;
uniform vec3 accent : source_color;
varying vec3 wp;
varying vec3 wn;
float hash(vec2 v) { return fract(sin(dot(v, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 v) {
	vec2 i = floor(v); vec2 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec2 uv = vec2(abs(wn.x) > 0.5 ? wp.z : wp.x, wp.y);
	vec2 g = uv / vec2(0.46, 0.17);
	g.x += step(1.0, mod(g.y, 2.0)) * 0.5;
	vec2 f = fract(g);
	float mortar = 1.0 - step(0.05, f.x) * step(0.11, f.y);
	vec3 c = brick * (0.65 + 0.7 * hash(floor(g)));
	c = mix(c, brick * 0.4 + vec3(0.05), mortar);
	c *= 0.6 + 0.6 * noise(uv * 0.7) + 0.1 * noise(uv * 20.0);
	float tag = noise(uv * vec2(0.55, 1.4) + 3.0) + 0.35 * noise(uv * 3.0);
	float sel = smoothstep(0.86, 0.9, tag) * step(uv.y, 1.25) * step(0.18, uv.y);
	vec3 col = mix(accent, vec3(0.95, 0.75, 0.1), step(0.5, noise(uv * 0.25)));
	c = mix(c, col * 0.55, sel * 0.75);
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.5, uv.y));
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
