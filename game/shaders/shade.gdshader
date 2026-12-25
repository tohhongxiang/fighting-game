shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

const vec2 SPAN = vec2(210.0, 230.0);

uniform vec3 sun = vec3(0.0, 0.5, -0.86);
uniform vec2 middle = vec2(0.0, -4.0);
uniform float roof = 58.0;
uniform float cover = 0.4;
uniform float clear = 15.0;
uniform float drift = 0.0;

void vertex() {
	vec2 at = (fract(INSTANCE_CUSTOM.xy + vec2(drift * 0.7, drift * 0.2)) - 0.5) * SPAN;
	float edge = smoothstep(0.5, 0.42, max(abs(at.x) / SPAN.x, abs(at.y) / SPAN.y));
	at += middle + vec2(0.0, -40.0);
	float open = smoothstep(clear * 0.6, clear * 1.7, length((at - middle) * vec2(0.9, 0.7)));
	float size = 19.0 * smoothstep(0.0, 1.0, cover * 1.7 - INSTANCE_CUSTOM.z) * (0.55 + 0.7 * INSTANCE_CUSTOM.w) * edge * open;
	vec2 along = normalize(sun.xz + vec2(0.0001));
	vec2 spot = VERTEX.xz * size * vec2(0.5, 1.6);
	VERTEX = vec3(at.x, 0.0, at.y) + vec3(along.y, 0.0, -along.x) * spot.x + vec3(along.x, 0.0, along.y) * spot.y + sun * roof / sun.y;
}
