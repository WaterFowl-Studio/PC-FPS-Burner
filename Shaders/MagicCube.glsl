// I give you permission to do anything you want this the codes below!

// Glass Superquadric v5-fix

// Sets the refraction ratio used when light enters the glass surface.
#define ETA_GLASS  0.67
// Sets the thickness offset between the outer and inner glass shells.
#define GLASS_WALL 0.05
// Defines the hit threshold used for surface intersection checks.
#define DIST_EPS   0.003
// Defines the world position of the key light.
#define KEY_POS    vec3(-1.5, 2.5, -3.0)
// Defines the world position of the back light.
#define BACK_POS   vec3(0.0, 0.8, 4.0)
// Defines the color and intensity of the key light.
#define KEY_COL    (vec3(0.7, 0.85, 1.0) * 2.5)
// Defines the color and intensity of the back light.
#define BACK_COL   (vec3(1.0, 0.82, 0.55) * 8.0)
// Marks a raymarch result as no material hit.
#define MAT_NONE   0.0
// Marks a hit on the outer glass surface.
#define MAT_OUTER  1.0
// Marks a hit on the inner glass surface.
#define MAT_INNER  2.0

// Stores hit distance, normal, material id, and world position.
struct Hit { float t; vec3 n; float mat; vec3 p; };
// Stores the current 2D rotation matrix used in shape deformation.
mat2  ROT;
// Tracks the minimum distance to the surface for the glow effect.
float GLOW = 9.0;

// Applies ACES-like tone mapping and clamps the result to display range.
vec3 ACES(vec3 x){ return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.); }

// Returns the procedural sky and light contribution in a given ray direction.
vec3 sky(vec3 rd) {
    // Creates a wide back-light lobe for soft background illumination.
    float bt = pow(max(dot(rd, normalize(BACK_POS)), 0.0), 6.0);
    // Creates a sharper back-light highlight.
    float bs = pow(max(dot(rd, normalize(BACK_POS)), 0.0), 40.0);
    // Creates a key-light directional glow.
    float kt = pow(max(dot(rd, normalize(KEY_POS)),  0.0), 8.0);
    // Builds a vertical sky gradient from dark lower tones to brighter upper tones.
    vec3 s   = mix(vec3(0.05,0.07,0.13), vec3(0.18,0.25,0.42),
                   clamp(rd.y*0.5+0.5, 0.0, 1.0));
    // Adds back light bloom, back light specular feel, and key light tint to the sky.
    s += BACK_COL*0.08*bt + BACK_COL*0.9*bs + KEY_COL*0.15*kt;
    // Returns the final sky color.
    return s;
}

// Pure SDF — no side effects
// Evaluates the base signed distance field for the superquadric shape.
float sqBase(vec3 p) {
    // Rotates the point in the XY plane.
    p.xy *= ROT; p.xz *= ROT;
    // Raises coordinates to the fourth power to form the superquadric profile.
    vec3 q = p*p*p*p;
    // Converts the powered coordinates into a signed distance estimate.
    return pow(dot(q,q), 0.125) - 0.5;
}
// Evaluates the outer shell SDF and updates the glow tracker.
float outerSDF(vec3 p) {
    // Gets the base distance to the outer surface.
    float d = sqBase(p);
    // Stores the closest outer-surface distance seen so far for glow rendering.
    GLOW = min(GLOW, abs(d));
    // Returns the outer surface distance.
    return d;
}
// Evaluates the inner shell SDF by offsetting the base shape inward.
float innerSDF(vec3 p) { return sqBase(p) - GLASS_WALL; }

// Perturbs a normal with a high-frequency pattern to create subtle surface detail.
vec3 dotNormal(vec3 p, vec3 n) {
    // Copies the input position so the original is preserved.
    vec3 lp = p; lp.xy *= ROT; lp.xz *= ROT;
    // Samples sine waves for procedural micro-surface variation.
    vec3 S  = sin(123.0*lp);
    // Computes the derivative of the sine field.
    vec3 dS = cos(123.0*lp)*123.0;
    // Builds a gradient-like perturbation vector.
    vec3 g  = vec3(dS.x*S.y*S.z, S.x*dS.y*S.z, S.x*S.y*dS.z);
    // Blends the perturbation into the original normal and normalizes it.
    return normalize(n + 0.022*g);
}

