uniform vec4 iKey;

mat2 rot(float t)
{
    float c = cos(t);
    float s = sin(t);
    return mat2(c, -s, s, c);
}

float hash21(vec2 p)
{
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

vec3 wallpaper(vec2 p)
{
    vec3 base = vec3(0.72, 0.69, 0.42);
    float stripe = abs(fract(p.x) - 0.5);

    bool pattern =
        fract(stripe + 0.7) < 0.05 ||
        (fract(p.x + 0.1) < 0.2 && fract(p.y) < 0.7) ||
        (
            fract(stripe + 0.7) > 0.2 &&
            min(
                abs(
                    abs(
                        fract(
                            0.5 * p.y +
                            fract(0.5 * floor(p.x)) +
                            0.8 * stripe
                        ) - 0.1
                    ) - 0.1
                ),
                0.1
            ) < 0.06
        );

    return pattern ? base - 0.1 : base;
}

vec3 ceiling(vec2 p)
{
    vec3 base = vec3(0.46, 0.42, 0.25);
    p *= vec2(0.1, 0.25);
    p += vec2(2.3, 1.5);

    bool panel =
        abs(p.x - 0.525) < 0.475 &&
        fract(2.0 * p.y) > 0.1 &&
        fract(p.y * 0.4) < 0.2;

    if (panel)
        return vec3(1.0);

    return fract(p.x) < 0.05 || fract(2.0 * p.y) < 0.1
        ? base
        : base - 0.1;
}

vec3 carpet(vec2 p)
{
    vec3 base = vec3(0.4, 0.35, 0.15);

    p *= 0.1;
    p.y += 37.0;
    p = floor(64.0 * p + 132.0) * 0.01;

    ivec2 v = 999 * ivec2(7777.0 - 94.0 * p);
    p = sin(p * 0.05) * mat2(p, p - 16.0);

    float textureNoise =
        fract(0.1453 * float(v.x % (v.x ^ v.y)));

    return 0.5 * base *
        sqrt(exp(sin(3.0 * p.x) * cos(2.0 * p.y)) +
             3.0 + textureNoise);
}

vec3 shake(float t)
{
    vec3 v = vec3(3.0, 3.0, 2.0);

    return 0.05 * v * sin(0.5 * t * v + cos(0.2 * t))
         + vec3(0.0, 0.1 * sin(t), 0.0);
}

void mainImage(out vec4 O, vec2 I)
{
    vec2 uv = (2.0 * I - iResolution.xy) / iResolution.y;
    uv *= 1.0 + 0.018 * dot(uv, uv);

    vec2 mouse = (2.0 * iMouse.xy - iResolution.xy) / iResolution.y;

    // iKey: x=A/left, y=D/right, z=W/up, w=S/down.
    vec2 moveInput = vec2(iKey.y - iKey.x, iKey.z - iKey.w);

    float moveLength = length(moveInput);
    if (moveLength > 1.0)
        moveInput /= moveLength;

    // Walker position advances while a movement key is held.
    float speed = 5.0;
    float travelZ = iTime * speed * moveInput.y;
    float travelX = iTime * speed * moveInput.x;

    // Repeating coordinates make the corridor loop seamlessly.
    float roomZ = mod(travelZ, 32.0);
    float roomX = mod(travelX + 48.0, 96.0) - 48.0;

    vec3 camP = vec3(roomX, 6.0, roomZ);
    camP += shake(iTime) * 0.35;

    vec3 camV = normalize(vec3(uv.x, uv.y + 0.04, 1.15));

    // Mouse look.
    if (iMouse.xy != vec2(0.0))
    {
        camV.zy *= rot(mouse.y);
        camV.zx *= rot(mouse.x);
    }

    camV.xy *= rot(0.025);

    vec3 col = vec3(0.35, 0.32, 0.18);
    float nearestHit = 1e20;
    vec3 hitP;

    // Floor
    float rayD = -camP.y / camV.y;
    hitP = vec3(camV.xz * rayD + camP.xz, 0.0).xzy;

    if (camV.y < -0.001 && rayD > 0.0 && rayD < nearestHit)
    {
        nearestHit = rayD;
        col = carpet(hitP.xz);
    }

    // Ceiling
    rayD = (20.0 - camP.y) / camV.y;
    hitP = vec3(camV.xz * rayD + camP.xz, 20.0).xzy;

    if (camV.y > 0.001 && rayD > 0.0 && rayD < nearestHit)
    {
        nearestHit = rayD;
        col = ceiling(hitP.xz) * vec3(1.08, 1.04, 0.82);
    }

    // Repeating end walls
    if (abs(camV.z) > 0.001)
    {
        float targetZ = camV.z > 0.0 ? 16.0 : 0.0;
        rayD = (targetZ - camP.z) / camV.z;
        hitP = vec3(camV.xy * rayD + camP.xy, targetZ);

        if (rayD > 0.0 && rayD < nearestHit &&
            hitP.y > 0.0 && hitP.y < 20.0)
        {
            nearestHit = rayD;
            col = wallpaper(hitP.xy);
        }
    }

    // Corridor side walls
    if (abs(camV.x) > 0.001)
    {
        float sideX = camV.x > 0.0 ? 12.0 : -12.0;
        rayD = (sideX - camP.x) / camV.x;

        hitP = vec3(
            sideX,
            camV.y * rayD + camP.y,
            camV.z * rayD + camP.z
        );

        if (rayD > 0.0 && rayD < nearestHit &&
            hitP.y > 0.0 && hitP.y < 20.0)
        {
            nearestHit = rayD;
            col = wallpaper(vec2(hitP.z, hitP.y));
        }
    }

    // Flickering fluorescent lighting and distance haze
    float flicker =
        0.97 +
        0.025 * sin(iTime * 7.0) +
        0.012 * sin(iTime * 17.3);

    float haze = 1.0 / (1.0 + 0.00045 * nearestHit * nearestHit);

    col *= flicker * (0.72 + 0.28 * haze);
    col *= vec3(1.08, 1.02, 0.80);

    // Vignette and film grain
    float vignette = 1.0 - 0.18 * dot(uv, uv);
    col *= clamp(vignette, 0.68, 1.0);
    col += (hash21(I + floor(iTime * 24.0)) - 0.5) * 0.035;

    // Slight desaturation and soft highlight rolloff
    float luma = dot(col, vec3(0.299, 0.587, 0.114));
    col = mix(col, vec3(luma), 0.12);
    col = col / (1.0 + max(col, vec3(0.0)) * 0.12);

    O = vec4(max(col, vec3(0.0)), 1.0);
}
