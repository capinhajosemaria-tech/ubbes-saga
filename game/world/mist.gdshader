// A layer of drifting mist over the edge of the map (several layers at different heights read as
// a bank of fog). Transparent, unshaded; colour follows the sky (global mist_color).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

global uniform vec4 mist_color : source_color;

uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform float inner = 225.0;
uniform float outer = 300.0;
uniform float strength = 0.7;
uniform float drift = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(noise_a, wpos.xz * 0.006 + vec2(TIME * 0.004, TIME * 0.0025) * drift).r;
	float n2 = texture(noise_a, wpos.xz * 0.017 - vec2(TIME * 0.006, 0.0) * drift).r;
	float edge = max(abs(wpos.x), abs(wpos.z)) + (n - 0.5) * 50.0;
	float a = smoothstep(inner, outer, edge) * (0.55 + 0.45 * n2) * strength;
	ALBEDO = mist_color.rgb;
	ALPHA = clamp(a, 0.0, 1.0);
}
