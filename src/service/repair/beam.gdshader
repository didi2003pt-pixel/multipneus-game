shader_type canvas_item;
render_mode unshaded;

// Measured against an optical screen: a low horizontal cut-off with its
// elbow lifting towards the right shoulder of a Portuguese road.
uniform vec2 deviation;
uniform float aspect;
uniform float intensity = 1.0;

void fragment() {
	vec2 p = (UV - vec2(.5)) * vec2(aspect,1.);
	vec2 beam = p - deviation;
	float height = beam.y + clamp(beam.x * .268, 0., .128);
	float line = smoothstep(-.012, .008, height);
	float halo = exp(-7. * length(beam * vec2(.48, 1.4)));
	float core = exp(-4. * length((beam - vec2(.062,.04)) * vec2(.77, 1.6)));
	float spill = exp(-3. * length((beam - vec2(.09,.165)) * vec2(.65, 1.45)));
	vec3 glass = mix(vec3(.067,.093,.132), vec3(.145,.195,.23), 1. - UV.y);
	vec3 sun = vec3(.97,.89,.67) * (core*1.72 + spill*.75);
	sun += vec3(.32,.43,.48) * exp(-2. * length(beam));
	sun *= line;
	sun += vec3(.41,.6,1.) * (halo*.52 + .16 * exp(-66.*abs(height)));
	float edge = 1. - smoothstep(.405, .49, max(abs(UV.x-.5),abs(UV.y-.5)));
	float noise = fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.9898,78.233))) * 43758.5453) - .5;
	COLOR = vec4((glass + sun * intensity) * (.8 + .2 * edge) + noise * .026, 1.);
}
