#define ROWS 64.0                              

const vec3 RAIN_COL = vec3(0.62, 0.35, 1.00);  
const vec3 EDGE_COL = vec3(1.00, 0.55, 0.95); 
const vec3 HEAD_COL = vec3(0.95, 0.85, 1.00);  
const vec3 BG       = vec3(0.020, 0.010, 0.040);


const vec3 EYE_LOW  = vec3(0.42, 0.43, 0.50);  
const vec3 EYE_MID  = vec3(1.00, 0.48, 0.14);  
const vec3 EYE_HIGH = vec3(1.00, 0.94, 0.86);  
const vec3 EYE_IRIS = vec3(1.00, 0.62, 0.25);  


const float CYC = 22.5;
const float B0  = 2.0;      
const float D0  = 16.5;     
const float BLINK1 = 12.8;  
const float BLINK2 = 15.0;   


const int FONT[10] = int[10](
  0x7B6F, 0x2C97, 0x73E7, 0x73CF, 0x5BC9,
  0x79CF, 0x79EF, 0x7249, 0x7BEF, 0x7BCF
);

const int DENS[10] = int[10](7, 1, 4, 2, 3, 5, 6, 9, 0, 8);

float hash21(vec2 p){
  return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float glyph(int d, vec2 loc){
  vec2 g = (loc - vec2(0.15, 0.10)) / vec2(0.70, 0.80);
  if(g.x < 0.0 || g.x >= 1.0 || g.y < 0.0 || g.y >= 1.0) return 0.0;
  int c = int(g.x * 3.0);
  int r = int(g.y * 5.0);
  int pos = r * 3 + (2 - c);
  return float((FONT[d] >> pos) & 1);
}


vec3 eyeField(vec2 p, float o){
  float u = clamp(p.x / 1.70, -1.0, 1.0);
  float prof = pow(max(1.0 - u * u, 0.0), 0.85);
  float up0 = 0.88 * prof * (1.0 + 0.10 * u);                
  float lo0 = -0.66 * prof * (1.0 - 0.10 * u);                
  float low = lo0 + 0.12 * prof * (1.0 - o);
  float upp = mix(low, up0, o);                               
  float dUp = upp - p.y;                                      
  float dLo = p.y - low;
  bool inside = (abs(p.x) < 1.70) && dUp > 0.0 && dLo > 0.0;

  float lum = 0.30, iris = 0.0, spec = 0.0;

  if(inside){
 
    float sc = 0.95 - 0.48 * smoothstep(0.35, 1.0, abs(u));
    sc *= 0.50 + 0.50 * smoothstep(0.0, 0.20, dUp);
    sc *= 0.70 + 0.30 * smoothstep(0.0, 0.08, dLo);
    lum = sc;

    vec2 c = vec2(0.04 + 0.04 * sin(iTime * 0.5), 0.02 + 0.03 * cos(iTime * 0.37));
    vec2 d = p - c;
    float r = length(d);
    float a = atan(d.y, d.x);
    float R = 0.68;
    float im = 1.0 - smoothstep(R - 0.025, R, r);
    float fib = 0.5 + 0.25 * sin(a * 31.0 + 4.0 * sin(a * 3.0 + r * 7.0))
                    + 0.25 * sin(a * 53.0 - r * 11.0 + 2.5 * sin(a * 7.0));
    float il = 0.35 + 0.50 * fib;
    il *= 1.0 - 0.75 * smoothstep(R - 0.18, R, r);           
    float cz = (r - 0.30) / 0.05;
    il += 0.35 * exp(-cz * cz);                                
    il *= 0.45 + 0.55 * smoothstep(0.0, 0.30, dUp);            
    float pr = 0.22 + 0.028 * sin(iTime * 0.8);               
    float pm = 1.0 - smoothstep(pr - 0.015, pr, r);
    il = mix(il, 0.02, pm);
    lum = mix(lum, il, im);
    iris = im * (1.0 - pm);


    vec2 q1 = d - vec2(-0.20, 0.22);
    vec2 q2 = d - vec2(0.16, -0.20);
    spec = exp(-dot(q1, q1) / 0.0030) + 0.5 * exp(-dot(q2, q2) / 0.0012);
    spec *= smoothstep(0.0, 0.05, dUp);
    lum = max(lum, min(spec, 1.0));


    lum = mix(lum, 0.85, smoothstep(0.035, 0.0, dLo) * 0.6);
    lum += 0.30 * smoothstep(-0.78, -0.97, u);
  } else {
  
    float aboveLid = p.y - upp;
    float creaseY = up0 + 0.20;
    float sk = 0.27;
    sk -= 0.08 * smoothstep(0.0, 0.5, aboveLid);
    sk -= 0.08 * smoothstep(0.75, 1.0, p.y);                
    sk += 0.05 * smoothstep(0.3, 0.0, low - p.y);           
    sk -= 0.06 * smoothstep(1.3, 1.9, abs(p.x));
    sk *= 1.0 - 0.65 * smoothstep(0.022, 0.0, abs(p.y - creaseY)) * step(0.0, aboveLid);
    lum = sk;

    
    float L = 0.17 * pow(max(prof, 0.0), 0.5);
    float aL = aboveLid;
    if(aL > 0.0 && aL < L && abs(p.x) < 1.70){
      float phase = p.x * 42.0 + aL * 20.0 * u;
      float w = 0.16 * (1.0 - aL / L);
      float lash = step(abs(fract(phase) - 0.5), w);
      lum = mix(lum, 0.03, lash);
    }
    lum *= 1.0 - 0.7 * smoothstep(0.03, 0.0, aL) * step(0.0, aL) * step(abs(p.x), 1.70);   

    float bL = low - p.y;
    float Lb = 0.08 * pow(max(prof, 0.0), 0.5);
    if(bL > 0.0 && bL < Lb && abs(p.x) < 1.70){
      float ph2 = p.x * 30.0 - bL * 14.0 * u;
      float w2 = 0.12 * (1.0 - bL / Lb);
      lum = mix(lum, 0.06, step(abs(fract(ph2) - 0.5), w2));
    }
  }
  return vec3(clamp(lum, 0.0, 1.0), iris, spec);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord){
  vec2 cs  = vec2(0.6, 1.0) * iResolution.y / ROWS;
  vec2 q   = fragCoord / cs;
  vec2 id  = floor(q);
  vec2 loc = fract(q);
  float rowTop = ROWS - 1.0 - id.y;                
  vec2 p = ((id + 0.5) * cs - 0.5 * iResolution.xy) / (0.5 * iResolution.y);


  float ch  = hash21(vec2(id.x, 3.0));
  float ch2 = hash21(vec2(id.x, 8.0));
  float spd = mix(5.0, 14.0, ch);
  float len = mix(6.0, 20.0, ch2);
  float cyc = ROWS + 2.0 * len;
  float tt  = iTime * spd + ch * 200.0;
  float act = step(0.35, hash21(vec2(id.x, floor(tt / cyc) + 11.0)));
  float dr  = mod(tt, cyc) - rowTop;
  float rain = (dr >= 0.0 ? exp(-dr * 3.0 / len) : 0.0);
  float rtip = step(0.0, dr) * step(dr, 1.0);
  rain *= act;
  rtip *= act;

  float cellH = hash21(id);
  float tIdx  = floor(iTime * 3.0 + cellH * 37.0);
  float hD    = hash21(id * 1.31 + vec2(tIdx, tIdx * 0.37 + 5.0));
  int dRain = clamp(int(floor(hD * 10.0)), 0, 9);


  float tc = mod(iTime, CYC);
  float colStart = hash21(vec2(id.x, 21.0)) * 2.5;
  float colSpd   = mix(9.0, 22.0, hash21(vec2(id.x, 22.0)));
  float buildFront  = (tc - B0 - colStart) * colSpd;          
  float vanishFront = (tc - D0 - hash21(vec2(id.x, 23.0))) * mix(18.0, 40.0, hash21(vec2(id.x, 24.0)));
  bool rev = (rowTop < buildFront) && (rowTop >= vanishFront);

 
  float x1 = tc - BLINK1, x2 = tc - BLINK2;
  float b1 = smoothstep(0.0, 0.10, x1) * (1.0 - smoothstep(0.16, 0.40, x1));
  float b2 = smoothstep(0.0, 0.10, x2) * (1.0 - smoothstep(0.16, 0.40, x2));
  float o = 1.0 - max(b1, b2);

  vec3 col = BG;

  if(rev){
    vec3 ef = eyeField(p, o);
    float lum = ef.x;
    
    float k = clamp(lum * 10.0 + (hD - 0.5) * 2.4, 0.0, 9.99);
    int dEye = DENS[int(k)];
    float g = glyph(dEye, loc);

    float behind = buildFront - rowTop;                      
    float flash  = (behind < 1.5 ? 1.0 : 0.0) + 1.2 * exp(-behind * 0.5);
    float gone   = rowTop - vanishFront;
    float vflash = (gone < 1.5 ? 1.0 : 0.0);

    float bEye = 0.07 + 0.93 * pow(lum, 1.25) + 0.30 * rain;
    vec3 eyeCol = mix(EYE_LOW, EYE_MID, smoothstep(0.10, 0.50, lum));
    eyeCol = mix(eyeCol, EYE_HIGH, smoothstep(0.60, 0.95, lum));
    eyeCol = mix(eyeCol, EYE_IRIS, ef.y * 0.75);

    col += eyeCol * bEye * 0.035;
    col += g * (eyeCol * bEye + EYE_HIGH * clamp(flash * 0.35 + vflash, 0.0, 1.0));
  } else {
    float g = glyph(dRain, loc);
   
    float tipD = buildFront - rowTop;
    float head = (tc < D0 && tipD > -1.0 && tipD < 1.0) ? 1.0 : 0.0;
    col += RAIN_COL * rain * 0.035;
    col += g * (RAIN_COL * rain * 0.75 + HEAD_COL * max(rtip, head));
  }

 
  vec2 uv = fragCoord / iResolution.xy - 0.5;
  col *= 1.0 - 0.8 * dot(uv, uv);

  fragColor = vec4(col, 1.0);
}
