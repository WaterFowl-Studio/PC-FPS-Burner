const int MAX_ITER = 1000;
const float MAX_DIST = 9.0;
const float EPSILON = 0.001;

const float pi = 3.14159;
const float inf = 1.f / 0.f;

#define CUBE_AXIS_COUNT       4
#define CUBE_HALF_SIZE        (CUBE_SIZE / 2.f)
#define CUBE_BORDER_HALF_SIZE (0.1f / float(CUBE_AXIS_COUNT * CUBE_AXIS_COUNT + 1))
#define CUBE_SIZE             ((2.f - CUBE_BORDER_HALF_SIZE) / float(CUBE_AXIS_COUNT * CUBE_AXIS_COUNT + 1))
#define CUBE_AXIS_OFFSET      (CUBE_SIZE * float(CUBE_AXIS_COUNT) + CUBE_BORDER_HALF_SIZE)
#define SELECTED_SPEED        4.0
#define SELECTED_MAX_OFFSET   (CUBE_HALF_SIZE * 2.f)

//
// these sin functions (mostly ANIM_WAVE) is slowing down the shader.
// in a real application these will be passed in to the shader.
#define ANIM_ROTATION_Y       (is_at_timeline_range(TIMELINE_SPIN_START, TIMELINE_SPIN_END) ? sin(iTime * 1.5) * pi * 2.f : 0.f)
#define ANIM_AXIS             (is_at_timeline_range(TIMELINE_OPEN_START, TIMELINE_OPEN_END) ? (sin(iTime * 2.0 - pi / 2.f) * 0.5 + 0.5) : 1.f)
#define ANIM_WAVE             (is_at_timeline_range(TIMELINE_WAVE_START, TIMELINE_WAVE_END) ? sin(iTime * 8.f + mul(hsv_indices_to_unorm(ivec3(h,s,v), h_count, s_count) * 8.f)) * (sin(smoothstep(TIMELINE_WAVE_START, TIMELINE_WAVE_END, iTime) * (pi * 1.5f)) * 0.5 + 0.5) * 0.04 : 0.f)
#define ANIM_SELECTED         (is_at_timeline_range(TIMELINE_SELECT_START, TIMELINE_SELECT_END) ? 1.f : 0.f)

#define TIMELINE_SPIN_START   0.f
#define TIMELINE_SPIN_END     1.1f
#define TIMELINE_OPEN_START   0.f
#define TIMELINE_OPEN_END     1.5f
#define TIMELINE_WAVE_START   0.75f
#define TIMELINE_WAVE_END     1.6f
#define TIMELINE_SELECT_START 1.3f
#define TIMELINE_SELECT_END   inf

const float cube_half_size = CUBE_HALF_SIZE;
const float cube_size = CUBE_SIZE;
const float cube_border_half_size = CUBE_BORDER_HALF_SIZE;
const float cube_axis_offset = CUBE_AXIS_OFFSET;
const float selected_max_offset = SELECTED_MAX_OFFSET;

float length_sq(vec3 v) { return dot(v, v); }
float sum(vec3 v) { return v.x + v.y + v.z; }
float mul(vec3 v) { return v.x * v.y * v.z; }

float distance_sq_cube(vec3 pos, float size) {
    return length_sq(max(abs(pos) - size, 0.0));
}

float distance_sq_cube_frame(vec3 pos, float size, float width) {
    pos = abs(pos) - size;
    vec3 q = abs(pos + width) - width;

    return min(
        min(
            length_sq(max(vec3(q.x, q.y, pos.z), 0.0)),
            length_sq(max(vec3(q.x, pos.y, q.z), 0.0))
        ),
        length_sq(max(vec3(pos.x, q.y, q.z), 0.0))
    );   
}

mat2 mat2_identity_rotation(float angle)
{
    return mat2(
        cos(angle), -sin(angle),
        sin(angle),  cos(angle)
    );
}

