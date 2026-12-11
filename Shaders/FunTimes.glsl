mat2 rot(float t)
{
    float c = cos(t), s = sin(t);
    return mat2(c, -s, s, c);
}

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

vec3 ceiling(vec2 p)
{
    vec3 b = vec3(.45, .4, .2);
    p *= vec2(.1, .25);
    p += vec2(2.3, 1.5);
    return (abs(p.x - .525) < .475 && fract(2. * p.y) > .1 && fract(p.y * .4) < .2) ? vec3(1) : fract(p.x) < .05 || fract(2. * p.y) < .1 ? b : b - .1;
}

vec3 carpet(vec2 p)
{
    vec3 b = vec3(.4, .35, .15);
    p *= .1;
    p.y += 37.;
    p = floor(64. * p + 132.) * .01;
    ivec2 v = 999 * ivec2(7777.-94. * p);
    p = sin(p * .05) * mat2(p, p - 16.);
    return .5 * b * sqrt(exp(sin(3. * p.x) * cos(2. * p.y)) + 3. + fract(.1453 * float(v.x % (v.x ^ v.y))));
}

vec3 shake(float t)
{
    vec3 v = vec3(3, 3, 2);
    return .05 * v * sin(.5 * t * v + cos(.2 * t)) + vec3(0, .1 * sin(t), 0);
}

void mainImage(out vec4 O, vec2 I)
{
    vec2 M = (2. * iMouse.xy - iResolution.xy) / iResolution.y;
    vec2 uv = (I + I - iResolution.xy) / iResolution.y;
    vec3 col;
    vec3 camP = vec3(0., 9., 0.) + shake(iTime);
    vec3 camV = normalize(vec3(uv, .8));
    if(iMouse.xy != vec2(0))
    {
        camV.zy *= rot(M.y);
        camV.zx *= rot(M.x);
    }
    camV.xy *= rot(.05);
    
    //floor
    float rayD = -camP.y / camV.y;
    vec3 hitP = vec3(camV.xz * rayD + camP.xz, 0).xzy;
    if(camV.y < 0.)
    {
        col = carpet(hitP.xz);
    }
    
    //ceiling
    rayD = (20. - camP.y) / camV.y;
    hitP = vec3(camV.xz * rayD + camP.xz, 20.).xzy;
    if(camV.y > 0.)
    {
        col = ceiling(hitP.xz) + .005 * hitP.z;
    }
    
    //really far wall
    rayD = (64. - camP.z) / camV.z;
    hitP = vec3(camV.xy * rayD + camP.xy, 64.);
    if(0. < hitP.y && hitP.y < 20.)
    {
        col = wallpaper(hitP.xy) * (1.3 - .03 * distance(hitP.xy, vec2(-17., 8.)));
    }
    
    //left wall
    rayD = (-48. - camP.x) / camV.x;
    hitP = vec3(camV.zy * rayD + camP.zy, -48.).zyx;
    if(28. < hitP.z && hitP.z < 44. && 0. < hitP.y && hitP.y < 20.)
    {
        col = wallpaper(hitP.zy) + 1.2 - .012 * abs(hitP.z + 64.);
    }
    
    //side of far wall
    rayD = (-16. - camP.x) / camV.x;
    hitP = vec3(camV.zy * rayD + camP.zy, -16.).zyx;
    if(40. < hitP.z && hitP.z < 41. && 0. < hitP.y && hitP.y < 18.)
    {
        col = wallpaper(hitP.zy);
    }
    
    //far wall
    rayD = (40. - camP.z) / camV.z;
    hitP = vec3(camV.xy * rayD + camP.xy, 40.);
    if(-48. < hitP.x && hitP.x < -16. && 0. < hitP.y && hitP.y < 18.)
    {
        col = wallpaper(hitP.xy) + .9 - .01 * abs(hitP.x - 48.);
    }
    
    //side of left wall
    rayD = (28. - camP.z) / camV.z;
    hitP = vec3(camV.xy * rayD + camP.xy, 28.);
    if(hitP.x < -48. && 0. < hitP.y && hitP.y < 20.)
    {
        col = vec3(.5, .5, .2) - .01 * hitP.y;
    }
    
    //side of near wall
    rayD = (-16. - camP.x) / camV.x;
    hitP = vec3(camV.zy * rayD + camP.zy, -16.).zyx;
    if(8. < hitP.z && hitP.z < 9. && 0. < hitP.y && hitP.y < 20.)
    {
        col = mix(col, wallpaper(hitP.zy), min(6. * hitP.y, 1.));
    }
    
    //near wall
    rayD = (8. - camP.z) / camV.z;
    hitP = vec3(camV.xy * rayD + camP.xy, 8.);
    if((0. < hitP.x || hitP.x < -16.) && 0. < hitP.y && hitP.y < 20.)
    {
        col = mix(col, wallpaper(hitP.xy), min(6. * hitP.y, 1.));
    }
    
    O = vec4(col,1);
}
