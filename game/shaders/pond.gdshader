shader_type spatial;
render_mode diffuse_burley, cull_disabled, fog_disabled;

#include "water.gdshaderinc"

#include "coast.gdshaderinc"

uniform sampler2D ripples : repeat_disable, filter_linear, hint_default_black;
uniform vec4 pool = vec4(-48.0, -53.9, 96.0, 48.0);
uniform vec3 beast = vec3(0.0, 0.0, -15.0);
uniform vec3 sun = vec3(0.0, 0.7, -0.7);
uniform vec3 haze = vec3(0.3);
varying vec2 rest;

vec4 stirred(vec2 p) {
	return texture(ripples, (p - pool.xy) / pool.zw);
}

float ease(vec2 p) {
	return mix(0.35, 1.0, smoothstep(0.0, -5.0, coast(p)));
}

void vertex() {
	vec2 half_ = vec2(95.0, 65.0);
	vec2 u = VERTEX.xz / half_;
	VERTEX.x = half_.x * sign(u.x) * pow(abs(u.x), 1.5);
	VERTEX.z = half_.y * (1.0 - 2.0 * pow((1.0 - u.y) * 0.5, 1.7));
	rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 right;
	vec3 back;
	float swell = 0.2 * (stirred(rest).r + stirred(rest + vec2(0.7, 0.0)).r + stirred(rest - vec2(0.7, 0.0)).r + stirred(rest + vec2(0.0, 0.7)).r + stirred(rest - vec2(0.0, 0.7)).r);
	VERTEX += chop(rest, right, back) * ease(rest) + vec3(0.0, swell, 0.0);
}

void fragment() {
	vec3 right;
	vec3 back;
	float calm = ease(rest);
	vec3 here = chop(rest, right, back) * calm;
	vec4 wake = stirred(rest);
	vec2 cell = pool.zw / vec2(textureSize(ripples, 0));
	vec2 climb = vec2(stirred(rest + vec2(cell.x, 0.0)).r - stirred(rest - vec2(cell.x, 0.0)).r, stirred(rest + vec2(0.0, cell.y)).r - stirred(rest - vec2(0.0, cell.y)).r) / (2.0 * cell);
	here.y += wake.r;
	vec2 away = rest - beast.xz;
	float moved = beast.y * exp(-0.16 * max(length(away) - 7.0, 0.0));
	float shore = -0.4 - coast(rest);
	if (shore < -0.35 && rest.y > TIPS - 1.5) {
		discard;
	}
	shore = rest.y > TIPS - 1.5 ? shore : max(abs(shore), 0.5);
	vec2 flow = vec2(0.5, 0.25) + normalize(away + 0.001) * moved * 1.6 - climb * 0.4 + vec2(0.35 * sin(rest.y * 0.3), 0.8 * sin(clock * 0.9 + rest.x * 0.2)) * exp(-shore * 0.35);

	float far = smoothstep(14.0, 40.0, length(VERTEX));
	vec2 dance = grain(rest, flow);
	vec2 fine = dance * (0.16 + 0.14 * far + 0.3 * moved + 0.25 * clamp(wake.b, 0.0, 1.0));
	vec3 up = normalize(normalize(cross(back, right)) * vec3(calm, 1.0, calm) - vec3(climb.x, 0.0, climb.y) + vec3(fine.x, 0.0, fine.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	vec2 tilt = NORMAL.xy - (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy;

	float path;
	float deep;
	vec3 under;
	vec3 scene = beneath(SCREEN_UV, VERTEX, tilt, 0.075, 1.2 * moved, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, path, deep, under);
	vec4 below = stirred(under.xz);
	float focus = below.r * 4.0 - stirred(under.xz + vec2(cell.x * 2.0, 0.0)).r - stirred(under.xz - vec2(cell.x * 2.0, 0.0)).r - stirred(under.xz + vec2(0.0, cell.y * 2.0)).r - stirred(under.xz - vec2(0.0, cell.y * 2.0)).r;
	float lit = caustic(under.xz + under.y * sun.xz / sun.y) + clamp(focus * 6.0, -0.4, 1.6);
	scene *= 1.0 + (lit * mix(1.15, 2.1, far) - 0.25) * exp(-deep * 0.1) * smoothstep(0.0, 0.5, deep);
	vec3 clear = exp(-path * EXTINCTION);

	float edge = max(VERTEX.z - view_at(SCREEN_UV, INV_PROJECTION_MATRIX).z, 0.0);
	float touch_ = 1.0 - smoothstep(0.0, mix(0.9, 1.6, far), edge);
	float wash = 1.0 - smoothstep(0.0, 1.1 + 0.6 * sin(clock * 0.9 + rest.x * 0.35) + 0.4 * sin(clock * 0.53 - rest.x * 0.17), shore);
	float thick = max(max(touch_ * 0.95, wash * 0.8), clamp(wake.b * 0.95, 0.0, 0.72));
	thick = max(thick, smoothstep(0.3, 0.8, here.y) * 0.8);
	float foam = lather(rest + here.xz, flow, thick) * 0.92;
	foam = max(foam, smoothstep(0.13, 0.03, edge) * 0.85);

	float shine = fresnel(NORMAL, VIEW);
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	float behind = pow(max(dot(view, normalize(sun * vec3(1.0, 0.25, 1.0))), 0.0), 3.0);
	float thin = smoothstep(0.02, 0.5, here.y) * behind + 0.25 * smoothstep(-0.05, 0.2, here.y);
	vec3 murk = mix(DEEP, SHALLOW, clamp(exp(-deep * 0.28) + 0.8 * clamp(wake.b, 0.0, 1.0), 0.0, 1.0));
	vec3 body = scene * clear + murk * (1.0 - clear.g) + vec3(0.05, 0.3, 0.26) * thin;
	body = mix(vec3(dot(body, vec3(0.3, 0.6, 0.1))), body, 1.0 + 0.45 * far) * clamp(1.0 + mix(0.8, 2.6, far) * dot(up.xz, sun.xz), 0.45, 1.9);
	vec3 sky = mirrored(rest, up.xz);
	float glint = smoothstep(0.995, 0.9995, dot(normalize(up + vec3(dance.x, 0.0, dance.y) * 0.9), normalize(sun - view)));
	ALBEDO = vec3(0.6, 0.66, 0.66) * foam;
	EMISSION = (mix(body, sky, shine) + glint * far * vec3(1.3, 1.25, 1.1)) * (1.0 - foam);
	float mist = 0.95 * smoothstep(48.0, 100.0, length(VERTEX));
	ALBEDO *= 1.0 - mist;
	EMISSION = mix(EMISSION, haze, mist);
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	ROUGHNESS = mix(0.09, 0.9, foam);
	SPECULAR = mix(0.32, 0.1, foam);
}
