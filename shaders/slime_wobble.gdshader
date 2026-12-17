shader_type canvas_item;

// Smooth 60+ FPS liquid slime shader designed for a subdivided 24x24 MeshInstance2D:
// - Crossfades smoothly between current frame (TEXTURE) and next_texture
// - Deforms vertices with travelling peristaltic jelly waves anchored at slime_bottom_uv
// - Adds velocity inertia skew, squash/stretch, wet glossy sheen, and slimy cyan rim

uniform sampler2D next_texture;
uniform float frame_blend : hint_range(0.0, 1.0) = 0.0;
uniform float flip_x : hint_range(0.0, 1.0) = 0.0;

// Auto-detected opaque slime bounds in UV space (0 = top of PNG, 1 = bottom of PNG)
uniform float slime_top_uv : hint_range(0.0, 1.0) = 0.0;
uniform float slime_bottom_uv : hint_range(0.0, 1.0) = 1.0;

uniform float time_scale : hint_range(0.5, 8.0) = 3.8;
uniform float wobble_strength : hint_range(0.0, 0.2) = 0.065;
uniform float ripple_frequency : hint_range(1.0, 14.0) = 5.5;
uniform float inertia_skew : hint_range(-0.6, 0.6) = 0.0;
uniform float squish_amount : hint_range(-0.5, 0.5) = 0.0;

// Wet slimy sheen parameters
uniform float sheen_speed : hint_range(0.0, 4.0) = 1.3;
uniform float sheen_intensity : hint_range(0.0, 0.6) = 0.28;
uniform vec4 rim_color : source_color = vec4(0.42, 0.88, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 0.8) = 0.28;

varying vec2 slime_uv;

void vertex() {
	vec2 base_uv = vec2(mix(UV.x, 1.0 - UV.x, flip_x), UV.y);
	slime_uv = base_uv;

	float span = max(0.08, slime_bottom_uv - slime_top_uv);
	float h = clamp((slime_bottom_uv - UV.y) / span, 0.0, 1.0);
	float smooth_h = h * h;

	vec2 tex_size = vec2(1.0) / max(TEXTURE_PIXEL_SIZE, vec2(0.0001));
	float slime_w = tex_size.x;
	float slime_h = tex_size.y * span;

	float t = TIME * time_scale;

	// 1. Travelling peristaltic jelly wave from base to dome
	float wave_x = sin(t * 1.15 - h * ripple_frequency) * wobble_strength * slime_w * 0.16 * h;

	// 2. Volume-pulsing side bulge (left/right sides expand/contract smoothly)
	float side_norm = (UV.x - 0.5) * 2.0;
	float pulse = sin(t * 1.65 - h * 4.2) * sin(h * 3.14159);
	float bulge_x = side_norm * pulse * wobble_strength * slime_w * 0.14;

	// 3. Soft vertical surface jiggle
	float wave_y = cos(t * 1.3 + side_norm * 2.5) * wobble_strength * slime_h * 0.075 * h;

	// 4. Velocity inertia: top dome lags behind base when moving
	float inertia_x = inertia_skew * smooth_h * slime_w * 0.34;

	// 5. Ground-anchored squash & stretch
	float squish_x = side_norm * squish_amount * slime_w * 0.22 * (1.0 - h * 0.35);
	float squish_y = squish_amount * slime_h * 0.34 * h;

	VERTEX.x += wave_x + bulge_x + inertia_x + squish_x;
	VERTEX.y += wave_y + squish_y;
}

void fragment() {
	float span = max(0.08, slime_bottom_uv - slime_top_uv);
	float h = clamp((slime_bottom_uv - slime_uv.y) / span, 0.0, 1.0);
	float t = TIME * time_scale;

	// Subtle internal liquid ripple in UV space
	vec2 uv_sample = slime_uv;
	uv_sample.x += sin(t * 1.5 + slime_uv.y * 9.0) * wobble_strength * 0.22 * h;
	uv_sample.y += cos(t * 1.2 + slime_uv.x * 7.5) * wobble_strength * 0.14 * h;

	// Soft ooze undulation near the bottom edge
	float base_band = smoothstep(slime_bottom_uv - span * 0.22, slime_bottom_uv, slime_uv.y);
	uv_sample.y += sin(slime_uv.x * 16.0 + t * 1.9) * 0.008 * base_band;

	if (uv_sample.x < 0.0 || uv_sample.x > 1.0 || uv_sample.y < 0.0 || uv_sample.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec4 col_a = texture(TEXTURE, uv_sample);
		vec4 col_b = texture(next_texture, uv_sample);

		// Premultiplied-alpha crossfade eliminates dark fringes between frames
		float blend = smoothstep(0.05, 0.95, frame_blend);
		float out_a = mix(col_a.a, col_b.a, blend);
		vec3 premul_rgb = mix(col_a.rgb * col_a.a, col_b.rgb * col_b.a, blend);
		vec3 base_rgb = (out_a > 0.001) ? (premul_rgb / out_a) : vec3(0.0);

		// Wet moving specular slime highlight (avoid pow on negative base on D3D12)
		float sheen_pos = fract(TIME * sheen_speed * 0.35);
		float diag = (uv_sample.x * 0.65 + uv_sample.y * 0.55);
		float sheen_dist = (diag - sheen_pos * 1.4 + 0.2) * 6.5;
		float sheen_band = exp(-(sheen_dist * sheen_dist));
		float upper_highlight = smoothstep(0.15, 0.85, h);

		// Soft cyan rim glow
		vec2 px = TEXTURE_PIXEL_SIZE * 2.0;
		float edge_a = texture(TEXTURE, clamp(uv_sample + vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).a;
		float edge_b = texture(TEXTURE, clamp(uv_sample - vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).a;
		float edge_c = texture(TEXTURE, clamp(uv_sample + vec2(0.0, px.y), vec2(0.0), vec2(1.0))).a;
		float rim = clamp((1.0 - min(min(edge_a, edge_b), edge_c)) * out_a * 2.0, 0.0, 1.0);

		vec3 final_rgb = base_rgb;
		final_rgb += vec3(0.85, 0.97, 1.0) * sheen_band * sheen_intensity * upper_highlight * out_a;
		final_rgb = mix(final_rgb, rim_color.rgb, rim * rim_strength);

		COLOR = vec4(final_rgb, out_a) * COLOR;
	}
}
