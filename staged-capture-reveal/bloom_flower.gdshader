shader_type spatial;
render_mode cull_disabled, unshaded;
// A wildflower head: a camera-facing disc of petals round a darker middle, tinted by the instance colour. The stem is the other
// surface of the same mesh (stem.gdshader). The head's centre is `head` above the instance's origin.

uniform float head = 0.25;
uniform float half_size = 0.036;
uniform float spin = 0.0;

varying vec2 q;
varying vec3 petal_colour;

void vertex() {
	vec3 centre_local = vec3(0.0, head, 0.0);
	vec3 centre = (MODEL_MATRIX * vec4(centre_local, 1.0)).xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 offset = VERTEX - centre_local;
	q = offset.xy / half_size;
	petal_colour = INSTANCE_CUSTOM.rgb;
	vec3 world = centre + (INV_VIEW_MATRIX[0].xyz * offset.x + INV_VIEW_MATRIX[1].xyz * offset.y) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	vec2 u = q;
	float r = length(u);
	float a = atan(u.y, u.x);
	float petals = 0.5 + 0.5 * cos(a * 5.0 + spin);
	float edge = 0.97 - 0.3 * (1.0 - petals * petals);
	if (r > edge) {
		discard;
	}
	vec3 petal = petal_colour;
	vec3 col = mix(petal * 0.82, petal * 1.05, smoothstep(0.25, 0.95, r));
	col = mix(col, vec3(0.9, 0.62, 0.12), smoothstep(0.36, 0.3, r));
	ALBEDO = col * 0.78;
}
