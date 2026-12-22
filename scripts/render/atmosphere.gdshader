// 画面全体の明るさ（Atmosphere）。描いた世界にかけ算で重ねる。
// - 雲の影：ワールドに貼りついたゆっくり流れる雲の影（外の地方）
// - 暗さと明かり：溶岩・廃城・塔の地方は暗く、たき火・炎・溶岩・主人公のまわりだけ明るい
// - 画面のふちを少し暗くする
shader_type canvas_item;
render_mode blend_mul, unshaded;

uniform vec2 focus = vec2(0.0);
uniform float focus_height = 0.0;
uniform float cam_scale = 1.0;
uniform float angle = 0.0;
uniform float time = 0.0;
uniform float clouds = 0.0;
uniform float ambient = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 light_color : source_color = vec3(1.0, 0.84, 0.6);
uniform int light_count = 0;
uniform vec4 lights[16];
uniform vec4 light_worlds[16];
uniform sampler2D occ_tex : filter_nearest, hint_default_black;
uniform vec2 occ_cells = vec2(1.0);
uniform float occ_height_range = 16.0;
uniform float vignette = 0.22;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

vec2 rot_v(vec2 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(v.x * c - v.y * s, v.x * s + v.y * c);
}

float occluder_vis(vec2 w_xy, float frag_z, vec4 lw) {
	if (occ_cells.x <= 1.5 || lw.w <= 0.01) {
		return 1.0;
	}
	float dist = distance(w_xy, lw.xy);
	if (dist < 0.45) {
		return 1.0;
	}
	float vis = 1.0;
	for (int k = 1; k < 12; k++) {
		float t = float(k) / 12.0;
		vec2 p = mix(w_xy, lw.xy, t);
		if (p.x < 0.0 || p.y < 0.0 || p.x >= occ_cells.x || p.y >= occ_cells.y) {
			continue;
		}
		float h = texture(occ_tex, p / occ_cells).r * occ_height_range;
		float ray_z = mix(frag_z, lw.z, t);
		if (h > ray_z + 0.55) {
			vis = min(vis, mix(0.24, 1.0, smoothstep(0.0, 0.35, t * (1.0 - t) * 4.0) * 0.25));
			break;
		}
	}
	return vis;
}

void fragment() {
	vec2 px = SCREEN_UV * vec2(320.0, 180.0);
	vec2 rel = (px - vec2(160.0, 90.0)) / max(cam_scale, 0.01);
	vec2 world = focus + rot_v(rel, angle);
	vec2 w_xy = world / 16.0;
	float frag_z = focus_height / 8.0;
	if (occ_cells.x > 1.5 && w_xy.x >= 0.0 && w_xy.y >= 0.0 && w_xy.x < occ_cells.x && w_xy.y < occ_cells.y) {
		vec4 occ = texture(occ_tex, w_xy / occ_cells);
		float gz = occ.a * occ_height_range;
		if (occ.g > 0.0) {
			vec2 rel_g = rel + vec2(0.0, gz * 8.0 - focus_height);
			vec2 c_g = (focus + rot_v(rel_g, angle)) / 16.0;
			if (c_g.x >= 0.0 && c_g.y >= 0.0 && c_g.x < occ_cells.x && c_g.y < occ_cells.y) {
				float gz2 = texture(occ_tex, c_g / occ_cells).a * occ_height_range;
				if (abs(gz2 - gz) < 1.2) {
					w_xy = c_g;
					gz = gz2;
				}
			}
			frag_z = gz;
		}
	}
	float cloud = 1.0;
	if (clouds > 0.0) {
		vec2 w = world / 210.0 + vec2(time * 0.014, time * 0.005);
		float n = noise(w) * 0.62 + noise(w * 2.13 + vec2(3.7, 1.3)) * 0.28 + noise(w * 4.7 + vec2(9.1, 4.2)) * 0.1;
		cloud = 1.0 - clouds * smoothstep(0.4, 0.6, n);
	}
	vec3 col = tint * ambient;
	float lit = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= light_count) {
			break;
		}
		vec4 l = lights[i];
		float d = distance(px, l.xy);
		float att = l.w * (1.0 - smoothstep(l.z * 0.2, l.z, d));
		if (att > 0.001) {
			att *= occluder_vis(w_xy, frag_z, light_worlds[i]);
		}
		lit += att;
	}
	col = max(col, light_color * clamp(lit, 0.0, 1.0));
	float v = 1.0 - vignette * smoothstep(0.42, 0.95, length((SCREEN_UV - 0.5) * vec2(1.7, 1.0)));
	COLOR = vec4(col * cloud * v, 1.0);
}
