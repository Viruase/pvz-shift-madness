shader_type canvas_item;
render_mode unshaded;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 virtual_resolution = vec2(320.0, 180.0);
uniform float color_steps = 31.0;

void fragment() {
	vec2 pixel = floor(SCREEN_UV * virtual_resolution);
	vec2 pixel_uv = (pixel + vec2(0.5)) / virtual_resolution;
	vec3 color = texture(SCREEN_TEXTURE, pixel_uv).rgb;
	float dither = mod(pixel.x + pixel.y * 2.0, 4.0) / 4.0 - 0.375;
	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(luma), color, 0.90);
	color = floor(color * color_steps + vec3(dither + 0.5)) / color_steps;
	COLOR = vec4(clamp(color, vec3(0.0), vec3(1.0)), 1.0);
}
