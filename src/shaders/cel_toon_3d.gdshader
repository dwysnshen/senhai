shader_type spatial;
render_mode cull_back, diffuse_toon, specular_toon;

uniform vec4 base_color : source_color = vec4(0.918, 0.949, 0.969, 1.0); // #EAF2F7 霜白
uniform vec4 shadow_color : source_color = vec4(0.561, 0.702, 0.788, 1.0); // #8FB3C9 雾蓝
uniform vec4 rim_color : source_color = vec4(0.498, 0.890, 0.878, 1.0); // #7FE3E0 荧光青
uniform float shadow_threshold : hint_range(-1.0, 1.0) = 0.05;
uniform float shadow_softness : hint_range(0.001, 0.2) = 0.03;
uniform float rim_power : hint_range(1.0, 8.0) = 3.5;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	ALBEDO = base_color.rgb;
	ROUGHNESS = 0.85;
	METALLIC = 0.0;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float cel = smoothstep(shadow_threshold - shadow_softness, shadow_threshold + shadow_softness, ndotl);
	vec3 lit = mix(shadow_color.rgb, base_color.rgb, cel);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	vec3 rim = rim_color.rgb * fresnel * rim_strength * max(cel, 0.25);
	DIFFUSE_LIGHT += lit * LIGHT_COLOR * ATTENUATION + rim;
}
