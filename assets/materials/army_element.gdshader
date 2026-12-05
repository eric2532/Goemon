shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform sampler2D anchors : filter_nearest, repeat_disable;
uniform float columns = 8.0;
uniform float rows = 2.0;
uniform float frames = 13.0;
uniform float fps = 19.607843;
uniform float pixel_size = 0.1;
uniform float opacity = 1.0;
uniform bool looping = false;
uniform bool upright = false;
uniform bool casting = false;
uniform vec4 cast_colors[4];
varying flat vec2 frame_opacity;
varying flat vec4 element_color;

void vertex() {
 float frame = floor(INSTANCE_CUSTOM.x * fps + 0.00001);
 frame = looping ? mod(frame, frames) : min(frame, frames - 1.0);
 vec2 anchor = texture(anchors, vec2((frame + 0.5) / frames, 0.5)).rg;
 vec3 right = INV_VIEW_MATRIX[0].xyz;
 vec3 up = INV_VIEW_MATRIX[1].xyz;
 if (upright) { right = normalize(vec3(right.x, 0.0, right.z)); up = vec3(0.0, 1.0, 0.0); }
 if (anchor.y > 0.5) { right = vec3(1.0, 0.0, 0.0); up = vec3(0.0, 0.0, 1.0); }
 vec3 back = normalize(cross(right, up));
 MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right,0.0),vec4(up,0.0),vec4(back,0.0),MODEL_MATRIX[3]);
 VERTEX.y += anchor.x * pixel_size;
 frame_opacity = vec2(frame, INSTANCE_CUSTOM.y * opacity);
 element_color = casting ? cast_colors[clamp(int(INSTANCE_CUSTOM.z) - 1, 0, 3)] : vec4(1.0);
}

void fragment() {
 vec2 atlas_size = vec2(textureSize(atlas, 0));
 vec2 frame_size = atlas_size / vec2(columns, rows);
 vec2 cell = vec2(mod(frame_opacity.x, columns), floor(frame_opacity.x / columns));
 vec2 texel = UV * (frame_size - 1.0) + cell * frame_size + vec2(0.5);
 vec4 source = texture(atlas, texel / atlas_size);
 ALBEDO = source.rgb * element_color.rgb;
 ALPHA = source.a * frame_opacity.y * element_color.a;
}
