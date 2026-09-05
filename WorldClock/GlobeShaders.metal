#include <metal_stdlib>
using namespace metal;

struct GlobeUniforms {
    float2 viewportSize;
    float cameraDistance;
    float yaw;
    float pitch;
    float3 sunDirection;
    float3 backgroundColor;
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

float3 rotateToLocal(float3 point, float yaw, float pitch) {
    float cp = cos(-pitch);
    float sp = sin(-pitch);
    float3 unpitched = float3(point.x, cp * point.y - sp * point.z, sp * point.y + cp * point.z);
    float cy = cos(-yaw);
    float sy = sin(-yaw);
    return float3(cy * unpitched.x + sy * unpitched.z, unpitched.y, -sy * unpitched.x + cy * unpitched.z);
}

fragment float4 enamelGlobeFragment(
    VertexOut in [[stage_in]],
    constant GlobeUniforms &uniforms [[buffer(0)]],
    texture2d<float> dayTexture [[texture(0)]],
    texture2d<float> nightTexture [[texture(1)]],
    texture2d<float> normalTexture [[texture(2)]],
    texture2d<float> roughnessTexture [[texture(3)]],
    sampler globeSampler [[sampler(0)]]) {
    float2 pixel = in.uv * uniforms.viewportSize;
    float2 centered = (pixel - 0.5 * uniforms.viewportSize) / uniforms.viewportSize.y;
    float tangent = tan(M_PI_F / 6.2);
    float3 rayOrigin = float3(0.0, 0.0, uniforms.cameraDistance);
    float3 rayDirection = normalize(float3(centered.x * 2.0 * tangent, centered.y * 2.0 * tangent, -1.0));

    float b = dot(rayOrigin, rayDirection);
    float c = dot(rayOrigin, rayOrigin) - 1.0;
    float discriminant = b * b - c;

    if (discriminant < 0.0) {
        float aura = smoothstep(-0.11, 0.0, discriminant) * 0.08;
        return float4(uniforms.backgroundColor + aura * float3(0.35, 0.65, 0.82), 1.0);
    }

    float distance = -b - sqrt(discriminant);
    float3 viewNormal = normalize(rayOrigin + distance * rayDirection);
    float3 localNormal = normalize(rotateToLocal(viewNormal, uniforms.yaw, uniforms.pitch));

    float longitude = atan2(localNormal.x, localNormal.z);
    float latitude = asin(clamp(localNormal.y, -1.0, 1.0));
    float2 mapUV = float2(longitude / (2.0 * M_PI_F) + 0.5, 0.5 - latitude / M_PI_F);
    float3 earth = dayTexture.sample(globeSampler, mapUV).rgb;
    float3 lights = nightTexture.sample(globeSampler, mapUV).rgb;

    // Maps use an east/north/outward tangent basis. Their green channel points
    // north even though the sampled image's V coordinate increases southward.
    float3 east = float3(cos(longitude), 0.0, -sin(longitude));
    float3 north = cross(localNormal, east);
    float3 tangentNormal = normalTexture.sample(globeSampler, mapUV).xyz * 2.0 - 1.0;
    float3 normal = normalize(east * tangentNormal.x + north * tangentNormal.y
        + localNormal * tangentNormal.z);
    float roughness = clamp(roughnessTexture.sample(globeSampler, mapUV).r, 0.32, 0.65);
    float3 sun = normalize(uniforms.sunDirection);
    float3 view = normalize(rotateToLocal(-rayDirection, uniforms.yaw, uniforms.pitch));

    // Relief shapes the enamel surface, while the geometric normal keeps the
    // real solar terminator and settlement lights anchored to time.
    float daylight = dot(localNormal, sun);
    float dayBlend = smoothstep(-0.08, 0.10, daylight);
    float diffuse = max(dot(normal, sun), 0.0);
    float3 halfway = normalize(sun + view + float3(0.0, 0.000001, 0.0));
    float ndh = max(dot(normal, halfway), 0.0);
    float vdh = max(dot(view, halfway), 0.0);

    // A broad dielectric sheen varies with the authored roughness map. A
    // restrained smooth topcoat keeps the globe polished rather than glossy.
    float exponent = max(2.0 / pow(roughness, 4.0) - 2.0, 2.0);
    float fresnel = 0.035 + 0.965 * pow(1.0 - vdh, 5.0);
    float specular = pow(ndh, exponent) * (exponent + 2.0) / 8.0
        * fresnel * diffuse;
    float coat = pow(max(dot(localNormal, halfway), 0.0), 48.0)
        * 0.10 * max(daylight, 0.0);
    float3 dayColor = earth * (0.045 + 1.05 * diffuse)
        + float3(1.0, 0.96, 0.88) * (specular * 0.45 + coat);
    float3 nightColor = earth * 0.012 + lights * 1.7;
    float3 color = mix(nightColor, dayColor, dayBlend);

    float rim = pow(1.0 - max(dot(viewNormal, -rayDirection), 0.0), 3.2);
    color += rim * mix(float3(0.10, 0.25, 0.38), float3(0.35, 0.68, 0.84), dayBlend) * 0.72;
    color = pow(max(color, 0.0), float3(0.92));
    return float4(color, 1.0);
}
