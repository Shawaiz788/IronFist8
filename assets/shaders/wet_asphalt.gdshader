shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform float uv_scale = 0.28;
uniform float arena_radius = 6.8;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = v_world_pos.xz * uv_scale;
	vec3 diff = texture(albedo_tex, uv).rgb;
	vec3 nor_map = texture(normal_tex, uv).rgb;
	float r_map = texture(rough_tex, uv).r;

	// Multi-scale organic rain puddle mask (streaked along tunnel X axis!)
	float n1 = fbm(v_world_pos.xz * vec2(0.18, 0.42) + vec2(3.1, 7.4));
	float n2 = fbm(v_world_pos.xz * vec2(0.55, 0.85) - vec2(1.7, 2.3));
	float puddle = smoothstep(0.46, 0.62, n1 * 0.72 + n2 * 0.28);

	// Dark, realistic charcoal wet asphalt (never washed-out beige!)
	vec3 dry_col = diff * vec3(0.24, 0.25, 0.28);
	vec3 wet_col = diff * vec3(0.09, 0.10, 0.13);
	vec3 base_col = mix(dry_col, wet_col, puddle);

	// Painted worn road/arena markings right on the asphalt
	// 1. Subtle center combat lane dashes along Z=0
	float center_line = smoothstep(0.06, 0.025, abs(v_world_pos.z)) * step(0.45, fract(v_world_pos.x * 0.35));
	// 2. Crisp side white lane lines at Z = +/- 4.2m
	float side_line = smoothstep(0.075, 0.03, abs(abs(v_world_pos.z) - 4.2));
	// 3. Subtle painted combat ring boundary at arena_radius
	float dist_r = length(v_world_pos.xz);
	float ring_line = smoothstep(0.09, 0.03, abs(dist_r - arena_radius));
	float inner_ring = smoothstep(0.05, 0.02, abs(dist_r - 2.6));

	float paint_wear = mix(0.65, 1.0, vnoise(v_world_pos.xz * 2.8));
	base_col = mix(base_col, vec3(0.62, 0.64, 0.68) * paint_wear, clamp(side_line + center_line * 0.55 + inner_ring * 0.45, 0.0, 0.85));
	base_col = mix(base_col, vec3(0.85, 0.34, 0.14) * paint_wear, ring_line * 0.82);

	ALBEDO = base_col;
	METALLIC = mix(0.04, 0.18, puddle);
	SPECULAR = mix(0.42, 0.92, puddle);
	// Puddles become mirror-slick for SSR reflections of ceiling lights, emerald doors & fighters!
	ROUGHNESS = mix(clamp(r_map * 0.82, 0.48, 0.86), 0.065, puddle);
	// Flatten micro-normals inside standing water puddles!
	NORMAL_MAP = mix(nor_map, vec3(0.5, 0.5, 1.0), puddle * 0.88);
	NORMAL_MAP_DEPTH = mix(1.05, 0.15, puddle);
}
