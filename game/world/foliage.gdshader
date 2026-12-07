// Trees and bushes (MultiMesh). Gentle wind sway higher up the tree, snow on surfaces facing up
// in winter, birch leaves that turn gold and fall in autumn (global leaf_amount).
// Vertex COLOR.r = height share (0 at the foot, 1 at the top), COLOR.g = random per vertex.
// INSTANCE_CUSTOM.r = tint, .g = random per tree.
shader_type spatial;
render_mode diffuse_burley;

global uniform float snow_amount;
global uniform float leaf_amount;
global uniform vec4 leaf_tint : source_color;
global uniform float wind_strength;

uniform vec3 base_color : source_color = vec3(0.13, 0.22, 0.13);
uniform float is_leaf = 0.0;
uniform float sway = 1.0;
uniform float snow_hold = 1.0;
uniform float roughness = 0.9;

varying vec3 wnrm;
varying float tint;
varying float rnd;
varying float hgt;

void vertex() {
	tint = INSTANCE_CUSTOM.r;
	rnd = INSTANCE_CUSTOM.g;
	hgt = COLOR.r;
	vec3 world_origin = MODEL_MATRIX[3].xyz;
	float phase = world_origin.x * 0.13 + world_origin.z * 0.11 + rnd * 6.28;
	float bend = hgt * hgt * sway * wind_strength;
	VERTEX.x += sin(TIME * 1.3 + phase) * 0.12 * bend;
	VERTEX.z += cos(TIME * 1.1 + phase * 1.3) * 0.09 * bend;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = base_color;
	if (is_leaf > 0.5) {
		// Leaves fall one by one: each patch has its own threshold.
		if (COLOR.g * 0.85 + rnd * 0.15 > leaf_amount) {
			discard;
		}
		c = leaf_tint.rgb * mix(0.8, 1.15, COLOR.g);
	}
	c *= mix(0.55, 1.05, hgt) * (0.85 + 0.3 * tint);
	float up = smoothstep(0.25, 0.8, wnrm.y + (COLOR.g - 0.5) * 0.3);
	float snow = clamp(snow_amount * snow_hold * up * 1.6, 0.0, 1.0);
	c = mix(c, vec3(0.88, 0.91, 0.96), snow);
	ALBEDO = c;
	ROUGHNESS = mix(roughness, 0.6, snow);
	SPECULAR = 0.25;
}
