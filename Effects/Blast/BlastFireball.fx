// CelestialAerus — BlastFireball
// ps_3_0. Generic celestial fire burst (shared fallback + Celestial
// Fireball identity): churning flame body + rising lick + ember sparks.
// Drawn as a single scaled quad.
sampler uImage0 : register(s0);
sampler uImage1 : register(s1);
float uTime;
matrix uWorldViewProjection;

float uProgress;
float uSeed;
float4 uColorEdge;
float4 uColorCore;
float4 uColorAccent;
float4 uColorGlow;
float uIntensity;

struct VertexShaderInput
{
    float4 Position : POSITION0;
    float4 Color : COLOR0;
    float2 TextureCoordinates : TEXCOORD0;
};

struct VertexShaderOutput
{
    float4 Position : SV_POSITION;
    float4 Color : COLOR0;
    float2 TextureCoordinates : TEXCOORD0;
};

VertexShaderOutput VertexShaderFunction(in VertexShaderInput input)
{
    VertexShaderOutput output = (VertexShaderOutput)0;
    output.Position = mul(input.Position, uWorldViewProjection);
    output.Color = input.Color;
    output.TextureCoordinates = input.TextureCoordinates;
    return output;
}

float hash21(float2 p)
{
    p = frac(p * float2(234.34, 435.345) + uSeed * 0.0151);
    p += dot(p, p + 34.23);
    return frac(p.x * p.y);
}

float4 PixelShaderFunction(VertexShaderOutput input) : COLOR0
{
    float4 color = input.Color;
    float2 uv = input.TextureCoordinates;
    float2 p = uv - 0.5;
    float r = length(p) * 2.0;
    float t = uTime * 2.6 + uSeed * 0.67;

    // Churning flame: two noise octaves, domain-warped.
    float2 w = uv * 3.0 + float2(t * 0.4, -t * 0.7) + uSeed * 0.19;
    float n1 = tex2D(uImage1, w).r;
    float n2 = tex2D(uImage1, w * 1.9 + n1 * 0.35).r;
    float churn = n1 * 0.55 + n2 * 0.45;

    // Flame body biased upward + radial falloff, eroded by noise.
    float body = saturate(1.0 - r * 1.1 + (churn - 0.5) * 0.9 - p.y * 0.6 - uProgress * 0.5);
    body = pow(saturate(body), 1.5);

    // Inner white-hot heart.
    float heart = exp(-r * 5.5) * (1.0 - uProgress) * 1.5;

    // Ember sparks.
    float2 cell = floor(uv * 26.0);
    float h = hash21(cell);
    float spark = step(0.97, h) * saturate(1.0 - r * 1.3)
        * (0.4 + 0.6 * sin(t * 11.0 + h * 50.0));

    // Accent rim late in the blast.
    float rim = saturate(1.0 - abs(r - uProgress * 0.85) * 10.0) * (1.0 - uProgress) * 0.6;

    float3 col = lerp(uColorEdge.rgb, uColorCore.rgb, saturate(body * 1.4)) + uColorAccent.rgb * rim + uColorCore.rgb * heart * 1.4 + uColorAccent.rgb * spark * 1.8 + uColorGlow.rgb * saturate(1.0 - r * 2.0) * (1.0 - uProgress) * 0.5;

    float alpha = saturate((body + heart * 0.8 + spark * 0.8 + rim * 0.7)
        * (1.0 - uProgress * 0.9) * uIntensity);
    return float4(col * uIntensity, alpha) * color;
}

technique Technique1
{
    pass BlastPass
    {
        VertexShader = compile vs_3_0 VertexShaderFunction();
        PixelShader = compile ps_3_0 PixelShaderFunction();
    }
}
