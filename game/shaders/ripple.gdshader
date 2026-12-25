shader_type texture_blit;
render_mode blend_disabled;

const int MANY = 64;

uniform sampler2D now : hint_blit_source0, repeat_disable, filter_nearest;
uniform vec2 size = vec2(96.0, 48.0);
uniform float pace = 0.2;
uniform float calm = 0.994;
uniform vec4 open = vec4(1.0);
uniform vec4 marks[MANY];
uniform vec4 froths[MANY];
uniform int many_marks = 0;
uniform int many_froths = 0;

void blit() {
	vec2 e = 1.0 / vec2(textureSize(now, 0));
	vec4 here = texture(now, UV);
	vec4 a = texture(now, UV + vec2(e.x, 0.0));
	vec4 b = texture(now, UV - vec2(e.x, 0.0));
	vec4 c = texture(now, UV + vec2(0.0, e.y));
	vec4 d = texture(now, UV - vec2(0.0, e.y));
	vec4 bend = a + b + c + d - 4.0 * here;
	float high = (2.0 * here.r - here.g + pace * bend.r) * calm;
	high -= 0.02 * (here.r - here.g) + 0.004 * here.r;
	float froth = here.b + 0.06 * bend.b;
	froth = froth * mix(0.991, 0.968, smoothstep(0.2, 0.6, froth)) - 0.0004 + 0.35 * max(abs(here.r - here.g) - 0.07, 0.0);
	vec2 at = UV * size;
	float foam = 0.0;
	for (int i = 0; i < many_marks; i++) {
		float far = distance(at, marks[i].xy);
		high += marks[i].w * (1.0 - smoothstep(0.0, marks[i].z, far));
	}
	for (int i = 0; i < many_froths; i++) {
		float out_ = distance(at, froths[i].xy) / froths[i].z;
		foam += froths[i].w * smoothstep(0.35, 0.75, out_) * (1.0 - smoothstep(0.75, 1.0, out_));
	}
	froth += foam * max(1.0 - froth / 0.8, 0.0);
	vec4 rim = smoothstep(vec4(0.0), vec4(0.06), vec4(UV.x, 1.0 - UV.x, UV.y, 1.0 - UV.y));
	rim = mix(vec4(1.0), rim, open);
	float keep = mix(0.9, 1.0, rim.x * rim.y * rim.z * rim.w);
	COLOR0 = vec4(clamp(high * keep, -2.5, 2.5), here.r * keep, clamp(froth, 0.0, 1.3) * keep, 1.0);
}
