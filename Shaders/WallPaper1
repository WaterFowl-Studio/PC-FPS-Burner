// https://www.shadertoy.com/view/4djSRW
vec3 hash33(vec3 p3) {
	p3 = fract(p3 * vec3(.1031, .1030, .0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

float hash13(vec3 p3) {
	p3 = fract(p3 * .1031);
    p3 += dot(p3, p3.zyx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float patternStripesSE(vec2 p) {
    if (mod(floor(p.x + p.y), 2.0) == 0.0) return fract(p.x + p.y) * 1.5;
    return 1.5 * (1.0 - fract(p.x + p.y));
}

float patternStripesNE(vec2 p) {
    return patternStripesSE(p * vec2(-1, 1));
}

float patternDots(vec2 p) {
    float spacing = 2.0 * sqrt(3.0) / 3.0;
    if (mod(floor(p.y), 2.0) == 0.0) p.x += spacing * 0.5;
    p = fract(p / vec2(spacing, 1.0)) - 0.5;
    return length(p * vec2(spacing, 1.0)) * 2.0;
}

float patternSquares(vec2 p) {
    p = abs(fract(p) - 0.5);
    return (p.x + p.y) * 2.0 / sqrt(2.0);
}

float patternStars(vec2 p) {
    p = abs(fract(p) - 0.5);
    p = pow(p, vec2(0.5)) - 0.15;
    return (p.x + p.y) * 2.0 / sqrt(2.0);
}

// returns vec3(distance to closest, distance to second closest, hash of the closest cell for picking the pattern)
vec3 voronoi(vec3 p) {
    vec3 cell = floor(p);
    float best = 10000.0, secondBest = 10000.0, patt = 0.0;
    for (float i = -1.0; i <= 1.0; i++) {
        for (float j = -1.0; j <= 1.0; j++) {
            for (float k = -1.0; k <= 1.0; k++) {
                vec3 currCell = cell + vec3(i, j, k);
                float dist = distance(p, currCell + hash33(currCell));
                if (dist <= best) {
                    secondBest = best;
                    best = dist;
                    patt = hash13(currCell);
                    continue;
                }
                if (dist < secondBest) {
                    secondBest = dist;
                }
            }
        }
    }
    return vec3(best, secondBest, patt);
}

float pattStrength(vec2 dists) {
    return 1.0 - dists.x / dists.y;
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec2 uv = fragCoord/iResolution.y * 2.0;

    vec3 vor = voronoi(vec3(uv, iTime * 0.075));
    float strength = pow(pattStrength(vor.xy), 0.8) - 0.1;
    float patt = 0.0;
    uv *= 16.0;
    switch (int(floor(vor.z * 5.0))) {
        case 0: {
            patt = patternStripesSE(uv);
            break;
        }
        case 1: {
            patt = patternStripesNE(uv);
            break;
        }
        case 2: {
            patt = patternDots(uv);
            break;
        }
        case 3: {
            patt = patternSquares(uv);
            break;
        }
        case 4: {
            patt = patternStars(uv);
            break;
        }
    }

    // testing
    //strength = sin(iTime) * 0.5 + 0.5;
    //patt = patternStars(uv * 16.0);

    vec3 col1 = vec3(0.35, 0.49, 0.98) + strength * 0.1, col2 = vec3(0.96, 0.53, 0.71) + strength * 0.1;
    fragColor  = vec4((strength > patt ? col2 : col1),1.0);
}
