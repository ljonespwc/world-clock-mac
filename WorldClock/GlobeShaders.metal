#include <metal_stdlib>
using namespace metal;

struct GlobeUniforms {
    float2 viewportSize;
    float cameraDistance;
    float yaw;
    float pitch;
    float3 sunDirection;
};

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

vertex VertexOut globeVertex(uint vertexID [[vertex_id]]) {
    const float2 positions[3] = {
        float2(-1.0, -1.0),
        float2( 3.0, -1.0),
        float2(-1.0,  3.0)
    };
    VertexOut out;
    out.position = float4(positions[vertexID], 0.0, 1.0);
    out.uv = positions[vertexID] * 0.5 + 0.5;
    return out;
}

float hash21(float2 point) {
    point = fract(point * float2(123.34, 456.21));
    point += dot(point, point + 45.32);
    return fract(point.x * point.y);
}

float valueNoise(float2 point) {
    float2 cell = floor(point);
    float2 local = fract(point);
    local = local * local * (3.0 - 2.0 * local);
    float a = hash21(cell);
    float b = hash21(cell + float2(1.0, 0.0));
    float c = hash21(cell + float2(0.0, 1.0));
    float d = hash21(cell + float2(1.0, 1.0));
    return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

float3 rotateToLocal(float3 point, float yaw, float pitch) {
    float cp = cos(-pitch);
    float sp = sin(-pitch);
    float3 unpitched = float3(point.x, cp * point.y - sp * point.z, sp * point.y + cp * point.z);
    float cy = cos(-yaw);
    float sy = sin(-yaw);
    return float3(cy * unpitched.x + sy * unpitched.z, unpitched.y, -sy * unpitched.x + cy * unpitched.z);
}

fragment float4 globeFragment(
    VertexOut in [[stage_in]],
    constant GlobeUniforms &uniforms [[buffer(0)]],
    texture2d<float> dayTexture [[texture(0)]],
    texture2d<float> nightTexture [[texture(1)]],
    sampler globeSampler [[sampler(0)]]) {
    float2 pixel = in.uv * uniforms.viewportSize;
    float2 centered = (pixel - 0.5 * uniforms.viewportSize) / uniforms.viewportSize.y;
    float tangent = tan(M_PI_F / 6.2);
    float3 rayOrigin = float3(0.0, 0.0, uniforms.cameraDistance);
    float3 rayDirection = normalize(float3(centered.x * 2.0 * tangent, centered.y * 2.0 * tangent, -1.0));

    float b = dot(rayOrigin, rayDirection);
    float c = dot(rayOrigin, rayOrigin) - 1.0;
    float discriminant = b * b - c;

    float radialDistance = length(centered);
    float centerLift = 1.0 - smoothstep(0.06, 0.74, radialDistance);
    float3 outerInk = float3(0.010, 0.015, 0.022);
    float3 innerInk = float3(0.040, 0.054, 0.068);
    float3 background = mix(outerInk, innerInk, centerLift);
    background += 0.005 * valueNoise(pixel / 300.0);

    if (discriminant < 0.0) {
        float aura = smoothstep(-0.11, 0.0, discriminant) * 0.08;
        return float4(background + aura * float3(0.35, 0.65, 0.82), 1.0);
    }

    float distance = -b - sqrt(discriminant);
    float3 viewNormal = normalize(rayOrigin + distance * rayDirection);
    float3 localNormal = normalize(rotateToLocal(viewNormal, uniforms.yaw, uniforms.pitch));

    float longitude = atan2(localNormal.x, localNormal.z);
    float latitude = asin(clamp(localNormal.y, -1.0, 1.0));
    float2 mapUV = float2(longitude / (2.0 * M_PI_F) + 0.5, 0.5 - latitude / M_PI_F);
    float3 earth = dayTexture.sample(globeSampler, mapUV).rgb;
    float3 lights = nightTexture.sample(globeSampler, mapUV).rgb;

    float longitudeGrid = 1.0 - smoothstep(0.0, 0.018, abs(fract(mapUV.x * 24.0) - 0.5));
    float latitudeGrid = 1.0 - smoothstep(0.0, 0.028, abs(fract(mapUV.y * 12.0) - 0.5));
    float grid = max(longitudeGrid, latitudeGrid) * 0.16;
    earth = mix(earth, float3(0.78, 0.72, 0.58), grid * 0.42);

    float daylight = dot(localNormal, normalize(uniforms.sunDirection));
    float dayBlend = smoothstep(-0.08, 0.10, daylight);
    float diffuse = 0.38 + 0.62 * max(daylight, 0.0);
    float3 dayColor = earth * diffuse + 0.026 * float3(1.0, 0.78, 0.45);
    float3 nightColor = earth * 0.018 + lights * 1.38;
    float3 color = mix(nightColor, dayColor, dayBlend);

    float rim = pow(1.0 - max(dot(viewNormal, -rayDirection), 0.0), 3.2);
    color += rim * mix(float3(0.10, 0.25, 0.38), float3(0.35, 0.68, 0.84), dayBlend) * 0.72;
    color = pow(max(color, 0.0), float3(0.92));
    return float4(color, 1.0);
}
