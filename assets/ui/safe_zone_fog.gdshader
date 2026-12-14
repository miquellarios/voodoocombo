shader_type canvas_item;

// Fase 19: niebla de la zona más viva. En vez de un rectángulo con una textura que se desliza, la niebla
// se mueve en dos capas de ruido, el borde respira (no es una línea recta) y brilla como una pared de magia.
// Si tu muñeco está fuera, la pantalla late en rojo (burn).

uniform sampler2D fog_texture : repeat_enable, filter_linear;
uniform vec4 safe_bounds = vec4(40.0, 60.0, 1240.0, 660.0);
uniform float scroll_time = 0.0;
uniform vec2 logical_size = vec2(1280.0, 720.0);
uniform float tile_size = 256.0;
uniform float fog_alpha = 0.86;
uniform float scroll_y_ratio = 0.58;
uniform vec4 fog_dark : source_color = vec4(0.07, 0.03, 0.12, 1.0);
uniform vec4 fog_light : source_color = vec4(0.42, 0.22, 0.62, 1.0);
uniform vec4 edge_color : source_color = vec4(0.78, 0.42, 1.0, 1.0);
uniform float edge_width = 34.0;
uniform float burn = 0.0;
uniform float edge_strength = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		value += amp * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		amp *= 0.5;
	}
	return value;
}

void fragment() {
	vec2 point = SCREEN_UV * logical_size;
	float t = scroll_time * 0.02;
	// Distancia (con signo) al borde de la zona segura: negativa dentro, positiva fuera.
	vec2 center = (safe_bounds.xy + safe_bounds.zw) * 0.5;
	vec2 half_size = (safe_bounds.zw - safe_bounds.xy) * 0.5;
	vec2 d = abs(point - center) - half_size;
	float dist = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
	// El borde se ondula con ruido para que no sea una línea recta.
	float wobble = (fbm(point / 70.0 + vec2(t * 3.0, -t * 2.0)) - 0.5) * 26.0;
	dist += wobble;
	float outside = smoothstep(-6.0, edge_width, dist);
	// Dos capas de niebla que se mueven en sentidos distintos.
	float layer_a = fbm(point / 150.0 + vec2(t * 4.0, t * 4.0 * scroll_y_ratio));
	float layer_b = fbm(point / 70.0 - vec2(t * 6.0, -t * 3.0));
	float density = clamp(layer_a * 0.7 + layer_b * 0.5, 0.0, 1.0);
	vec3 fog = mix(fog_dark.rgb, fog_light.rgb, density * density);
	// Brillo de la pared de magia justo en el borde, con chispas que parpadean.
	float edge = exp(-abs(dist - 4.0) / 9.0) * step(-30.0, dist) * edge_strength;
	float sparks = step(0.985, noise(point / 3.0 + vec2(0.0, -scroll_time * 0.6))) * edge * 2.0;
	vec3 color = fog + edge_color.rgb * (edge * 0.9 + sparks);
	float alpha = outside * fog_alpha * (0.72 + density * 0.38) + edge * 0.55;
	// Quemadura: si estás fuera, viñeta roja que late.
	vec2 uv = SCREEN_UV - 0.5;
	float vignette = smoothstep(0.25, 0.75, length(uv * vec2(1.2, 1.0)));
	float pulse = burn * (0.6 + 0.4 * sin(scroll_time * 0.25)) * vignette;
	color = mix(color, vec3(0.9, 0.12, 0.2), clamp(pulse, 0.0, 1.0));
	alpha = max(alpha, pulse * 0.55);
	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
