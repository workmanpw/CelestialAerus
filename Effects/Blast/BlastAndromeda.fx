// CelestialAerus — BlastAndromeda
// ps_3_0. Galaxy nova: spiral dust arms + expanding shock ring + core
// flash. Drawn as a single scaled quad.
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

float4 PixelShaderFunction(VertexShaderOutput input) : COLOR0
{
    float4 color = input.Color;
    float2 uv = input.TextureCoordinates;
    float2 p = uv - 0.5;
    float r = length(p) * 2.0;
    float ang = atan2(p.y, p.x);
    float t = uTime * 0.9 + uSeed * 0.37;

    // Spiral dust arms: log-spiral winding outward.
    float arms = abs(sin(ang * 2.0 + log(r + 0.08) * 4.5 - t * 2.2));
    arms = pow(1.0 - arms, 6.0);
    float dust = tex2D(uImage1, uv * 2.0 + uSeed * 0.11).r;
    float spiral = arms * saturate(dust * 1.4) * saturate(1.0 - r * 1.1);

    // Expanding shock ring.
    float ringR = 0.15 + uProgress * 0.75;
    float ring = saturate(1.0 - abs(r - ringR) * 14.0) * (1.0 - uProgress) * 1.1;

    // Core flash, collapses fast.
    float core = exp(-r * 7.0) * pow(1.0 - uProgress, 2.0) * 1.6;

    float3 col = uColorGlow.rgb * spiral * 0.9 + uColorAccent.rgb * ring + uColorCore.rgb * core;
    col = lerp(col, uColorEdge.rgb, saturate(r * 0.7 - 0.2) * (1.0 - uProgress) * 0.5);

    float alpha = saturate((spiral * 0.9 + ring + core * 0.8)
        * (1.0 - uProgress * 0.85) * uIntensity);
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
