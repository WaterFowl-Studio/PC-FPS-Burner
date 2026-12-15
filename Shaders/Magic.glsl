#define T iTime

vec2 hash22(vec2 p){
	vec3 p3 = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
    p3 += dot(p3, p3.yzx+33.33);
    return fract((p3.xx+p3.yz)*p3.zy);
}


// IQ's extrusion formula with rounding factor.
float opExtrusionS(in float sdf, in float pz, in float h, in float rf){
    
  // Slight rounding. A little nicer, but slower.
  vec2 w = vec2(sdf, abs(pz) - h) + rf;
  return min(max(w.x, w.y), 0.) + length(max(w, 0.)) - rf;
}

vec2 cellId_global = vec2(0);
float map_2d(vec2 uv){
  cellId_global = vec2(0); // 在raymarch每次迭代中重置格子Id信息
  // 左右边界
  vec2 r = vec2(20.),
  l = -r;

  for(float i=0.;i<4.;i++){
    vec2 h = hash22(cellId_global+vec2(0.,1.7));
    h = sin(h*91.36 + T*.3)*.5+.5;
    vec2 split = mix(l,r,h*.7+.2);

    if(uv.x < split.x){   // 当前像素在分割线左侧
      cellId_global.x -= 1.;     // 格子id.x减去1
      r.x = split.x;      // 那么当前像素的格子的右边界应该是分割线的x
    }else{
      cellId_global.x += 1.;
      l.x = split.x;
    }

    if(uv.y < split.y){
      cellId_global.y -= 1.;
      r.y = split.y;
    }else{
      cellId_global.y += 1.;
      l.y = split.y;
    }
  }


  vec2 edge = min(uv-l,r-uv);
  float e = min(edge.x, edge.y);
  return e;
}


float map(vec3 p){
  float d = opExtrusionS(-map_2d(p.xy) + .1, p.z, 2., .02);
  return d;
}



vec3 getNormal(vec3 p){
  vec2 e = vec2(0.02, 0.);
  float dx = map(p+e.xyy)-map(p-e.xyy);
  float dy = map(p+e.yxy)-map(p-e.yxy);
  float dz = map(p+e.yyx)-map(p-e.yyx);
  return normalize(vec3(dx,dy,dz));
}

float zFar = 30.;
float raymarch(vec3 ro, vec3 rd){
  float z = 4.;
  for(float i=0.;i<30.;i++){
    vec3 p = ro + rd * z;
    float d = map(p);
    z += d;

    if(abs(d)<.02 || z > zFar){
      break;
    }
  }
  return z;
}

void mainImage(out vec4 O, in vec2 I){
  vec2 R = iResolution.xy;
  vec2 uv = (I*2.-R)/R.y;
  O.rgb *= 0.;

  // O.rgb += map_2d(uv*10.);
  // return;


  vec3 ro = vec3(0,0,-13);
  vec3 rd = normalize(vec3(uv, 1));

  // vec3 ro = vec3(0,0,-10);
  // vec3 tar = vec3(0);
  // vec3 forward = normalize(tar - ro);
  // vec3 right = normalize(cross(vec3(0,1,0), forward));
  // vec3 up = normalize(cross(forward, right));
  // mat3 cameraMat = mat3(right, up, forward);
  // float FOV = 1.;
  // vec3 rd = normalize(cameraMat * normalize(vec3(uv, 1. / FOV)));


  float z = raymarch(ro, rd);
  vec2 cellId = cellId_global;
  vec3 col = sin(vec3(5,3,2)+iTime+dot(cellId, vec2(2.)))*.5+.5;
  vec3 p = ro + rd * z;

  vec3 V = normalize(ro-p);
  vec3 N = getNormal(p);
  vec3 L = vec3(cos(iTime)*10., sin(iTime)*10., -10) - p;
  float L_dist = length(L);
  L = L / max(0.01, L_dist);
  vec3 H = normalize(L+V);

  float diff = max(0.,dot(N, L));
  float specular = pow(max(0.,dot(N, H)), 10.); 

  O.rgb += diff * col + specular*.3;
}
