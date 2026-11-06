#include <metal_stdlib>
using namespace metal;

// Original analytic light field. One colorEffect pass, no textures, noise, particle state,
// ray march, neighbour sampling, or unbounded iteration. All phase inputs are reduced on CPU.
static float bell(float distance, float width) {
    float q = distance / max(width, 0.001f);
    return exp(-q * q);
}

static float lens(float2 p, float2 centre, float2 axes) {
    float2 q = (p - centre) / max(axes, float2(0.001f));
    return exp(-dot(q, q) * 1.65f);
}

[[ stitchable ]] half4 presenceLight(float2 position, half4 input,
                                     float2 size, float2 centre, float scale,
                                     float4 a, float4 b, float family,
                                     float dark, float strength, float response) {
    float2 p = (position - centre) / max(scale, 1.0f);
    float2 uv = position / max(size, float2(1.0f));
    float3 blue = mix(float3(0.18, 0.40, 0.67), float3(0.24, 0.46, 0.75), dark);
    float3 aqua = mix(float3(0.30, 0.68, 0.74), float3(0.35, 0.74, 0.80), dark);
    float3 frost = mix(float3(0.80, 0.90, 0.96), float3(0.62, 0.82, 0.92), dark);
    float3 warm = mix(float3(0.92, 0.75, 0.59), float3(0.76, 0.54, 0.40), dark);
    float3 ink = float3(0.16, 0.29, 0.45);
    float3 color = blue;
    float alpha = 0.0f;

    if (family < 2.5f) {
        // The transmitted ambient light extends beyond the finite Canvas membranes.
        float pool = lens(p, float2(0.04, 0.03), float2(0.54, 0.43));
        float reflected = lens(p, float2(-0.17, 0.24), float2(0.62, 0.21));
        float apricot = lens(p, float2(0.30, -0.10), float2(0.32, 0.38));
        color = mix(aqua, blue, 0.3f + 0.15f * sin(p.x * 4.0f + a.x));
        color = mix(color, warm, apricot * (family < 0.5f ? 0.45f : 0.12f));
        alpha = pool * mix(0.17f, 0.18f, dark) + reflected * 0.06f;
        alpha += response * lens(p, float2(0.05, -0.07), float2(0.40, 0.31)) * 0.065f;
    } else if (family < 3.5f) {
        // Sound: a broad wavefront crossing the whole space. Different depths drift
        // independently. Fronts are wide light volumes, never an oscilloscope trace.
        float bend = p.y + 0.19f * sin(p.x * 2.9f + a.x)
                         + 0.055f * sin(p.x * 5.2f - a.y);
        float nearFront = bell(bend - 0.10f - 0.025f * sin(b.x), 0.135f);
        float farBend = p.y + 0.13f * sin(p.x * 3.5f + a.z + 0.8f);
        float farFront = bell(farBend + 0.16f, 0.17f);
        float trough = bell(bend - 0.29f, 0.13f);
        float caustic = bell(bend + 0.018f + 0.013f * sin(p.x * 7.0f + b.z), 0.010f);
        float secondLip = bell(farBend + 0.28f, 0.017f);
        float refracted = bell(bend + 0.043f, 0.029f);
        float depth = 0.5f + 0.5f * sin(p.x * 2.2f + a.w);
        color = mix(blue, aqua, nearFront * 0.68f + depth * 0.20f);
        color = mix(color, ink, trough * 0.35f + refracted * 0.32f);
        color = mix(color, frost, caustic * 0.80f + secondLip * 0.40f + farFront * 0.12f);
        alpha = nearFront * 0.63f + farFront * 0.36f + trough * 0.19f + caustic * 0.12f + secondLip * 0.10f;
        alpha *= 0.70f + 0.30f * lens(p, float2(0.17, 0.02), float2(1.2, 0.7));
        alpha += response * bell(bend - 0.025f, 0.15f) * 0.08f;
    } else if (family < 4.5f) {
        // Sight: generous, asymmetric curtains. A light/dark boundary moves through
        // a sheet of color; there is no closed ribbon, flame tip or tracking target.
        float curtain = p.x - 0.18f * sin(p.y * 2.7f + a.y)
                            - 0.055f * sin(p.y * 5.2f - a.z);
        float cold = bell(curtain + 0.16f, 0.17f);
        float middle = bell(curtain - 0.12f, 0.15f);
        float warmth = bell(curtain - 0.37f, 0.19f);
        float lip = bell(curtain - 0.012f + 0.012f * sin(p.y * 4.1f + b.y), 0.012f);
        float secondLip = bell(curtain - 0.27f + 0.018f * sin(p.y * 3.2f - b.x), 0.017f);
        float thickness = bell(curtain + 0.021f, 0.028f);
        float falloff = lens(p, float2(0.10, 0.02), float2(0.84, 0.85));
        color = mix(blue, aqua, middle * 0.72f);
        color = mix(color, warm, warmth * 0.83f);
        color = mix(color, ink, thickness * 0.28f);
        color = mix(color, frost, lip * 0.76f + secondLip * 0.42f);
        alpha = (cold * 0.61f + middle * 0.46f + warmth * 0.43f + lip * 0.13f + secondLip * 0.10f) * falloff;
        alpha += response * bell(curtain - 0.06f, 0.19f) * falloff * 0.08f;
    } else {
        // Emotion: three coexisting volumes. Nothing is erased, conquered, cleared
        // or recolored as an outcome. Their intersections hold a quiet depth.
        float2 q = p + float2(0.09f * sin(p.y * 4.1f + a.x),
                             0.08f * sin(p.x * 3.7f - a.z));
        float rBlue = length((q - float2(-0.20f + 0.025f * sin(a.y), -0.01f)) / float2(0.45, 0.39));
        float rAqua = length((q - float2(0.20f, 0.16f + 0.027f * sin(a.w))) / float2(0.43, 0.37));
        float rWarm = length((q - float2(0.26f + 0.022f * sin(b.x), -0.25f)) / float2(0.38, 0.43));
        float blueVolume = 1.0f - smoothstep(0.25f, 1.30f, rBlue);
        float aquaVolume = 1.0f - smoothstep(0.25f, 1.30f, rAqua);
        float warmVolume = 1.0f - smoothstep(0.25f, 1.30f, rWarm);
        float total = blueVolume + aquaVolume + warmVolume;
        float backWeight = blueVolume + warmVolume;
        // A small aqueous transmission floor prevents a normalized empty rear layer
        // from cutting a false boundary through the still-present foreground face.
        float3 backColor = (blue * blueVolume + warm * warmVolume + aqua * 0.02f) / (backWeight + 0.02f);
        float3 transmitted = (blue * blueVolume + aqua * aquaVolume + warm * warmVolume) / max(total, 0.001f);
        // One near aqueous face passes in front of the two quieter rear volumes.
        // Keep transmission in its interior, but give its overlap a definite sidedness.
        float nearFace = 1.0f - smoothstep(0.74f, 0.95f, rAqua);
        float3 nearColor = mix(aqua, frost, lens(q, float2(0.12f, 0.10f), float2(0.28f, 0.26f)) * 0.16f);
        color = mix(transmitted, mix(backColor, nearColor, 0.82f), nearFace * 0.66f);
        float intersection = blueVolume * aquaVolume;
        // A spatial gate interrupts the edge before it can become a glowing ring.
        // On one side is the broad transmitted face; on the other, finite contact shade.
        float overlapGate = lens(q, float2(-0.05f, -0.03f), float2(0.40f, 0.31f))
                          * smoothstep(0.12f, 0.53f, backWeight);
        float seam = rAqua - 0.87f;
        float nearLip = bell(seam, 0.019f) * overlapGate;
        float contactShade = bell(seam - 0.045f, 0.048f) * overlapGate;
        float transmission = bell(seam + 0.055f, 0.075f) * overlapGate;
        color = mix(color, ink, contactShade * 0.29f + intersection * 0.10f);
        color = mix(color, frost, nearLip * 0.67f + transmission * 0.13f);
        alpha = min(0.75f, total * 0.55f) + nearLip * 0.07f;
        alpha += response * intersection * 0.12f;
    }

    // A soft upper quiet zone and finite-alpha clamp. The view remains transparent:
    // system theme, stable text and native controls are not included in this effect.
    float topQuiet = smoothstep(0.015f, 0.24f, uv.y);
    alpha *= strength * topQuiet;
    alpha = clamp(alpha, 0.0f, 0.82f);
    color = clamp(color, 0.0f, 1.0f);
    return half4(half3(color * alpha), half(alpha)) * input.a;
}
