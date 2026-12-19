shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D actor_mask : source_color, repeat_disable, filter_linear;
uniform vec4 actor_rect = vec4(0.0);
uniform float strength = 0.0;
uniform float contraction = 0.0;
void fragment() {
    vec2 center = actor_rect.z > 0.0 ? actor_rect.xy + actor_rect.zw * 0.5 : vec2(0.5);
    vec2 ray = center - SCREEN_UV;
    vec3 original = texture(scene, SCREEN_UV).rgb;
    vec3 radial = original * 0.40;
    radial += texture(scene, SCREEN_UV + ray * contraction * 0.25).rgb * 0.24;
    radial += texture(scene, SCREEN_UV + ray * contraction * 0.50).rgb * 0.18;
    radial += texture(scene, SCREEN_UV + ray * contraction * 0.75).rgb * 0.12;
    radial += texture(scene, SCREEN_UV + ray * contraction).rgb * 0.06;
    float gray = dot(radial, vec3(0.2126, 0.7152, 0.0722));
    vec3 stopped = vec3(gray) * vec3(0.90, 0.94, 1.0);
    float preserved = 0.0;
    if (actor_rect.z > 0.0 && actor_rect.w > 0.0) {
        vec2 local_uv = (SCREEN_UV - actor_rect.xy) / actor_rect.zw;
        if (all(greaterThanEqual(local_uv, vec2(0.0))) && all(lessThanEqual(local_uv, vec2(1.0)))) {
            preserved = smoothstep(0.04, 0.92, texture(actor_mask, local_uv).a);
        }
    }
    COLOR = vec4(mix(original, stopped, strength * (1.0 - preserved)), 1.0);
}
