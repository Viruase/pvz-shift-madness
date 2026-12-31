shader_type spatial;
render_mode vertex_lighting, diffuse_lambert, specular_disabled, shadows_disabled, cull_disabled;

uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float snap_steps = 150.0;

varying vec2 affine_uv;
varying float affine_w;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (clip.w > 0.08) {
		vec2 ndc = clip.xy / clip.w;
		ndc = floor(ndc * snap_steps + vec2(0.5)) / snap_steps;
		clip.xy = ndc * clip.w;
	}
	POSITION = clip;
	affine_uv = UV * clip.w;
	affine_w = clip.w;
}

void fragment() {
	vec2 retro_uv = affine_uv / affine_w;
	vec4 texel = texture(albedo_texture, retro_uv);
	ALBEDO = texel.rgb * tint.rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
