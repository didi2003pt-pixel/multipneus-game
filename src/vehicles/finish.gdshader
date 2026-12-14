shader_type spatial;
// A low-cost studio reflection for the clear coat. The broad skylight and
// overhead strips follow the viewing angle without a live cubemap capture.
uniform vec4 tint : source_color;
uniform bool glass = false;

void fragment() {
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float sky = smoothstep(-0.25, 0.45, reflected.y);
	float strip = abs(abs(reflected.x) - 0.46 * reflected.y);
	float skylights = (1.0 - smoothstep(0.013, 0.049, strip)) * smoothstep(0.36, 0.65, reflected.y);
	float horizon = smoothstep(0.045, 0.11, reflected.y) * (1.0 - smoothstep(0.13, 0.29, reflected.y));
	float windows = smoothstep(0.01, 0.13, reflected.y) * (1.0 - smoothstep(0.18, 0.30, reflected.y));
	windows *= smoothstep(0.0, 0.18, abs(cos(reflected.z * 16.0)));
	float light = sky * 0.17 + horizon * 0.10 + skylights * 0.50 + windows * 0.18;
	vec3 reflection = vec3(0.74, 0.88, 1.0) * light * (0.32 + fresnel + (glass ? 0.38 : 0.0));
	ALBEDO = tint.rgb * COLOR.rgb * mix(0.79, 0.97, sky);
	ROUGHNESS = glass ? 0.16 : 0.26;
	METALLIC = glass ? 0.25 : 0.35;
	EMISSION = reflection + ALBEDO * 0.08;
}
