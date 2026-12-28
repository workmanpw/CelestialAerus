// CelestialAerus — BlastAncientHatchet
// ps_3_0. Weapon-unique explosion: roaring directional flame with ember
// sparks. Drawn as a single scaled quad; all shaping happens in-shader
// (Radiance technique). Palette arrives via uColorEdge/Core/Accent/Glow.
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
    p = frac(p * float2(234.34, 435.345) + uSeed * 0.0137);
    p += dot(p, p + 34.23);
    return frac(p.x * p.y);
}

float4 PixelShaderFunction(VertexShaderOutput input) : COLOR0
{
    float4 color = input.Color;
    float2 uv = input.TextureCoordinates;
    float2 p = uv - 0.5;
    float r = length(p) * 2.0;
    float t = uTime * 3.0 + uSeed * 0.71;

    // Rising flame: noise stretched vertically, biased upward.
    float2 nuv = float2(uv.x * 3.0 + uSeed * 0.13, uv.y * 1.4 - t * 0.55);
    float n = tex2D(uImage1, nuv).r * 0.6 + tex2D(uImage1, nuv * 2.3 + 0.37).r * 0.4;
    float lick = n * 0.55 - p.y * 0.9;           // flames prefer the top half
    float body = saturate(1.0 - r * 1.15 + lick * 0.8 - uProgress * 0.55);
    body = pow(saturate(body), 1.6);

    // Expanding scorch ring late in the blast.
    float ringR = uProgress * 0.9;
    float ring = saturate(1.0 - abs(r - ringR) * 9.0) * (1.0 - uProgress) * 0.8;

    // Ember sparks: hash cells that flicker near the rim.
    float2 cell = floor(uv * 24.0);
    float h = hash21(cell);
    float spark = step(0.965, h) * saturate(1.0 - r * 1.4) * (0.5 + 0.5 * sin(t * 9.0 + h * 40.0));

    float3 col = lerp(uColorEdge.rgb, uColorCore.rgb, saturate(body * 1.3));
    col = lerp(col, uColorAccent.rgb, ring * 0.7);
    col += uColorAccent.rgb * spark * 2.0;

    // Soft under-glow.
    float glow = saturate(1.0 - r * 1.8) * (1.0 - uProgress) * 0.5;
    col += uColorGlow.rgb * glow;

    float alpha = saturate((body * 1.2 + ring * 0.8 + spark * 0.9 + glow * 0.6)
        * (1.0 - uProgress) * uIntensity);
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
