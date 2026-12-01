shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 deep_color : source_color = vec4(0.16, 0.42, 0.49, 1.0);
uniform vec4 light_color : source_color = vec4(0.47, 0.76, 0.77, 1.0);
uniform float detail = 0.3;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float ripple = sin(world_xz.y * 0.44 + TIME * 0.85 + sin(world_xz.x * 0.12 + TIME * 0.24));
	float crossing = sin(world_xz.x * 0.29 + world_xz.y * 0.13 - TIME * 0.57);
	float shine = smoothstep(0.60, 1.0, ripple * 0.75 + crossing * 0.25);
	ALBEDO = mix(deep_color.rgb, light_color.rgb, shine * detail);
}
