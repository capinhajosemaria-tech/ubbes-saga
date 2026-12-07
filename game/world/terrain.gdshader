// Ground of Kaldstrand: grass tinted by season, forest floor under the trees, sand on the beach,
// wet mud on the river banks, rock on steep slopes and high up, snow by season (and always on
// the peaks). Optional build grid (2 m cells) and the mist that hides the map edge.
// Vertex COLOR: r = beach, g = forest floor, b = wet bank.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

global uniform float snow_amount;
global uniform vec4 grass_tint : source_color;
global uniform vec4 mist_color : source_color;
global uniform float build_grid;

uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_b : filter_linear_mipmap, repeat_enable;
uniform float map_half = 320.0;
uniform float cell = 2.0;
uniform float build_half = 220.0;
uniform float sea_level = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n1 = texture(noise_a, wpos.xz * 0.004).r;
	float n2 = texture(noise_b, wpos.xz * 0.05).r;
	float n3 = texture(noise_b, wpos.xz * 0.37 + vec2(0.3, 0.7)).r;

	vec3 grass = grass_tint.rgb * (0.80 + 0.32 * n1) * (0.88 + 0.24 * n2) * (0.94 + 0.12 * n3);
	grass = mix(grass, grass * vec3(1.18, 1.06, 0.72), smoothstep(0.58, 0.78, n1) * 0.55);
	grass = mix(grass, grass * vec3(0.72, 0.82, 0.78), smoothstep(0.42, 0.22, n1) * 0.5);
	vec3 dirt = vec3(0.34, 0.27, 0.20) * (0.85 + 0.3 * n3);
	vec3 floor_c = vec3(0.20, 0.18, 0.12) * (0.8 + 0.45 * n2);
	vec3 rock = vec3(0.40, 0.40, 0.41) * (0.72 + 0.4 * n2 * n3 + 0.18 * n1);
	vec3 sand = vec3(0.52, 0.47, 0.36) * (0.9 + 0.16 * n3);
	vec3 mud = vec3(0.23, 0.20, 0.16) * (0.9 + 0.2 * n3);

	float slope = 1.0 - clamp(wnrm.y, 0.0, 1.0);
	float rock_m = smoothstep(0.26, 0.42, slope + (n2 - 0.5) * 0.16);
	rock_m = max(rock_m, smoothstep(32.0, 48.0, wpos.y + (n1 - 0.5) * 16.0));

	vec3 c = mix(grass, floor_c, COLOR.g);
	c = mix(c, dirt, smoothstep(0.64, 0.82, n2) * 0.3 * (1.0 - COLOR.g));
	c = mix(c, sand, COLOR.r);
	c = mix(c, mud, COLOR.b * 0.85);
	c = mix(c, sand * 0.55, smoothstep(sea_level + 0.4, sea_level - 1.2, wpos.y));
	c = mix(c, rock, rock_m);

	// Snow: flat ground first, with an uneven edge; peaks keep theirs all year.
	float peak = smoothstep(58.0, 78.0, wpos.y + (n1 - 0.5) * 20.0);
	float s = max(snow_amount, peak);
	float flatness = smoothstep(0.45, 0.9, wnrm.y);
	float snow_m = clamp((s * 1.2 - (1.0 - flatness) * 0.9 + (n2 - 0.5) * 0.45 + (n3 - 0.5) * 0.15) * 3.0, 0.0, 1.0);
	snow_m *= smoothstep(sea_level - 0.2, sea_level + 0.4, wpos.y);
	snow_m *= s > 0.001 ? 1.0 : 0.0;
	// Snow: soft drifts (large noise), a cool blue in the hollows, a little sparkle.
	vec3 snow = vec3(0.88, 0.91, 0.97) * (0.86 + 0.12 * n1 + 0.06 * n3);
	snow = mix(snow, vec3(0.74, 0.80, 0.92), (1.0 - flatness) * 0.5 + smoothstep(0.5, 0.2, n2) * 0.25);
	c = mix(c, snow, snow_m);

	float rough = mix(0.95, 0.88, rock_m);
	rough = mix(rough, 0.6, COLOR.b * 0.6);
	rough = mix(rough, 0.55, snow_m);

	// Build grid: thin lines on the 2 m cells inside the building area.
	if (build_grid > 0.001) {
		vec2 g = (wpos.xz + map_half) / cell;
		vec2 fw = fwidth(g);
		vec2 d = abs(fract(g - 0.5) - 0.5) / max(fw, vec2(0.0001));
		float line = 1.0 - clamp(min(d.x, d.y) * 0.8, 0.0, 1.0);
		float inside = step(max(abs(wpos.x), abs(wpos.z)), build_half);
		c = mix(c, vec3(0.95, 0.92, 0.80), line * 0.45 * build_grid * inside);
		c *= mix(1.0, 0.7, (1.0 - inside) * build_grid);
	}

	// Mist over the map edge.
	float edge = max(abs(wpos.x), abs(wpos.z));
	float mist = smoothstep(build_half + 5.0, map_half - 15.0, edge + (n1 - 0.5) * 30.0);
	c = mix(c, mist_color.rgb * 0.8, mist * 0.9);

	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
