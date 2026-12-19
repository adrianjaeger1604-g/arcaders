shader_type canvas_item;

// blur_amount: 1.0 = Startverschmierung, 0.0 = gestochen scharfes Originalbild
uniform float blur_amount : hint_range(0.0, 1.0) = 1.0;
uniform float distortion_intensity : hint_range(0.0, 3.0) = 0.52;

vec2 mirror_uv(vec2 u) {
	vec2 f = fract(u * 0.5 + vec2(0.5, 0.5)) * 2.0 - vec2(1.0, 1.0);
	return clamp(abs(f), vec2(0.002, 0.002), vec2(0.998, 0.998));
}

vec2 apply_swirl(vec2 uv, vec2 center, float radius, float angle) {
	vec2 result = uv;
	vec2 diff = (uv - center) * vec2(1.777778, 1.0);
	float d = length(diff);
	if (d < radius && radius > 0.0001) {
		float factor = 1.0 - (d / radius);
		float f = factor * factor * (3.0 - 2.0 * factor);
		float a = angle * f;
		float c = cos(a);
		float s = sin(a);
		vec2 rot = vec2(diff.x * c - diff.y * s, diff.x * s + diff.y * c);
		result = center + rot / vec2(1.777778, 1.0);
	}
	return result;
}

vec2 apply_smudge_stroke(vec2 uv, vec2 start_pt, vec2 direction, float radius, float strength_val) {
	vec2 result = uv;
	vec2 diff = (uv - start_pt) * vec2(1.777778, 1.0);
	float d = length(diff);
	if (d < radius && radius > 0.0001) {
		float factor = 1.0 - (d / radius);
		float f = factor * factor * (3.0 - 2.0 * factor);
		result = uv - direction * (f * strength_val);
	}
	return result;
}

void fragment() {
	if (blur_amount <= 0.001) {
		COLOR = texture(TEXTURE, UV);
	} else {
		float amt = clamp(blur_amount, 0.001, 1.0);
		float curve = pow(amt, 1.35);
		float strength_val = curve * distortion_intensity;

		vec2 uv = UV;

		// 1. Grossflaechige Verfluessigen-Wirbel ueber das gesamte Bild
		uv = apply_swirl(uv, vec2(0.50, 0.50), 0.85, 3.6 * strength_val);
		uv = apply_swirl(uv, vec2(0.28, 0.34), 0.58, -4.4 * strength_val);
		uv = apply_swirl(uv, vec2(0.70, 0.36), 0.62, 4.6 * strength_val);
		uv = apply_swirl(uv, vec2(0.48, 0.68), 0.56, -3.9 * strength_val);
		uv = apply_swirl(uv, vec2(0.22, 0.72), 0.48, 3.5 * strength_val);
		uv = apply_swirl(uv, vec2(0.78, 0.68), 0.50, -3.7 * strength_val);

		// 2. Wischfinger-Pinselzuege (Smudge Strokes)
		uv = apply_smudge_stroke(uv, vec2(0.35, 0.45), vec2(0.18, -0.12), 0.52, 1.0 * strength_val);
		uv = apply_smudge_stroke(uv, vec2(0.65, 0.52), vec2(-0.20, 0.10), 0.54, 1.0 * strength_val);
		uv = apply_smudge_stroke(uv, vec2(0.50, 0.32), vec2(0.12, 0.18), 0.48, 0.9 * strength_val);
		uv = apply_smudge_stroke(uv, vec2(0.76, 0.28), vec2(-0.15, -0.14), 0.44, 0.9 * strength_val);

		// 3. Organisches Stroemungsfeld (mehrstufiges Domain-Warping)
		vec2 p = uv * vec2(1.777778, 1.0);
		vec2 w1 = vec2(sin(p.y * 4.5 + 1.2), cos(p.x * 4.0 + 2.1)) * 0.16;
		vec2 w2 = vec2(sin((p.x + w1.x) * 8.5 + 3.4), cos((p.y + w1.y) * 7.5 + 0.9)) * 0.11;
		vec2 w3 = vec2(cos((p.y + w2.y) * 15.0 + 4.2), sin((p.x + w2.x) * 13.5 + 1.7)) * 0.06;
		vec2 total_smear = (w1 + w2 + w3) * strength_val;

		vec2 base_uv = uv + total_smear;

		// 4. 20-Tap Vogel Spiral Farbverschmierung entlang der Pinselrichtung
		float blur_radius = curve * 0.032;
		vec2 stroke_dir = normalize(total_smear + vec2(0.0001, 0.0001)) * (blur_radius * 0.9);

		vec4 col_accum = vec4(0.0, 0.0, 0.0, 0.0);
		float weight_accum = 0.0;

		for (float i = 0.0; i < 20.0; i += 1.0) {
			float theta = i * 2.39996323;
			float r = sqrt((i + 0.5) / 20.0);
			vec2 spiral_offset = vec2(cos(theta) / 1.777778, sin(theta)) * (r * blur_radius);
			vec2 sample_pos = mirror_uv(base_uv + spiral_offset + stroke_dir * (r - 0.5));
			float w = 1.0 - (r * 0.45);
			col_accum += texture(TEXTURE, sample_pos) * w;
			weight_accum += w;
		}

		vec4 smeared = col_accum / weight_accum;
		COLOR = vec4(smeared.rgb, 1.0);
	}
}
