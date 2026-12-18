// ============================================================================
// Obsidian & Liquid Chrome Monolith
// Copyright (c) 2026 ARTenyo - ARTenyo.com
// All rights reserved.
// ============================================================================

#define MAX_STEPS 120
#define MAX_DIST 40.0
#define SURF_DIST 0.0005

mat2 rot(float a) {
    float s = sin(a), c = cos(a);
    return mat2(c, -s, s, c);
}

float sdTorus(vec3 p, vec2 t) {
    vec2 q = vec2(length(p.xz) - t.x, p.y);
    return length(q) - t.y;
}

float sdRoundBox(vec3 p, vec3 b, float r) {
    vec3 q = abs(p) - b;
    return length(max(q, vec3(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

// Returns vec2(distance, materialID)
// 1.0 = Liquid Chrome, 2.0 = Matte Obsidian, 3.0 = Warm Emissive Filament
vec2 map(vec3 p) {
    float t = iTime * 0.35;
    
    // 1. Morphing Liquid Chrome Core
    vec3 pCore = p;
    pCore.xy *= rot(t * 0.7);
    pCore.yz *= rot(t * 0.5);
    float wave = sin(pCore.x * 3.0 + t * 2.0) * sin(pCore.y * 3.0 - t * 2.0) * sin(pCore.z * 3.0) * 0.14;
    float dCore = length(pCore) - 1.05 + wave;
    vec2 res = vec2(dCore, 1.0);
    
    // 2. Precision Gimbal Rings (Matte Obsidian)
    vec3 pRing1 = p;
    pRing1.xy *= rot(t * 0.4);
    pRing1.xz *= rot(0.5);
    float dRing1 = sdTorus(pRing1, vec2(1.85, 0.09));
    
    vec3 pRing2 = p;
    pRing2.yz *= rot(-t * 0.6);
    pRing2.xy *= rot(-0.4);
    float dRing2 = sdTorus(pRing2, vec2(2.35, 0.07));
    
    float dRings = min(dRing1, dRing2);
    if (dRings < res.x) res = vec2(dRings, 2.0);
    
    // 3. Embedded Warm Amber Light Filaments inside the rings
    float dLight1 = sdTorus(pRing1, vec2(1.76, 0.018));
    float dLight2 = sdTorus(pRing2, vec2(2.42, 0.015));
    float dLights = min(dLight1, dLight2);
    if (dLights < res.x) res = vec2(dLights, 3.0);
    
    // 4. Minimalist Architectural Pedestal Floor
    float dFloor = p.y + 2.8;
    if (dFloor < res.x) res = vec2(dFloor, 2.0);
    
    return res;
}

vec3 getNormal(vec3 p) {
    const float h = 0.0005;
    const vec2 k = vec2(1.0, -1.0);
    return normalize(
        k.xyy * map(p + k.xyy * h).x +
        k.yyx * map(p + k.yyx * h).x +
        k.yxy * map(p + k.yxy * h).x +
        k.xxx * map(p + k.xxx * h).x
    );
}

// Studio Environment Map for crisp chrome reflections
vec3 getEnv(vec3 rd) {
    float horizon = smoothstep(-0.1, 0.4, rd.y);
    vec3 sky = mix(vec3(0.015, 0.02, 0.03), vec3(0.08, 0.12, 0.18), horizon);
    
    // Studio softbox highlights
    float box1 = smoothstep(0.85, 0.98, dot(rd, normalize(vec3(1.0, 0.8, -0.6))));
    float box2 = smoothstep(0.90, 0.99, dot(rd, normalize(vec3(-1.0, 0.3, 0.5))));
    
    sky += vec3(1.0, 0.92, 0.82) * box1 * 2.5;
    sky += vec3(0.4, 0.65, 1.0) * box2 * 1.5;
    return sky;
}

float calcAO(vec3 p, vec3 n) {
    float occ = 0.0;
    float sca = 1.0;
    for (int i = 0; i < 5; i++) {
        float h = 0.02 + 0.12 * float(i);
        float d = map(p + h * n).x;
        occ += (h - d) * sca;
        sca *= 0.8;
    }
    return clamp(1.0 - 2.5 * occ, 0.0, 1.0);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = (fragCoord - 0.5 * iResolution.xy) / min(iResolution.x, iResolution.y);
    
    vec3 ro = vec3(0.0, 0.3, -5.2);
    vec3 ta = vec3(0.0, -0.1, 0.0);
    
    vec3 fwd = normalize(ta - ro);
    vec3 right = normalize(cross(fwd, vec3(0.0, 1.0, 0.0)));
    vec3 up = cross(right, fwd);
    vec3 rd = normalize(fwd * 1.5 + right * uv.x + up * uv.y);
    
    float t = 0.0;
    float matID = 0.0;
    float filamentGlow = 0.0;
    
    for (int i = 0; i < MAX_STEPS; i++) {
        vec3 p = ro + rd * t;
        vec2 res = map(p);
        
        // Subtle, controlled glow strictly around the amber filaments
        vec3 pRing1 = p; pRing1.xy *= rot(iTime * 0.35 * 0.4); pRing1.xz *= rot(0.5);
        float dGlow = sdTorus(pRing1, vec2(1.76, 0.018));
        filamentGlow += 0.004 / (0.01 + dGlow * dGlow * 12.0);
        
        if (res.x < SURF_DIST || t > MAX_DIST) {
            matID = res.y;
            break;
        }
        t += res.x * 0.85;
    }
    
    vec3 col = getEnv(rd) * 0.35;
    
    if (t < MAX_DIST) {
        vec3 p = ro + rd * t;
        vec3 n = getNormal(p);
        vec3 v = -rd;
        vec3 r = reflect(rd, n);
        float ao = calcAO(p, n);
        float fresnel = pow(clamp(1.0 - dot(n, v), 0.0, 1.0), 4.0);
        
        vec3 keyLight = normalize(vec3(2.0, 3.0, -2.0));
        float diff = max(dot(n, keyLight), 0.0);
        
        if (matID < 1.5) {
            // Material 1: Liquid Chrome (High reflectivity)
            vec3 reflCol = getEnv(r);
            col = reflCol * (0.4 + 0.6 * fresnel) * ao;
            col += vec3(1.0, 0.75, 0.45) * pow(max(dot(r, keyLight), 0.0), 64.0) * 1.5;
        } else if (matID < 2.5) {
            // Material 2: Satin Obsidian Stone
            vec3 base = vec3(0.02, 0.024, 0.032);
            vec3 spec = getEnv(r) * fresnel * 0.45;
            col = (base * (diff * 0.8 + 0.2) + spec) * ao;
            
            // Subtle architectural grid lines on the floor
            if (p.y < -2.79) {
                vec2 grid = abs(fract(p.xz * 0.5 - 0.5) - 0.5) / fwidth(p.xz * 0.5);
                float line = 1.0 - min(min(grid.x, grid.y), 1.0);
                col += vec3(0.08, 0.11, 0.16) * line * exp(-0.04 * dot(p.xz, p.xz));
            }
        } else {
            // Material 3: Warm Amber Filament
            col = vec3(1.0, 0.55, 0.15) * 3.5 + vec3(0.8);
        }
        
        float fog = 1.0 - exp(-0.008 * t * t);
        col = mix(col, getEnv(rd) * 0.35, fog);
    }
    
    col += filamentGlow * vec3(1.0, 0.48, 0.12) * 0.35;
    
    // Filmic ACES Tonemapping & Vignette
    col = (col * (2.51 * col + 0.03)) / (col * (2.43 * col + 0.59) + 0.14);
    vec2 q = fragCoord / iResolution.xy;
    col *= pow(16.0 * q.x * q.y * (1.0 - q.x) * (1.0 - q.y), 0.12);
    col = pow(max(col, vec3(0.0)), vec3(1.0 / 2.2));
    
    fragColor = vec4(col, 1.0);
}
