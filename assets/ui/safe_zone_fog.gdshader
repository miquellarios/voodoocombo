shader_type canvas_item;

uniform sampler2D fog_texture : repeat_enable, filter_linear;
uniform vec4 safe_bounds = vec4(40.0, 60.0, 1240.0, 660.0);
uniform vec4 arena_bounds = vec4(40.0, 60.0, 1240.0, 660.0);
uniform float scroll_time = 0.0;
uniform vec2 logical_size = vec2(1280.0, 720.0);
uniform float tile_size = 256.0;
uniform float fog_alpha = 0.86;
uniform float scroll_y_ratio = 0.58;
// Fuera de la arena (muros y abismo) la niebla es más tenue para que se vea el decorado.
uniform float outside_arena_alpha = 0.35;
uniform vec3 edge_color = vec3(1.0, 0.24, 0.30);

void fragment() {
	vec2 point = SCREEN_UV * logical_size;
	vec2 outside = max(safe_bounds.xy - point, point - safe_bounds.zw);
	float dist = max(outside.x, outside.y);       // > 0 fuera de la zona segura
	if (dist <= 0.0) {
		COLOR = vec4(0.0);
	} else {
		vec2 uv = (point + vec2(scroll_time, -scroll_time * scroll_y_ratio)) / tile_size;
		vec4 fog = texture(fog_texture, uv);
		bool in_arena = point.x >= arena_bounds.x && point.y >= arena_bounds.y && point.x < arena_bounds.z && point.y < arena_bounds.w;
		float a = fog_alpha * fog.a * (in_arena ? 1.0 : outside_arena_alpha);
		// Borde de la zona: una línea de brasa que avisa de dónde empieza la niebla.
		float edge = in_arena ? exp(-dist / 5.0) : 0.0;
		vec3 rgb = mix(fog.rgb, edge_color, edge * 0.9);
		COLOR = vec4(rgb, max(a, edge * 0.95));
	}
}
