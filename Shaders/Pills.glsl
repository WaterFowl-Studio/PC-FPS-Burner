// metaglsl 238

void mainImage(out vec4 O, vec2 I)
{
    float l, i;
    vec2 d;

    I = I / iResolution.y - iTime / 2.;

    for (O *= i; i++ < 3.; I += cos(l) / 4.)
        l = length(d = fract(I * 8.) - .5),
        O = max(
            O,
            cos(
                l
                * (1. + sin(max(atan(d.y, d.x) + 1.57, 0.) / .1) * .05)
                * vec4(3, 2, 1, 0)
                * (2. + cos(iTime + (I.x + I.y) * 3.))
            )
        );
}

/* diatribes 249
void mainImage( out vec4 O, vec2 I)
{
    float l, i;
    I = I / iResolution.y - iTime / 2.;
    
    for(O *= i;i < 3.;++i) {
        vec2 d = fract(I * 8.) - .5;
        l = length(d);
        O = max(O, cos(l * (2. + sin(max(atan(d.y, d.x) + 1.57, 0.) / .1) * .1) * 
            vec4(3, 2, 1, 0) * (1. + .5 * cos(iTime + (I.x + I.y) * 3.))));
        I += abs(cos(l)) / 4.;
    }
}
*/
/* original 252
void mainImage( out vec4 O, vec2 I)
{
    float t = iTime, l, i;
    I = I / iResolution.y - t / 2.;
    O *= i;
    for(;i < 3.;++i) {
        vec2 d = fract(I * 8.) - .5;
        l = length(d);
        O = max(O, cos((l * (2. + sin(max(atan(d.y, d.x) + 1.57, 0.) / .1) * .1)) * 
            vec4(3, 2, 1, 0) * (1. + .5 * cos(t + (I.x + I.y) * 3.))));
        I += abs(cos(l)) / 4.;
    }
}
*/
