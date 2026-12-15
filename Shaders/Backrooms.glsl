// Shadertoy Image shader — no iChannels or external textures.
// Uses the supplied wallpaper, ceiling, and carpet textures.

#define MAX_STEPS 48
#define MAX_DIST  42.0
#define SURF_EPS  0.03

float sdBox(vec3 p, vec3 b)
{
    vec3 q = abs(p) - b;
    return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0);
}

// Smooth, looping route through the connected corridor maze.
vec2 routeNode(int i)
{
    i = (i % 12 + 12) % 12;

    if (i == 0)  return vec2(-12.0, -12.0);
    if (i == 1)  return vec2( -4.0, -12.0);
    if (i == 2)  return vec2(  4.0, -12.0);
    if (i == 3)  return vec2( 12.0, -12.0);
    if (i == 4)  return vec2( 12.0,  -4.0);
    if (i == 5)  return vec2( 12.0,   4.0);
    if (i == 6)  return vec2( 12.0,  12.0);
    if (i == 7)  return vec2(  4.0,  12.0);
    if (i == 8)  return vec2( -4.0,  12.0);
    if (i == 9)  return vec2(-12.0,  12.0);
    if (i == 10) return vec2(-12.0,   4.0);
    return vec2(-12.0, -4.0);
}

vec2 path(float s)
{
    s = mod(s, 12.0);
    int i = int(floor(s));
    float t = fract(s);
    float t2 = t * t;
    float t3 = t2 * t;

    vec2 p0 = routeNode(i - 1);
    vec2 p1 = routeNode(i);
    vec2 p2 = routeNode(i + 1);
    vec2 p3 = routeNode(i + 2);

    return 0.5 * (
        2.0 * p1 +
        (-p0 + p2) * t +
        (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
        (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
    );
}

// One box per side of the loop, plus two central passages.
float sceneDistance(vec3 p)
{
    float d = sdBox(p - vec3( 0.0, 1.6, -12.0), vec3(13.7, 1.6, 1.65));
    d = min(d, sdBox(p - vec3(12.0, 1.6,   0.0), vec3( 1.65, 1.6, 13.7)));
    d = min(d, sdBox(p - vec3( 0.0, 1.6,  12.0), vec3(13.7, 1.6, 1.65)));
    d = min(d, sdBox(p - vec3(-12.0,1.6,   0.0), vec3( 1.65, 1.6, 13.7)));

    d = min(d, sdBox(p - vec3(0.0, 1.6, 0.0), vec3(1.65, 1.6, 13.7)));
    d = min(d, sdBox(p - vec3(0.0, 1.6, 0.0), vec3(13.7, 1.6, 1.65)));

    return d;
}

// Four-sample normal estimate.
vec3 surfaceNormal(vec3 p)
{
    const float e = 0.005;
    vec3 a = vec3( 1.0, -1.0, -1.0);
    vec3 b = vec3(-1.0, -1.0,  1.0);
    vec3 c = vec3(-1.0,  1.0, -1.0);
    vec3 d = vec3( 1.0,  1.0,  1.0);

    return normalize(
        a * sceneDistance(p + e * a) +
        b * sceneDistance(p + e * b) +
        c * sceneDistance(p + e * c) +
        d * sceneDistance(p + e * d)
    );
}

float rayMarch(vec3 ro, vec3 rd, out vec3 hitPos)
{
    float t = 0.0;
    hitPos = ro;

    for (int i = 0; i < MAX_STEPS; i++)
    {
        vec3 p = ro + rd * t;
        float d = sceneDistance(p);

        if (abs(d) < SURF_EPS)
        {
            hitPos = p;
            return t;
        }

        // Camera starts inside the corridor.
        t += clamp(abs(d) * 0.86, 0.05, 1.35);
        if (t > MAX_DIST) break;
    }

    return MAX_DIST;
}

// Supplied wallpaper texture.
vec3 wallpaper(vec2 p)
{
    vec3 b = vec3(.7, .7, .4);
    float w = abs(fract(p.x) - .5);
    return
        fract(w + .7) < .05 ||
        fract(p.x + .1) < .2 && fract(p.y) < .7 ||
        fract(w + .7) > .2 &&
        min(abs(abs(fract(.5 * p.y + 1. * fract(.5 * floor(p.x)) + .8 * w)-.1)-.1),.1)<.06
    ? b - .1 : b;
}

// Supplied ceiling texture.
vec3 ceiling(vec2 p)
{
    vec3 b = vec3(.45, .4, .2);
    p *= vec2(.1, .25);
    p += vec2(2.3, 1.5);
    return (abs(p.x - .525) < .475 && fract(2. * p.y) > .1 && fract(p.y * .4) < .2)
        ? vec3(1)
        : fract(p.x) < .05 || fract(2. * p.y) < .1 ? b : b - .1;
}

// Supplied carpet texture.
vec3 carpet(vec2 p)
{
    vec3 b = vec3(.4, .35, .15);
    p *= .1;
    p.y += 37.;
    p = floor(64. * p + 132.) * .01;
    ivec2 v = 999 * ivec2(7777. - 94. * p);
    p = sin(p * .05) * mat2(p, p - 16.);
    return .5 * b * sqrt(
        exp(sin(3. * p.x) * cos(2. * p.y)) +
        3. +
        fract(.1453 * float(v.x % (v.x ^ v.y)))
    );
}

vec3 shadeSurface(vec3 p, vec3 n, float rayDistance)
{
    vec3 color;

    // Horizontal texture scale: 32 reference units / 24 maze units.
    vec2 groundUV = p.xz * (32.0 / 24.0);

    if (n.y < -0.68)
    {
        color = carpet(groundUV);
    }
    else if (n.y > 0.68)
    {
        color = ceiling(groundUV) + 0.005 * p.z;
    }
    else
    {
        // Wall scale matches the reference wall dimensions:
        // approximately 32 units wide by 20 units high.
        vec2 wallUV = abs(n.x) > abs(n.z) ? p.zy : p.xy;
        wallUV *= vec2(32.0 / 24.0, 20.0 / 3.2);
        color = wallpaper(wallUV);
    }

    // Fixed lighting: no animated flicker.
    float light = 0.92 + 0.18 * max(n.y, 0.0);
    color *= light;

    // Static distance haze.
    float fog = 1.0 - exp(-rayDistance * 0.035);
    color = mix(color, vec3(0.48, 0.44, 0.35), clamp(fog, 0.0, 0.78));

    return color;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec2 uv = (2.0 * fragCoord - iResolution.xy) / iResolution.y;

    float routeT = iTime * 0.11;
    vec2 camXZ = path(routeT);
    vec2 direction = normalize(
        path(routeT + 0.025) - path(routeT - 0.025)
    );

    vec3 ro = vec3(camXZ.x, 1.56, camXZ.y);
    vec3 forward = normalize(vec3(direction.x, -0.035, direction.y));
    vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), forward));
    vec3 up = normalize(cross(forward, right));
    vec3 rd = normalize(forward * 1.42 + right * uv.x + up * uv.y);

    vec3 hitPos;
    float t = rayMarch(ro, rd, hitPos);

    vec3 color;
    if (t < MAX_DIST)
    {
        color = shadeSurface(hitPos, surfaceNormal(hitPos), t);
    }
    else
    {
        color = vec3(0.40, 0.37, 0.30);
    }

    fragColor = vec4(color, 1.0);
}