vec3 hsv2rgb(vec3 c) {
    vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
    vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
    return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

bool is_at_timeline_range(float start, float end) {
    float time = iTime;
    return start <= time && time <= end;
}

vec3 hsv_indices_to_unorm(ivec3 hsv, int h_count, int s_count) {
    return vec3(hsv) / vec3(max(h_count - 1, 1), max(s_count - 1, 1), CUBE_AXIS_COUNT - 1);
}

float scale = 1.0;
vec4 distance_cubes(
    vec3 ray_sample_pos,
    vec3 is_split_axis_v3,
    ivec3 selected_color_idx,
    float offset_ratio
) {
    //
    // rotate the sample position towards local space of the cube
    ray_sample_pos.yz *= mat2_identity_rotation(pi / 5.0);
    ray_sample_pos.xz *= mat2_identity_rotation(pi / 4.f + ANIM_ROTATION_Y);
    
    vec4 last_dist_sq = vec4(vec3(0.f), 99999.f);
    vec3 pos;
    
    for (int v = 0; v < CUBE_AXIS_COUNT; v += 1) {
        int s_count = v + 1;
        vec3 split_axis_offset = is_split_axis_v3 * (float(s_count) * cube_size) + cube_size;
    
        for (int s = 0; s < s_count; s += 1) {
            
            int h_count = max(s * 6, 1);
            float h_step = 2.f * pi / float(h_count);
            for (int h = 0; h < h_count; h += 1) {
                pos.xz = vec2(s) * mat2_identity_rotation(float(h) * h_step);
                pos.y = float(v);

                //
                // 0.f or 1.f if this cube is selected
                float is_selected_f = float(all(equal(selected_color_idx, ivec3(h, s, v))));
                
                //
                // calculate the selected offset if the cube is selected
                vec3 selected_offset = is_selected_f * is_split_axis_v3 * selected_max_offset * offset_ratio * ANIM_SELECTED;
                
                //
                // the offset of the cube on the split axis
                vec3 cube_split_axis_offset = pos * split_axis_offset;
                
                //
                // apply the wave and slow the demo down :/
                cube_split_axis_offset.y += ANIM_WAVE;
                cube_split_axis_offset.y -= (float(CUBE_AXIS_COUNT) * 0.01) + ANIM_AXIS * 0.5 + 0.5;
                
                //
                // bring the sample position in to local space of this cube
                vec3 local_sample_pos = ray_sample_pos + cube_split_axis_offset + selected_offset;
        		
                float next_dist_sq = distance_sq_cube(local_sample_pos, cube_half_size) * scale;
                if (next_dist_sq < last_dist_sq.w) {
                    vec3 color = hsv2rgb(hsv_indices_to_unorm(ivec3(h, s, v), h_count, s_count));
                    float frame_dist_sq = distance_sq_cube_frame(local_sample_pos, cube_half_size, cube_border_half_size) * scale;
                    if (frame_dist_sq < next_dist_sq) {
                        //
                        // we hit the frame of the cube
                        float grey = sum((1.f - color) / 3.f);
                        grey += is_selected_f * sin(iTime * SELECTED_SPEED) * ANIM_SELECTED;
                        last_dist_sq = vec4(vec3(grey), next_dist_sq);
                     } else {
                        //
                        // we hit the cube
                        last_dist_sq = vec4(color, next_dist_sq);
                    }
                }
            }
        }
    }
    
    last_dist_sq.w = sqrt(last_dist_sq.w);
    return last_dist_sq;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    
    // a value from -1.f to 1.f
    vec2 screen_pos = (2.0 * fragCoord - iResolution.xy) / iResolution.y;
    
    vec3 world_up = vec3(0.0, -1.0, 0.0);
    
	vec3 camera_pos = vec3(0.0, 0.0, 1.0);
    vec3 camera_target = vec3(0.0, 0.0, 0.0);
    vec3 camera_dir = normalize(camera_target - camera_pos);
    vec3 camera_right = cross(camera_dir, world_up);
    vec3 camera_up = cross(camera_right, camera_dir);
    
    vec3 ray_sample_pos
        = camera_pos
        + (screen_pos.x * camera_right)
        + (screen_pos.y * camera_up)
        ;
    vec3 ray_dir = normalize(camera_dir);
    
    float total_dist = 0.0;
    vec4 dist = vec4(0.0, 0.0, 0.0, EPSILON);  
    
    ivec3 selected_color_idx = ivec3(0, 0, 2);
    
    vec3 axis = vec3(0.0, 1.0, 0.0) * ANIM_AXIS;
    
    float offset_ratio = sin(iTime * SELECTED_SPEED) * 0.5 + 0.5;
    
    for (int i = 0; i < MAX_ITER; i += 1) {
        if (dist.w < EPSILON || total_dist > MAX_DIST) {
            break;
        }
        
        dist = distance_cubes(
            ray_sample_pos,
            axis,
            selected_color_idx,
            offset_ratio
        );
        total_dist += dist.w;
        ray_sample_pos += dist.w * ray_dir;
    }
 
    vec3 color = vec3(0.f);
    if (dist.w < EPSILON) {   
        color = dist.rgb;
    }

    fragColor = vec4(color, 1.0);
}