// Estimates the normal of the outer shell using finite differences and detail perturbation.
vec3 normalOuter(vec3 p) {
    // Defines a small epsilon offset for gradient sampling.
    vec3 e = vec3(0.0002,0,0);
    // Samples the outer SDF at the current point.
    float d = outerSDF(p);
    // Builds and normalizes the gradient, then applies micro detail.
    return dotNormal(p, normalize(vec3(
        outerSDF(p+e.xyy)-d, outerSDF(p+e.yxy)-d, outerSDF(p+e.yyx)-d)));
}
// Estimates the normal of the inner shell using finite differences.
vec3 normalInner(vec3 p) {
    // Defines a small epsilon offset for gradient sampling.
    vec3 e = vec3(0.0002,0,0);
    // Samples the inner SDF at the current point.
    float d = innerSDF(p);
    // Builds and normalizes the gradient from inner SDF samples.
    return normalize(vec3(
        innerSDF(p+e.xyy)-d, innerSDF(p+e.yxy)-d, innerSDF(p+e.yyx)-d));
}

// Raymarches either the outer shell or the inside volume depending on the state flag.
Hit march(vec3 ro, vec3 rd, bool inside) {
    // Starts the ray a small distance away from the origin to avoid self-hit issues.
    float t = 0.01;
    // Performs a fixed maximum number of raymarch steps.
    for (int i = 0; i < 128; i++) {
        // Computes the current sample position along the ray.
        vec3  p  = ro + rd*t;
        // Switches logic depending on whether the ray is currently inside the glass.
        if (inside) {
            // Samples distance to the inner shell.
            float dI = innerSDF(p);
            // Inside glass: dI is negative. Exit when dI crosses zero.
            // Returns a hit when the ray reaches the inner boundary.
            if (dI >= -DIST_EPS)
                return Hit(t, normalInner(p), MAT_INNER, p);
            // Advances through the interior using the negative distance magnitude.
            t += max(-dI*0.85, 0.001);
        } else {
            // Samples distance to the outer shell.
            float dO = outerSDF(p);
            // Returns a hit when the ray reaches the outer surface.
            if (dO < DIST_EPS)
                return Hit(t, normalOuter(p), MAT_OUTER, p);
            // Advances toward the surface using the positive SDF value.
            t += max(dO*0.85, 0.001);
        }
        // Stops marching if the ray has gone far enough without a hit.
        if (t > 20.0) break;
    }
    // Returns a no-hit result at the far distance.
    return Hit(20.0, vec3(0,1,0), MAT_NONE, ro+rd*20.0);
}

// Computes specular light contribution from reflected direction and hit position.
vec3 spec(vec3 refl, vec3 p) {
    // Computes normalized direction from the point to the back light.
    vec3 bld = normalize(BACK_POS-p);
    // Computes normalized direction from the point to the key light.
    vec3 kld = normalize(KEY_POS-p);
    // Returns combined sharp highlights from both lights.
    return BACK_COL*pow(max(dot(refl,bld),0.0),96.0)*0.8
          +KEY_COL *pow(max(dot(refl,kld),0.0),48.0)*0.4;
}

