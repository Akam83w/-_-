shader_type spatial;
// Worn street surface with painted markings, computed in metres (no textures needed).
uniform vec3 base : source_color;
uniform vec3 paint : source_color;
uniform vec3 line_col : source_color;
uniform float wet = 0.3;
uniform vec2 half_size = vec2(20.0, 13.0);
varying vec2 p;

float hash(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 v) {
	vec2 i = floor(v); vec2 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 v) { return noise(v) * 0.55 + noise(v * 2.7) * 0.3 + noise(v * 7.1) * 0.15; }
float stroke(float d, float w) { return 1.0 - smoothstep(w, w + 0.035, abs(d)); }

void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

void fragment() {
	vec2 a = abs(p);
	float wear = fbm(p * 0.45);
	float grain = noise(p * 38.0);
	vec3 c = base * (0.75 + 0.5 * wear) * (0.88 + 0.24 * grain);
	float scuff = smoothstep(0.58, 0.82, noise(p * vec2(1.8, 7.0) + 14.0));
	c *= 1.0 - scuff * 0.22;
	float crack_a = smoothstep(0.075, 0.085, abs(sin(p.x * 1.7 + noise(p * 0.8) * 2.0)));
	float crack_b = smoothstep(0.065, 0.075, abs(cos(p.y * 2.1 + noise(p * 0.6) * 3.0)));
	float crack = (1.0 - crack_a) * (1.0 - crack_b) * smoothstep(0.68, 0.76, noise(p * 0.22));
	c = mix(c, c * 0.28, crack * 0.38);
	float inside = step(a.x, half_size.x) * step(a.y, half_size.y);
	float zone = max(1.0 - smoothstep(4.0, 4.05, length(p)),
			step(half_size.x - 6.0, a.x) * step(a.y, 6.0) * inside);
	c = mix(c, paint * (0.75 + 0.5 * wear), zone * 0.8);
	float l = stroke(p.x, 0.05) * step(a.y, half_size.y - 0.4);
	l = max(l, stroke(length(p) - 4.0, 0.05));
	l = max(l, 1.0 - smoothstep(0.16, 0.2, length(p)));
	l = max(l, stroke(a.x - (half_size.x - 0.4), 0.05) * step(a.y, half_size.y - 0.4));
	l = max(l, stroke(a.y - (half_size.y - 0.4), 0.05) * step(a.x, half_size.x - 0.4));
	float area = length(vec2(a.x - half_size.x, max(a.y - 2.6, 0.0)));
	l = max(l, stroke(area - 6.0, 0.05) * step(a.x, half_size.x - 0.4));
	float chipped = smoothstep(0.22, 0.42, fbm(p * 3.0));
	c = mix(c, line_col * 0.8, l * inside * (0.35 + 0.65 * chipped));
	float puddle = smoothstep(0.58, 0.72, fbm(p * 0.28 + 11.0)) * wet;
	ALBEDO = c * (1.0 - puddle * 0.45);
	ROUGHNESS = mix(0.88 - wet * 0.2, 0.12, puddle);
	SPECULAR = 0.35 + puddle * 0.4;
}
