float map_box( in vec3 ro, in vec3 rd, vec3 boxSize) 
{
    vec3 m = 1.0/rd;
    vec3 n = m*ro;
    vec3 k = abs(m)*boxSize;
    vec3 t1 = -n - k;
    vec3 t2 = -n + k;
    float tN = max( max( t1.x, t1.y ), t1.z );
    float tF = min( min( t2.x, t2.y ), t2.z );
    if( tN>tF || tF<0.0) return -1.0;
    return tN;
}


mat2 rot2D(float ang) {
    float c = cos(ang);
    float s = sin(ang);
    return mat2(c, -s, s, c);
}

float sdBox( vec3 p, vec3 b )
{
	vec3 q = p - b;
	return length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0);
}

float sdBoxFrame( vec3 p, vec3 b, float e )
{
       p = p - b;
  vec3 q = abs(p+e)-e;
  return min(min(
      length(max(vec3(p.x,q.y,q.z),0.0))+min(max(p.x,max(q.y,q.z)),0.0),
      length(max(vec3(q.x,p.y,q.z),0.0))+min(max(q.x,max(p.y,q.z)),0.0)),
      length(max(vec3(q.x,q.y,p.z),0.0))+min(max(q.x,max(q.y,p.z)),0.0));
}

vec2 map(vec3 point)
{
	vec3 diag_point = point - vec3(0.5);
	vec3 diagonal = diag_point.xyz - diag_point.yzx;
	float diagonal_frame = min(min(min(length(diag_point.xy), length(diag_point.xz)), length(diag_point.zy)), sqrt(dot(diagonal, diagonal) / 3.)) - 0.01;
    float box_frame = sdBoxFrame(point, vec3(0.26), 0.005) - .005;
    
    float frame = min(box_frame, diagonal_frame);
    float box = sdBox(point, vec3(0.25));

    if(box < frame) return vec2(box, 1);
    return vec2(frame, 0);
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{

    vec2 uv = (2. * fragCoord - iResolution.xy) / iResolution.y;
    vec3 ro = vec3(0,0,-3);
    ro.yz *= rot2D(iTime * 0.2);
    ro.xz *= rot2D(iTime * 0.5);
    ro.xy *= rot2D(iTime);
    
    vec3 rd = normalize(vec3(uv, 2.5));
    rd.yz *= rot2D(iTime * 0.2);
    rd.xz *= rot2D(iTime * 0.5);
    rd.xy *= rot2D(iTime);
    
    vec3 glow_col = vec3(0.,0.65,0.69);
    
    float t = sin(iTime * 2.);
    
    float box_intersect = map_box(ro, rd, vec3(.5));
    float max_steps = 100.;
    int max_reflects = int(smoothstep(-0.6, 0.6, sin(iTime)) * 5.);
    int reflects = 0;
    vec3 col = glow_col * (0.02 * float(max_reflects));
    
    vec3 point = ro + rd * box_intersect;
    
    
    if (box_intersect > 0.)
    {
        col = glow_col;
        
        float total_dist = 0.0;
        
        for (float i = 1.; i <= max_steps; i++)
        {
            vec3 map_point = abs(point - round(point));
            vec2 hit = map(map_point);
            float dist = hit.x;
            col.rgb += glow_col * exp(-dist * 16.0 * float(6-max_reflects)) * exp(-0.4 * total_dist);
           
           if (dist <= 0.002)
           {
                if(hit.y == 0.|| reflects == max_reflects) break;
                
                rd = reflect(rd, step(map_point.yzx, map_point.xyz) * step(map_point.zxy, map_point.xyz));
                glow_col = vec3(1.) - (glow_col);
                dist = max(0.05, dist);
                reflects += 1;
            }

            point += dist * rd;
            total_dist += dist;
        }
        col *= 0.1;
    }
    fragColor = vec4(col, 1.);
}
