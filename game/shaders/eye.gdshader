shader_type canvas_item;
// The Kraken's eye. pupil is the "score preview": it opens as the reels line up.
uniform vec2 look = vec2(0.0);
uniform float pupil = 0.3;
uniform float lid = 0.0;
uniform float anger = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float bulge = 1.0 + 0.35 * r * r;
	vec2 e = p * bulge - look * 0.42;
	float er = length(e);
	float ang = atan(e.y, e.x);
	// sclera with veins
	vec3 col = mix(vec3(0.98, 0.90, 0.78), vec3(0.72, 0.42, 0.42), smoothstep(0.45, 1.1, r));
	float vein = pow(1.0 - abs(2.0 * vnoise(vec2(ang * 5.0 + vnoise(p * 6.0) * 1.6, er * 2.2)) - 1.0), 9.0);
	col = mix(col, vec3(0.75, 0.10, 0.12), vein * smoothstep(0.5, 0.95, r) * (0.55 + 0.45 * anger));
	// iris
	float iris = 1.0 - smoothstep(0.55, 0.585, er);
	float fibre = vnoise(vec2(ang * 16.0, er * 3.0)) * 0.6 + vnoise(vec2(ang * 34.0, er * 6.0)) * 0.4;
	vec3 ic = mix(vec3(1.0, 0.80, 0.18), vec3(0.93, 0.30, 0.04), smoothstep(0.12, 0.52, er + 0.12 * fibre));
	ic = mix(ic, mix(vec3(1.0, 0.36, 0.08), vec3(0.62, 0.01, 0.05), smoothstep(0.1, 0.5, er)), anger);
	ic *= 0.65 + 0.6 * fibre;
	ic *= 1.0 - 0.85 * smoothstep(0.44, 0.57, er);
	col = mix(col, ic, iris);
	// horizontal cuttlefish-like slit that rounds out as it dilates
	vec2 s = e / vec2(mix(0.10, 0.44, pupil), mix(0.46, 0.44, pupil));
	float pu = 1.0 - smoothstep(0.90, 1.04, pow(pow(abs(s.x), 1.7) + pow(abs(s.y), 1.7), 1.0 / 1.7));
	col = mix(col, vec3(0.01, 0.005, 0.02), pu);
	// wet highlights
	col += vec3(1.0) * (1.0 - smoothstep(0.08, 0.13, length(p - vec2(-0.30, -0.36)))) * 0.9;
	col += vec3(0.5, 0.9, 0.9) * (1.0 - smoothstep(0.02, 0.10, length(p - vec2(0.34, 0.34)))) * 0.45;
	col *= 1.0 - 0.7 * smoothstep(0.72, 1.0, r);
	// lids close from above and below
	float open_top = mix(-1.25, 0.12, lid) + 0.30 * p.x * p.x * (1.0 - lid) + anger * (0.40 - 0.35 * abs(p.x)) * (1.0 - lid);
	float open_low = mix(1.25, 0.10, lid) - 0.25 * p.x * p.x * (1.0 - lid);
	float cover = max(1.0 - smoothstep(0.0, 0.03, p.y - open_top), smoothstep(0.0, 0.03, p.y - open_low));
	float edge = min(abs(p.y - open_top), abs(p.y - open_low));
	vec3 skin = mix(vec3(0.42, 0.06, 0.28), vec3(0.18, 0.02, 0.16), vnoise(p * 7.0)) * (0.75 + 0.5 * (1.0 - r));
	skin += vec3(0.75, 0.30, 0.42) * (1.0 - smoothstep(0.0, 0.07, edge)) * 0.6;
	col = mix(col * (1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.28, p.y - open_top))), skin, cover);
	COLOR = vec4(col, 1.0 - smoothstep(0.985, 1.0, r));
}