// Traces reflection and refraction through the glass object.
vec3 traceGlass(vec3 ro, vec3 rd) {
    // Finds the first intersection with the outer surface.
    Hit h1 = march(ro, rd, false);
    // Returns the sky immediately if nothing was hit.
    if (h1.mat == MAT_NONE) return sky(rd);

    // Stores the outer-surface normal.
    vec3  n1   = h1.n;
    // Computes the cosine term between ray and normal.
    float cs1  = dot(rd, n1);
    // Approximates Fresnel reflectance at the first interface.
    float fre1 = pow(1.0-abs(cs1), 5.0);
    // Computes the reflected ray at the outer surface.
    vec3  refl1= reflect(rd, n1);
    // Computes the refracted ray entering the glass.
    vec3  refr1= refract(rd, -sign(cs1)*n1, ETA_GLASS);

    // Defines the absorption tint of the glass volume.
    vec3 glassTint = vec3(0.80, 0.96, 0.93);
    // Initializes the refracted color accumulator.
    vec3 refr_col  = vec3(0.0);

    // Continues with transmission only if refraction is valid.
    if (length(refr1) > 0.001) {
        // Step well inside before marching
        // Offsets the starting point inward to avoid re-hitting the same surface.
        vec3 p1 = h1.p + refr1*(DIST_EPS*8.0);
        // Marches from inside the glass toward the inner boundary.
        Hit  h2 = march(p1, refr1, true);

        // Applies exponential absorption based on travel distance through the volume.
        vec3 absorbed = exp(-0.07*h2.t*(1.0-glassTint));

        // Uses direct sky transmission if the inner march somehow misses.
        if (h2.mat == MAT_NONE) {
            // Tints the transmitted sky color.
            refr_col = sky(refr1)*glassTint;
        } else {
            // Stores the inner-surface normal.
            vec3  n2   = h2.n;
            // Computes the cosine term at the exit interface.
            float cs2  = dot(refr1, n2);
            // Approximates Fresnel reflectance at the exit interface.
            float fre2 = pow(1.0-abs(cs2), 5.0);
            // Computes the internal reflection ray at the inner surface.
            vec3  refl2= reflect(refr1, n2);
            // Computes the exit refraction ray back into air.
            vec3  refr2= refract(refr1, -sign(cs2)*n2, 1.0/ETA_GLASS);

            // Chooses exit refraction when available, otherwise falls back to reflection.
            vec3 exit_col = (length(refr2) > 0.001) ? sky(refr2) : sky(refl2);
            // Mixes exit transmission with internal reflection using Fresnel.
            exit_col = mix(exit_col, sky(refl2), fre2);
            // Adds specular highlight from the inner exit point.
            exit_col += spec(refl2, h2.p);

            // Applies absorption to the exiting light.
            refr_col = exit_col * absorbed;
        }
    } else {
        // Falls back to reflection when total internal reflection or invalid refraction occurs.
        refr_col = sky(refl1);
        // Forces full reflection weight in this case.
        fre1 = 1.0;
    }

    // Computes the reflected color from the outer surface.
    vec3 refl_col = sky(refl1) + spec(refl1, h1.p);
    // Mixes refraction and reflection using outer-surface Fresnel.
    vec3 col      = mix(refr_col, refl_col, fre1);
    // Adds an extra softened reflection contribution for richer highlights.
    col          += spec(refl1, h1.p)*(1.0-fre1)*0.25;

    // Returns the final traced glass color.
    return col;
}

// Builds a camera basis matrix from camera position and target.
mat3 setCamera(vec3 ro, vec3 ta) {
    // Computes the forward direction from camera to target.
    vec3 cw=normalize(ta-ro);
    // Computes the right direction using the world up vector.
    vec3 cu=normalize(cross(cw,vec3(0,1,0)));
    // Returns the camera basis matrix: right, up, forward.
    return mat3(cu,cross(cu,cw),cw);
}

// Main fragment shader entry point.
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    // Updates the rotation matrix over time for animated shape twisting.
    ROT  = mat2(cos(0.3*iTime+vec4(0,11,33,0)));
    // Resets the glow tracker for this pixel.
    GLOW = 9.0;

    // Converts fragment coordinates into centered normalized screen space.
    vec2 uv = (fragCoord-0.5*iResolution.xy)/iResolution.y;
    // Converts mouse coordinates into centered normalized screen space.
    vec2 mo = (iMouse.xy -0.5*iResolution.xy)/iResolution.y;
    // Uses a default camera control offset when the mouse is inactive.
    mo = mix(vec2(0.22,0.06), mo, sign(abs(mo.x)+abs(mo.y)));

    // Builds the camera position from mouse-driven orbit and elevation controls.
    vec3 ro = vec3(cos(mo.x*3.14)*3.0, 0.2+mo.y*1.5, -3.0+sin(mo.x*3.14)*0.8);
    // Sets the camera target at the scene origin.
    vec3 ta = vec3(0.0);
    // Computes the camera basis matrix.
    mat3 ca = setCamera(ro, ta);
    // Builds the normalized ray direction for this pixel.
    vec3 rd = ca*normalize(vec3(uv,1.9));

    // Traces the scene color through the glass object.
    vec3 col = traceGlass(ro, rd);

    // Computes a screen-space glow amount from the nearest outer-surface distance.
    float gs = clamp(0.003/max(GLOW,0.002), 0.0, 0.35);
    // Adds a blue glow tint around the object.
    col += vec3(0.25,0.5,1.0)*gs;

    // Applies tone mapping to compress high dynamic range values.
    col = ACES(col);
    // Applies gamma correction for display output.
    col = pow(max(col,0.0), vec3(0.4545));
    // Applies a contrast-like smooth curve to the final color.
    col = col*0.1+0.9*col*col*(3.0-2.0*col);

    // Converts fragment coordinates to normalized 0–1 screen space.
    vec2 q = fragCoord/iResolution.xy;
    // Applies vignette darkening toward the screen edges.
    col *= 0.55+0.45*pow(16.*q.x*q.y*(1.-q.x)*(1.-q.y),0.1);

    // Writes the final pixel color with full opacity.
    fragColor = vec4(col,1.0);
}
