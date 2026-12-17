// 1193 chars
#define V vec3
#define Z clamp(a - log(g + 1.)*1.5e3, 0., 1.)
void mainImage(out vec4 o, vec2 c) {
    // vec2 r = iResolution.xy, u = (c - .5 * r) / r.y;
    vec2 r = iResolution.xy;
    float t = iTime, A = t * .2,
          e = fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453) * .15,
          R = 1., m, g, F, s, K;
    mat2 M = mat2(cos(A), sin(A), -sin(A), cos(A));
    V cam = V(.44, -.23, 0),
      f = V(0, 0, 1),
      // d = V(u, 1.6),
      d = V((c+c - r)/r.y, 3.2),
      // q = cam, H, P, n = V(0), k, a = V(0), C, p, W;
      q = cam, H, P, n = V(0), k, a = n, C, W;
    bool B;
    f.xz *= M;
    f.yz *= M;
    d.xz *= M;
    d.yz *= M;
    d = normalize(d);

    // for (float i = 0.; i < 144.; i++) {
    for (float i; i++ < 144.; ) {
        // B = i > 99. && i < 104.;
        B = i > 100. && i < 105.;

        // if (i == 100.) {
        if (i == 101.) {
            H = q;
            // K = smoothstep(2e-2, 2e-3, g);
            K = smoothstep(.02, 2e-3, g);
            // C = clamp(a - log(g + 1.) * 1.5e3, 0., 1.);
            C = Z;
        }
        // if (i == 104.) {
        if (i == 105.) {
            // n = normalize(n);
            // if (dot(n, d) > 0.) n = -n;
            n = normalize(dot(n, d) > 0. ?
                              -n
                          : n);
            k = cam - H;
            s = length(k);
            k /= s;
            C += V(1, .85, .6)
                 * (max(dot(n, k), 0.) * .8
                    // + pow(max(dot(reflect(-k, n), -d), 0.), 24.))
                    + pow(max(dot(reflect(k, n), d), 0.), 24.))
                 * smoothstep(.9, .985, -dot(k, f))
                 / (1. + .5 * s * s) * K * 1.5;
            K *= 3. * (.15 + .6 * pow(max(1. + dot(n, d), 0.), 2.));
            d = reflect(d, n);
            q = H + n * .004;
            e = .01;
            R = 1.;
            // a = V(0);
            a -= a;
            // m;
        }

        if (!B) {
            e = clamp(e * R, 1e-4 + ++m / 2.5e6, 2.);
            g = e;
            q += d * e * .28;
            a += V(.4, .2, .1) / exp(min(g * 3e4, 80.));
        }

        // k = sign(cos(V(1.57 * i + .8, 1.57 * i + 2.34, 3.14 * i + 3.14)));
        k = sign(cos(V(1.57*i - .77, 1.57*i + .77, 3.14*i)));
        P = B ? H + k * (2e-3 * (length(H) + .1)) : q;
        R = length(P) + .01;

        // p = P;
        // p.z += t / 3.1416;
        P.z += t/3.1416;
        F = 1e3;
        for (s = 0.; s < 3.; s++) {
            // W = mod(p + s * .23, .9) - .45;
            W = mod(P + s*.23, .9) - .45;
            // float L = abs(W.z), rr = length(W.xy);
            // float fl = smoothstep(.02, .0, abs(L - .39));
            // float D = rr - .03 - .021 * fl;
            // float an = atan(W.x, W.y);
            // D = min(D, length(vec2(rr - .045, (L - .39) * 1.5)) - .009 * step(.5, cos(an * 8.)));
            // F = min(F, D);
            float L = abs(W.z) - .39, rr = length(W.xy);
            F = min(F, min(rr - .03 - .021*smoothstep(.02, 0., abs(L)),
                           length(vec2(rr - .045, L*1.5))
                           - .009*step(.5, cos(atan(W.x, W.y)*8.))));
            // p = p.yzx;
            P = P.yzx;
        }
        F /= R;

        // if (B) n += k * (F * R);
        // else e = F;
        if (B) n += k*(F*R);
        e = F;
    }

    // o = vec4(clamp(C + clamp(a - log(g + 1.) * 1.5e3, 0., 1.) * K, 0., 1.), 1);
    o.rgb = min(C + Z*K, 1.);
}
