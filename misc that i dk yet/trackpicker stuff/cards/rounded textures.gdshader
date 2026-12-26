shader_type canvas_item;

uniform float radius : hint_range(0.0, 500.0) = 30.0;
uniform float curvature : hint_range(2.0, 10.0) = 4.0;

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;

	float r = min(radius, min(tex_size.x, tex_size.y) * 0.5);

	if (r > 0.0) {
		vec2 p = abs((UV - 0.5) * tex_size);

		vec2 corner = max(
			p - tex_size * 0.5 + vec2(r),
			vec2(0.0)
		) / r;

		float shape = pow(
			pow(corner.x, curvature) +
			pow(corner.y, curvature),
			1.0 / curvature
		);

		float aa = max(fwidth(shape), 0.0001);

		COLOR.a *= 1.0 - smoothstep(
			1.0 - aa,
			1.0 + aa,
			shape
		);
	}
}
