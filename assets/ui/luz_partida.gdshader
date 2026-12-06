shader_type canvas_item;
render_mode blend_mul;

// Luz de la partida (fase 17): viñeta y un halo cálido alrededor de cada muñeco, como una antorcha.
// Se multiplica sobre el mundo: 1 = sin cambios, menos de 1 = más oscuro.
uniform vec2 logical_size = vec2(1280.0, 720.0);
uniform vec4 lights[8];          // xy = posición en pantalla, z = radio, w = fuerza
uniform int light_count = 0;
uniform float ambient = 0.84;
uniform float vignette = 0.5;
uniform vec3 shadow_tint = vec3(0.86, 0.84, 1.0);
uniform vec3 light_tint = vec3(1.0, 0.97, 0.92);

void fragment() {
	vec2 p = SCREEN_UV * logical_size;
	vec2 q = (p - logical_size * 0.5) / (logical_size * 0.5);
	float v = 1.0 - vignette * smoothstep(0.45, 1.45, length(q * vec2(1.0, 1.15)));
	float l = ambient;
	for (int i = 0; i < 8; i++) {
		if (i >= light_count) break;
		vec4 L = lights[i];
		float d = length(p - L.xy) / L.z;
		float k = clamp(1.0 - d, 0.0, 1.0);
		l += L.w * k * k;
	}
	l = clamp(l, 0.0, 1.0) * v;
	vec3 col = mix(shadow_tint, light_tint, smoothstep(0.75, 1.0, l)) * l;
	COLOR = vec4(col, 1.0);
}
