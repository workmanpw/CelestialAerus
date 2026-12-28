// CelestialAerus — BlastLaser
// ps_3_0. Beam-collapse burst: horizontal energy flare + thin vertical
// blade + hot core line + faint ring. Drawn as a single scaled quad.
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
    float t = uTime * 5.0 + uSeed * 0.77;

    // Horizontal flare — the beam's energy dumping outward sideways.
    float flare = exp(-abs(p.y) * 22.0) * exp(-abs(p.x) * 2.4) * (1.0 - uProgress * 0.8);

    // Thin vertical blade remnant.
    float blade = exp(-abs(p.x) * 30.0) * exp(-abs(p.y) * 3.5) * (1.0 - uProgress * 0.6) * 0.7;

    // Hot core line along the beam axis.
    float coreLine = exp(-abs(p.y) * 60.0) * exp(-abs(p.x) * 1.2)
                   * pow(saturate(1.0 - uProgress), 2.5) * 2.0;

    // Faint collapse ring.
    float ringR = uProgress * 0.6;
    float ring = saturate(1.0 - abs(r - ringR) * 18.0) * (1.0 - uProgress) * 0.5;

    // Scorch noise flicker along the flare.
    float n = tex2D(uImage1, float2(uv.x * 2.0 + uSeed * 0.05, uv.y * 6.0 - t * 0.5)).r;
    flare *= 0.6 + 0.4 * n;

    float3 col = uColorEdge.rgb * flare * 1.3 + uColorAccent.rgb * blade * 0.9 + uColorCore.rgb * coreLine + uColorGlow.rgb * ring * 0.6;

    float alpha = saturate((flare * 0.85 + blade * 0.6 + coreLine * 0.9 + ring * 0.4)
        * uIntensity * saturate(1.0 - uProgress * 0.85));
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
