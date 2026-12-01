shader_type spatial;
varying vec3 position_on_cliff;
uniform vec4 stone : source_color;
uniform vec4 seam : source_color;

void vertex() {
	position_on_cliff = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = position_on_cliff;
	float elevation = p.y + sin(p.z * 0.54 + p.x * 0.22) * 0.58;
	float band = smoothstep(0.67, 0.87, fract(elevation * 0.55));
	float fleck = smoothstep(0.79, 0.90, sin(p.z * 1.55 + p.y * 0.6) * sin(p.y * 2.25 + p.x * 0.48));
	ALBEDO = mix(stone.rgb, seam.rgb, max(band * 0.69, fleck * 0.45));
	ROUGHNESS = 1.0;
}
