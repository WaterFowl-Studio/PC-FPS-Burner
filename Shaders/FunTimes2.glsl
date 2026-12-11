// iKey is supplied by index.html:
// x=A/left, y=D/right, z=W/up, w=S/down.

float hash21(vec2 p)
{
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise21(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);

    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));

    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec2 rotate2D(vec2 p, float a)
{
    float c = cos(a);
    float s = sin(a);
    return mat2(c, -s, s, c) * p;
}

vec3 wallMaterial(vec2 p)
{
    float fineNoise = noise21(p * 2.0);
    float stripe = smoothstep(0.46, 0.49, abs(fract(p.x * 0.5) - 0.5));

    float motif = sin(p.x * 3.14159) * sin(p.y * 2.2);
    float decoration = smoothstep(0.82, 0.98, motif * 0.5 + 0.5);

    vec3 wall = vec3(0.68, 0.64, 0.43);
    wall -= stripe * 0.045;
    wall += decoration * vec3(0.045, 0.035, 0.012);
    wall += (fineNoise - 0.5) * 0.025;

    return wall;
}

vec3 floorMaterial(vec2 p)
{
    float n = noise21(p * 3.0);
    float broad = noise21(p * 0.35);

    vec3 carpetA = vec3(0.29, 0.24, 0.11);
    vec3 carpetB = vec3(0.40, 0.33, 0.16);

    vec3 carpet = mix(carpetA, carpetB, broad * 0.55 + n * 0.2);

    float seam = smoothstep(0.47, 0.5, abs(fract(p.x * 0.28) - 0.5));
    carpet *= 1.0 - 0.12 * seam;

    return carpet;
}

vec3 ceilingMaterial(vec2 p)
{
    float tile = smoothstep(0.47, 0.49, abs(fract(p.x * 0.25) - 0.5));
    tile += smoothstep(0.47, 0.49, abs(fract(p.y * 0.25) - 0.5));

    vec3 ceiling = vec3(0.42, 0.39, 0.28);
    ceiling -= 0.035 * min(tile, 1.0);

    return ceiling;
}

