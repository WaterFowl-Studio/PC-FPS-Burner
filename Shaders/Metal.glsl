#define V vec3
#define J(n) (mix(V(.04, .05, .09), V(.35, .5, .8), smoothstep(-.4, .9, n.y)) + C * pow(max(dot(n, L), 0.), 24.) * 3.5)
void mainImage(out vec4 o, vec2 c) {
    V d = normalize(V(.5 - c / iResolution.x, .5)),
      q = V(0, 0, -1), L = V(.557, .658, -.506), C = V(1, .78, .52), p, h, n, k, E;
    float g, v, e, R, f, j, m, s, stp, t = .04;
    for (float i = 0.; i < 152.; i++) {
        if (i == 120.) if (s < 1.) { n = d; break; } else q = h;
        if (i == 124.) {
            q += (n = normalize(n) * -sign(dot(n, d))) * .012;
            float G = pow(clamp(g, .12, 1.), 1.3),
                  F = .68 * (1. - pow(1. + dot(n, d), 5.));
            V A = V(.8, .78, .75),
              S = (A * C * max(dot(n, L), 0.) * 1.4 * G
                   + C * pow(max(dot(reflect(d, n), L), 0.), 40.) * 1.5) * F,
              B = A * (J(n) * .5 + V(.1, .12, .18)) * G * G * F + S * .2,
              u = min((floor(pow(1. - exp(-2.4 * B), V(.9)) * 255. + .5) + .498) / 255., .999999);
            u = (-log(1. - pow(u, V(1. / .9))) / 2.4 - B) / max(S, V(1e-20));
            stp = min(u.x, min(u.y, u.z)) / .8;
            if (stp >= 1.) { s = 1.; t = 1.; break; }
        }
        if (i < 120.) p = q;
        else if (i < 124.) {
            k = sign(cos(V(1.57 * i + .8, 1.57 * i + 2.34, 3.14 * i + 3.14))) * .025;
            p = q + k;
        } else p = q + L * t;
        v = 2.;
        p.zy *= mat2(-.41615, .9093, -.9093, -.41615);
        R = length(p.xz);
        p = mod(V(log(R) - iTime, p.y / R + R * 3., atan(p.x, p.z) * v - iTime) / .9, v) - 1.;
        for (m = 0.; m++ < 9.;) { v *= e = 1.6 / dot(p, p); p = mod(p * e + 1., 2.) - 1.; }
        f = length(p.xy) / v;
        j = f * R;
        if (i < 120.) {
            g += .01 / exp(f * 300.);
            if (s < 1. && j < .002) s = 1., h = q;
            q += d * j * .7;
            if (s > 0. && g >= 1.) i = 119.;
        } else if (i < 124.) n += k * j;
        else {
            s = min(s, 5. * j / t);
            t += clamp(j * .8, .01, .25);
            if (s <= stp) break;
        }
    }
    E = J(n);
    s = .2 + .8 * s;
    g = pow(clamp(g, .12, 1.), 1.3);
    q = t > .04
        ? (V(.8, .78, .75) * (C * max(dot(n, L), 0.) * s * 1.4 + (E * .5 + V(.1, .12, .18)) * g) * g
           + C * pow(max(dot(reflect(d, n), L), 0.), 40.) * s * 1.5) * .68 * (1. - pow(1. + dot(n, d), 5.))
        : C * dot(E, V(.33));
    o = vec4(pow(1. - exp(-2.4 * q), V(.9)), 1);
}
