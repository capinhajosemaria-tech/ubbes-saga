shader_type spatial;
// Flat placeholder ground with the 2 m build grid (stronger line every 8 cells).
// Lines fade with distance so the grid never shimmers from the high camera.

uniform vec3 base_color : source_color = vec3(0.35, 0.40, 0.29);
uniform vec3 line_color : source_color = vec3(0.24, 0.28, 0.20);
uniform vec3 edge_color : source_color = vec3(0.52, 0.58, 0.64);
uniform float cell = 2.0;
uniform float edge_start = 160.0;
uniform float edge_end = 230.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grid_line(vec2 p) {
	vec2 w = fwidth(p);
	vec2 d = abs(fract(p - 0.5) - 0.5) / max(w, vec2(1e-4));
	float line = 1.0 - min(min(d.x, d.y), 1.0);
	return line * clamp(1.5 - max(w.x, w.y) * 4.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = world_pos.xz;
	float small = grid_line(p / cell);
	float big = grid_line(p / (cell * 8.0));
	float n = sin(p.x * 0.13 + sin(p.y * 0.07) * 2.0) * sin(p.y * 0.11) * 0.5 + 0.5;
	vec3 c = base_color * (0.88 + 0.24 * n);
	c = mix(c, line_color, max(small * 0.35, big * 0.6));
	float edge = smoothstep(edge_start, edge_end, max(abs(p.x), abs(p.y)));
	ALBEDO = mix(c, edge_color, edge);
	ROUGHNESS = 0.95;
}
