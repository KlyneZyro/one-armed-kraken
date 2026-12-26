shader_type canvas_item;
// Deep water behind everything: gradient, wreck, light shafts, caustics. depth 0..2 moves down the run.
uniform float depth = 0.0;
uniform float surge = 0.0;
uniform float gloom = 0.0;
uniform bool simple = false;  // set by main.gd when the frame rate is low

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
vec3 band(vec3 a, vec3 b, vec3 c) { return depth < 1.0 ? mix(a, b, depth) : mix(b, c, depth - 1.0); }

void fragment() {
	vec2 uv = UV;
	uv += vec2(sin(uv.y * 18.0 + TIME * 0.7), cos(uv.x * 14.0 + TIME * 0.6)) * 0.0012;
	vec4 wreck = texture(TEXTURE, uv);
	vec3 top = band(vec3(0.10, 0.52, 0.53), vec3(0.09, 0.20, 0.44), vec3(0.20, 0.05, 0.20));
	vec3 low = band(vec3(0.01, 0.12, 0.17), vec3(0.02, 0.04, 0.15), vec3(0.03, 0.01, 0.05));
	vec3 water = mix(top, low, smoothstep(0.05, 0.95, UV.y + 0.35 * abs(UV.x - 0.42)));
	vec3 tint = band(vec3(0.95, 1.0, 0.95), vec3(0.62, 0.72, 1.35), vec3(1.0, 0.45, 0.75));
	float lamp = smoothstep(0.55, 0.9, wreck.r - wreck.b);
	wreck.rgb *= mix(0.42, 1.0, smoothstep(0.45, 0.75, UV.y));
	vec3 col = mix(water, wreck.rgb * mix(tint, vec3(1.2, 1.0, 0.8), lamp) * (0.85 + 0.12 * sin(TIME * 5.0) * lamp), wreck.a);
	if (!simple) {
	// caustics crawl over the floor only
	vec2 q = vec2(UV.x * 9.0, 5.0 / max(UV.y - 0.35, 0.05));
	float c = pow(1.0 - abs(2.0 * vnoise(q + TIME * 0.25) - 1.0), 7.0) * pow(1.0 - abs(2.0 * vnoise(q * 1.3 - TIME * 0.2) - 1.0), 2.0);
	col += top * c * 0.9 * wreck.a * smoothstep(0.5, 1.0, UV.y) * (1.0 - 0.35 * depth);
	// light shafts fan out from above the screen
	vec2 d = UV - vec2(0.36, -0.45);
	float a = atan(d.x, d.y) * 9.0;
	float ray = vnoise(vec2(a + TIME * 0.10, 0.0)) * vnoise(vec2(a * 2.3 - TIME * 0.16, 4.0));
	col += top * smoothstep(0.22, 0.8, ray) * (1.0 - smoothstep(0.1, 1.05, UV.y)) * (1.0 - 0.38 * depth) * (1.1 + surge * 2.0);
	}
	col += vec3(1.0, 0.66, 0.25) * surge * 0.35 * (1.0 - length(UV - vec2(0.47, 0.5)));
	col *= 1.0 - 0.75 * smoothstep(0.45, 1.05, length((UV - 0.5) * vec2(1.15, 1.0)));
	COLOR = vec4(col * (1.0 - 0.72 * gloom), 1.0);
}