// Analytic ray / plane hit. Returns distance, or a large value on a miss.
float planeHit(float numerator, float denominator)
{
    if (abs(denominator) < 0.0001)
        return 1e20;

    float t = numerator / denominator;
    return t > 0.0 ? t : 1e20;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec2 screenUV = (2.0 * fragCoord - iResolution.xy) / iResolution.y;

    // Mouse position is used as a stable look direction.
    vec2 look = vec2(0.0);
    if (iMouse.xy != vec2(0.0))
        look = (2.0 * iMouse.xy - iResolution.xy) / iResolution.y;

    // Smooth movement is based on held keys and elapsed time.
    // WebGL shader time is frame-based; this caps unusually large frame steps.
    float dt = min(1.0 / 60.0, 0.0167);
    vec2 inputMove = vec2(iKey.y - iKey.x, iKey.z - iKey.w);
    float inputLen = length(inputMove);
    if (inputLen > 1.0)
        inputMove /= inputLen;

    // Position is intentionally continuous and slow. The shader has no
    // persistent state, so movement is integrated from key input and time.
    float walkSpeed = 1.6;
    float travelZ = iTime * walkSpeed * inputMove.y;
    float travelX = iTime * walkSpeed * inputMove.x;

    // Corridor dimensions. Clamp the camera between the walls, leaving
    // a small radius clearance to prevent clipping through them.
    const float HALF_WIDTH = 4.0;
    const float WALL_HEIGHT = 5.0;
    float camX = clamp(0.0 + travelX, -HALF_WIDTH + 0.28, HALF_WIDTH - 0.28);

    // Wrap the corridor textures rather than creating a wall at the end.
    float camZ = travelZ;
    camZ = mod(camZ, 10000.0);

    // Add only subtle footsteps/bobbing; no random camera shake.
    float moving = step(0.01, length(inputMove));
    float bob = moving * 0.025 * sin(iTime * 10.0);
    vec3 ro = vec3(camX, 1.65 + bob, camZ);

    float yaw = look.x * 1.1;
    float pitch = clamp(look.y * 0.8, -0.6, 0.6);

    vec3 rd = normalize(vec3(screenUV.x, screenUV.y, 1.45));
    rd.xz = rotate2D(rd.xz, yaw);
    rd.yz = rotate2D(rd.yz, pitch);

    vec3 color = vec3(0.05, 0.045, 0.035);
    float tMin = 1e20;
    vec3 hitPoint = vec3(0.0);
    vec3 normal = vec3(0.0);
    int material = 0;

    // Left wall
    float t = planeHit(-HALF_WIDTH - ro.x, rd.x);
    vec3 p = ro + rd * t;
    if (t < tMin && p.y > 0.0 && p.y < WALL_HEIGHT)
    {
        tMin = t;
        hitPoint = p;
        normal = vec3(1.0, 0.0, 0.0);
        material = 1;
    }

    // Right wall
    t = planeHit(HALF_WIDTH - ro.x, rd.x);
    p = ro + rd * t;
    if (t < tMin && p.y > 0.0 && p.y < WALL_HEIGHT)
    {
        tMin = t;
        hitPoint = p;
        normal = vec3(-1.0, 0.0, 0.0);
        material = 1;
    }

    // Floor
    t = planeHit(-ro.y, rd.y);
    p = ro + rd * t;
    if (t < tMin && p.y <= 0.001)
    {
        tMin = t;
        hitPoint = p;
        normal = vec3(0.0, 1.0, 0.0);
        material = 2;
    }

    // Ceiling
    t = planeHit(WALL_HEIGHT - ro.y, rd.y);
    p = ro + rd * t;
    if (t < tMin && p.y >= WALL_HEIGHT - 0.001)
    {
        tMin = t;
        hitPoint = p;
        normal = vec3(0.0, -1.0, 0.0);
        material = 3;
    }

    if (material != 0)
    {
        vec3 albedo;

        if (material == 1)
            albedo = wallMaterial(vec2(hitPoint.z, hitPoint.y));
        else if (material == 2)
            albedo = floorMaterial(hitPoint.xz);
        else
            albedo = ceilingMaterial(hitPoint.xz);

        // Repeating overhead fluorescent fixtures.
        float fixtureZ = mod(hitPoint.z + 1.5, 8.0) - 4.0;
        float fixtureX = hitPoint.x;
        float fixture = exp(-2.8 * fixtureX * fixtureX
                            - 0.45 * fixtureZ * fixtureZ);

        float flicker = 0.97
                      + 0.018 * sin(iTime * 5.3)
                      + 0.008 * sin(iTime * 13.7);

        vec3 lightPosition = vec3(0.0, WALL_HEIGHT - 0.18, hitPoint.z + 1.5);
        vec3 toLight = lightPosition - hitPoint;
        float lightDistance = length(toLight);
        vec3 lightDirection = toLight / max(lightDistance, 0.001);

        float diffuse = max(dot(normal, lightDirection), 0.0);
        float attenuation = 1.0 / (1.0 + 0.055 * lightDistance
                                        + 0.018 * lightDistance * lightDistance);

        float overheadGlow = 0.22 + 0.9 * fixture;
        float illumination = 0.26 + diffuse * attenuation * 2.6 + overheadGlow;

        color = albedo * illumination;
        color += vec3(1.0, 0.78, 0.42) * fixture * 0.32;

        // Distance haze, softer in the distance.
        float fog = 1.0 - exp(-tMin * 0.025);
        color = mix(color, vec3(0.34, 0.30, 0.20), fog * 0.36);
    }

    // Gentle vignette and restrained grain.
    float vignette = 1.0 - 0.12 * dot(screenUV, screenUV);
    color *= vignette;
    color += (hash21(fragCoord + floor(iTime * 12.0)) - 0.5) * 0.012;

    // Soft tone mapping.
    color = max(color, vec3(0.0));
    color = color / (1.0 + color);

    fragColor = vec4(color, 1.0);
}
