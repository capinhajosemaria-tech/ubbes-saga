// Sea and rivers. The sea uses world position; a river uses its ribbon UV (u across, v along
// the flow in metres) so the ripples run downstream. Rivers freeze in winter (global ice_amount):
// pale ice with cracks and a little snow.
shader_type spatial;
render_mode specular_schlick_ggx;

global uniform float ice_amount;
global uniform float snow_amount;
global uniform vec4 mist_color : source_color;

uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_b : filter_linear_mipmap, repeat_enable;
uniform float is_river = 0.0;
uniform float flow_speed = 0.35;
uniform float map_half = 320.0;
uniform float build_half = 220.0;
uniform vec3 deep_color : source_color = vec3(0.03, 0.07, 0.10);
uniform vec3 shallow_color : source_color = vec3(0.07, 0.15, 0.17);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = is_river > 0.5 ? vec2(UV.x * 0.6, UV.y * 0.08) : wpos.xz * 0.025;
	vec2 flow = is_river > 0.5 ? vec2(0.0, -TIME * flow_speed * 0.08) : vec2(TIME * 0.004, TIME * 0.006);
	vec3 n1 = texture(ripples, p + flow).rgb;
	vec3 n2 = texture(ripples, p * 2.3 - flow * 1.4 + vec2(0.37, 0.11)).rgb;
	vec3 nm = normalize((n1 + n2) - vec3(1.0, 1.0, 0.0)) * 0.5 + 0.5;

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 water = mix(shallow_color, deep_color, 0.55 + 0.45 * fres);

	float ice = is_river > 0.5 ? ice_amount : 0.0;
	float nb = texture(noise_b, wpos.xz * 0.06).r;
	float nc = texture(noise_b, wpos.xz * 0.21 + vec2(0.5)).r;
	float crack = smoothstep(0.47, 0.5, nc) - smoothstep(0.5, 0.53, nc);
	vec3 ice_c = vec3(0.68, 0.77, 0.84) * (0.9 + 0.2 * nb);
	ice_c = mix(ice_c, vec3(0.42, 0.52, 0.60), crack * 0.6);
	float snow_on_ice = clamp((snow_amount - 0.3 + (nb - 0.5) * 0.8) * 2.0, 0.0, 1.0);
	ice_c = mix(ice_c, vec3(0.9, 0.93, 0.97), snow_on_ice);
	// Ice forms from the banks inward.
	float edge_dist = is_river > 0.5 ? abs(UV.x - 0.5) * 2.0 : 0.0;
	float ice_m = clamp((ice * 1.3 - (1.0 - edge_dist) * 0.3 + (nb - 0.5) * 0.3) * 4.0, 0.0, 1.0) * step(0.001, ice);

	vec3 c = mix(water, ice_c, ice_m);
	float edge = max(abs(wpos.x), abs(wpos.z));
	float mist = smoothstep(build_half + 5.0, map_half - 15.0, edge + (nb - 0.5) * 30.0);
	c = mix(c, mist_color.rgb * 0.75, mist * 0.9);

	ALBEDO = c;
	NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), ice_m * 0.85);
	NORMAL_MAP_DEPTH = 0.6;
	ROUGHNESS = mix(0.06, 0.4, ice_m);
	SPECULAR = mix(0.6, 0.4, ice_m);
}
