shader_type spatial;
#include "res://plush_common.gdshaderinc"
// The plush in the market's midday sun: a warm rim where the fabric catches the light behind it. The fabric glow is Tibo's.
// The outfits are painted here, from each vertex's place in the plush's rest pose (plush.gd stores it in the vertex colour),
// so they stay on the body while the arms move across it.
//   outfit 1  a baker's coat: white cloth, two columns of dark buttons and a neckerchief in the baker's colour `accent`
//   outfit 2  the thief's sweater: black and white stripes, and a ginger fur body in place of the plush's blue

uniform int outfit = 1;
uniform vec3 accent : source_color = vec3(0.9, 0.2, 0.2);
uniform vec3 body_colour : source_color = vec3(1.0);
uniform float recolour = 0.0;
uniform vec3 rim_colour : source_color = vec3(1.0, 0.85, 0.6);
uniform float flash = 0.0;
uniform float debug = 0.0;

varying vec3 rest;

void vertex() {
	rest = vec3((COLOR.r - 0.5) * 2.0, COLOR.g * 1.4, COLOR.b - 0.5);
}

void fragment() {
	vec3 fabric = plush_colour(UV);
	// The arms are stretched when a plush reaches, which shows the dark seam the texture hides inside the joint; the
	// arm (out past the shoulder in the rest pose) takes the plain fabric colour instead.
	vec3 plain = texture(albedo_texture, vec2(0.01, 0.01)).rgb;
	float arm = smoothstep(0.44, 0.47, abs(rest.x)) * (1.0 - smoothstep(0.1, 0.25, dot(fabric, vec3(0.333))));
	fabric = mix(fabric, plain, arm);
	// The eyes keep their own colours: a recolour only touches the fabric around them.
	vec2 q = (UV - EYE_CENTER) / EYE_HALF;
	float in_eye_box = 1.0 - step(1.0, max(abs(q.x), abs(q.y)));
	float blue = smoothstep(0.02, 0.1, fabric.b - max(fabric.r, fabric.g));
	float on_eye = in_eye_box * (1.0 - blue);
	float luma = dot(fabric, vec3(0.299, 0.587, 0.114));
	vec3 own = mix(fabric, vec3(luma) * 1.9 * body_colour, recolour * (1.0 - on_eye));
	vec3 body = own;
	float rough = 0.8;
	// The body of the plush: from the hem to the collar, and not out on the arms.
	float lower = smoothstep(0.625, 0.6, rest.y) * smoothstep(0.1, 0.14, rest.y) * smoothstep(0.62, 0.56, abs(rest.x));
	if (outfit == 1) {
		vec2 qq = rest.xy * 60.0;
		float weave = 0.5 + 0.5 * sin(qq.y * 1.4 + sin(qq.x * 0.9) * 1.1);
		vec3 coat = mix(vec3(0.93, 0.92, 0.9), vec3(1.0), weave * 0.5);
		// Two columns of dark buttons down the front, the way a baker's double-breasted coat has them.
		vec2 b = vec2(abs(rest.x) - 0.085, rest.y - 0.22);
		float row = floor(b.y / 0.1 + 0.5);
		float button = smoothstep(0.03, 0.021, length(vec2(b.x, b.y - row * 0.1))) * step(0.0, rest.z) * step(0.0, row) * step(row, 2.0);
		float seam = smoothstep(0.012, 0.004, abs(rest.x)) * step(0.0, rest.z) * 0.3;
		// The neckerchief: a band at the collar in the baker's colour.
		float scarf = smoothstep(0.585, 0.575, rest.y) * smoothstep(0.51, 0.52, rest.y) * smoothstep(0.62, 0.56, abs(rest.x));
		coat = mix(coat, vec3(0.1, 0.1, 0.12), max(button, seam));
		coat = mix(coat, accent, scarf);
		body = mix(own, coat, max(lower, scarf));
		rough = mix(0.8, 0.65, lower);
	} else if (outfit == 2) {
		float stripe = step(0.5, fract(rest.y * 13.0));
		vec3 sweater = mix(vec3(0.07, 0.07, 0.09), vec3(0.94, 0.94, 0.92), stripe);
		float hem = smoothstep(0.016, 0.006, abs(rest.y - 0.135));
		sweater = mix(sweater, vec3(0.07, 0.07, 0.09), hem);
		body = mix(own, sweater, lower);
		rough = mix(0.8, 0.9, lower);
	}
	if (debug > 0.5) {
		body = vec3(fract(rest.x * 5.0), fract(rest.y * 5.0), fract(rest.z * 5.0));
	}
	ALBEDO = body;
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	EMISSION = mix(vec3(1.0), ALBEDO, 0.75) * clamp(smoothstep(0.6, 0.7, fresnel(1.0, NORMAL, VIEW)) * NORMAL.y, 0.0, 1.0) * 0.5;
	EMISSION += rim_colour * smoothstep(0.7, 0.97, fresnel(2.0, NORMAL, VIEW)) * 0.55;
	EMISSION = mix(EMISSION, vec3(3.0), flash);
	ALBEDO = mix(ALBEDO, vec3(0.0), flash);
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
