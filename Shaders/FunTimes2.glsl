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

vec3 wallColor(vec2 p)
{
    float grain = noise21(p * 2.3);
    float pattern = sin(p.x * 2.4) * sin(p.y * 1.8);

    vec3 base = vec3(0.66, 0.62, 0.41);
    base += (grain - 0.5) * 0.035;
    base += smoothstep(0.78, 0.98, pattern * 0.5 + 0.5)
          * vec3(0.035, 0.028, 0.008);

    return base;
}

vec3 carpetColor(vec2 p)
{
    float grain = noise21(p * 3.0);
    float broad = noise21(p * 0.4);
    float seam = smoothstep(0.46, 0.50, abs(fract(p.x * 0.35) - 0.5));

    vec3 color = mix(
        vec3(0.25, 0.20, 0.09),
        vec3(0.42, 0.34, 0.16),
        broad * 0.65 + grain * 0.22
    );

    return color * (1.0 - 0.10 * seam);
}

vec3 ceilingColor(vec2 p)
{
    float tileX = smoothstep(0.47, 0.49, abs(fract(p.x * 0.25) - 0.5));
    float tileZ = smoothstep(0.47, 0.49, abs(fract(p.y * 0.25) - 0.5));

    vec3 color = vec3(0.39, 0.37, 0.28);
    color -= 0.035 * min(tileX + tileZ, 1.0);

    return color;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec2 uv = (2.0 * fragCoord - iResolution.xy) / iResolution.y;

    // Supplied by index.html: camera position (xyz) and yaw (w).
    vec3 ro = iCamera.xyz;
    float yaw = iCamera.w;
    float pitch = iLook.y;

    vec3 rd = normalize(vec3(uv.x, uv.y, 1.45));

    float cy = cos(yaw);
    float sy = sin(yaw);
    rd.xz = mat2(cy, -sy, sy, cy) * rd.xz;

    float cp = cos(pitch);
    float sp = sin(pitch);
    rd.yz = mat2(cp, -sp, sp, cp) * rd.yz;

    const float HALF_WIDTH = 4.0;
    const float CEILING_HEIGHT = 5.0;

    float tNear = 1e20;
    vec3 hit = vec3(0.0);
    vec3 normal = vec3(0.0, 1.0, 0.0);
    int surface = 0;

    // Left wall.
    if (abs(rd.x) > 0.0001)
    {
        float t = (-HALF_WIDTH - ro.x) / rd.x;
        vec3 p = ro + rd * t;

        if (t > 0.0 && t < tNear && p.y >= 0.0 && p.y <= CEILING_HEIGHT)
        {
            tNear = t;
            hit = p;
            normal = vec3(1.0, 0.0, 0.0);
            surface = 1;
        }
    }

    // Right wall.
    if (abs(rd.x) > 0.0001)
    {
        float t = (HALF_WIDTH - ro.x) / rd.x;
        vec3 p = ro + rd * t;

        if (t > 0.0 && t < tNear && p.y >= 0.0 && p.y <= CEILING_HEIGHT)
        {
            tNear = t;
            hit = p;
            normal = vec3(-1.0, 0.0, 0.0);
            surface = 1;
        }
    }

    // Floor.
    if (rd.y < -0.0001)
    {
        float t = -ro.y / rd.y;
        vec3 p = ro + rd * t;

        if (t > 0.0 && t < tNear)
        {
            tNear = t;
            hit = p;
            normal = vec3(0.0, 1.0, 0.0);
            surface = 2;
        }
    }

    // Ceiling.
    if (rd.y > 0.0001)
    {
        float t = (CEILING_HEIGHT - ro.y) / rd.y;
        vec3 p = ro + rd * t;

        if (t > 0.0 && t < tNear)
        {
            tNear = t;
            hit = p;
            normal = vec3(0.0, -1.0, 0.0);
            surface = 3;
        }
    }

    // The corridor has no end wall, so it stays open ahead.
    vec3 color = vec3(0.0);

    if (surface != 0)
    {
        vec3 albedo;

        if (surface == 1)
            albedo = wallColor(vec2(hit.z, hit.y));
        else if (surface == 2)
            albedo = carpetColor(hit.xz);
        else
            albedo = ceilingColor(hit.xz);

        // Repeating fluorescent ceiling lights.
        float fixtureDistanceZ = mod(hit.z + 1.7, 7.0) - 3.5;
        float fixtureDistanceX = hit.x;

        float fixtureGlow =
            exp(-0.60 * fixtureDistanceZ * fixtureDistanceZ
                -1.4 * fixtureDistanceX * fixtureDistanceX);

        float flicker =
            0.985 +
            0.008 * sin(iTime * 4.0) +
            0.004 * sin(iTime * 11.0);

        vec3 lightPosition = vec3(0.0, CEILING_HEIGHT - 0.12, hit.z + 1.7);
        vec3 toLight = lightPosition - hit;
        float lightDistance = length(toLight);
        vec3 lightDirection = toLight / max(lightDistance, 0.001);

        float diffuse = max(dot(normal, lightDirection), 0.0);
        float attenuation =
            1.0 / (1.0 + 0.09 * lightDistance
                       + 0.035 * lightDistance * lightDistance);

        float ambient = surface == 2 ? 0.48 : 0.38;
        float directLight = diffuse * attenuation * 2.1;
        float bouncedLight = fixtureGlow * 0.32;

        color = albedo * (ambient + directLight + bouncedLight);
        color += vec3(1.0, 0.82, 0.53) * fixtureGlow * 0.16;
        color *= flicker;

        float fog = 1.0 - exp(-tNear * 0.018);
        color = mix(color, vec3(0.31, 0.28, 0.19), fog * 0.42);
    }

    // Tone mapping, vignette, and subtle grain.
    color = max(color, vec3(0.0));
    color = color / (1.0 + color * 0.75);

    float vignette = 1.0 - 0.13 * dot(uv, uv);
    color *= clamp(vignette, 0.72, 1.0);
    color += (hash21(fragCoord + floor(iTime * 10.0)) - 0.5) * 0.008;

    fragColor = vec4(color, 1.0);
}
