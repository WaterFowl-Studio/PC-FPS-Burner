// Kelvinlet stripes: click and drag to pull the paint 
const vec3 INK   = vec3(0.08, 0.10, 0.24);
const vec3 CORAL = vec3(0.95, 0.40, 0.33);
const vec3 SAND  = vec3(0.97, 0.91, 0.78);

const int   AA  = 2;      // antialias
const float EPS = 0.18;   // brush radius
const float NU  = 0.45;   // 0.5 = incompressible

// rings: 3 colors, repeating
vec3 paintRings(vec2 q)
{
    float d = length(q - vec2(0.9, 0.5));
    float t = fract(d * 5.0);
    vec3 col = INK;
    if (t > 0.33) col = CORAL;
    if (t > 0.66) col = SAND;
    return col;
}

// Kelvinlet
vec2 kelvinlet(vec2 r, vec2 f)
{
    float a  = 1.0;
    float b  = a / (4.0 * (1.0 - NU));
    float re = sqrt(dot(r, r) + EPS * EPS);
    vec2 u = ((a - b) / re) * f
           + (b / (re * re * re)) * r * dot(r, f)
           + (0.5 * a * EPS * EPS / (re * re * re)) * f;
    return u * EPS / (1.5 * a - b);        
}

vec3 pattern(vec2 fragCoord)
{
    vec2 p = fragCoord / iResolution.y;    // y from 0 to 1

    vec2 a, b;                             // brush: starts at a, dragged to b
    if (iMouse.z > 0.0) {
        a = iMouse.zw / iResolution.y;
        b = iMouse.xy / iResolution.y;
    } else {                                 // idle demo: brush circles on its own
        a = vec2(0.9, 0.5) + 0.15 * vec2(cos(iTime), sin(iTime));
        b = vec2(0.9, 0.5) + 0.45 * vec2(cos(iTime + 1.0), sin(iTime + 1.0));
    }

    // reverse lookup: this pixel's paint was at p - u(p) before the drag
    p -= kelvinlet(p - b, b - a);

    return paintRings(p);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec3 sum = vec3(0.0);
    for (int i = 0; i < AA; i++)
    for (int j = 0; j < AA; j++)
    {
        vec2 offset = (vec2(i, j) + 0.5) / float(AA) - 0.5;
        sum += pattern(fragCoord + offset);
    }
    fragColor = vec4(sum / float(AA * AA), 1.0);
}
