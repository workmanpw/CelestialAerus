// CelestialAerus — BlastCosmosis
// ps_3_0. Imploding accretion burst: spiral arms winding into a collapsing
// violet core, then rebounding into an outburst ring. Drawn as a quad.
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
    float t = uTime * 1.4 + uSeed * 0.29;

    // Spiral arms winding inward: angle increases as radius shrinks.
    float spiral = abs(sin(ang * 3.0 - log(r + 0.1) * 7.0 + t * 3.0));
    spiral = pow(1.0 - spiral, 5.0);
    float dust = tex2D(uImage1, uv * 2.5 + 0.11).r;
    float arms = spiral * saturate(dust * 1.5 + 0.2) * saturate(1.0 - r * 1.2);

    // Collapse-then-rebound core: brightens until ~60%, then releases.
    float collapse = saturate(1.0 - abs(uProgress - 0.55) * 2.2);
    float core = exp(-r * (6.0 + collapse * 6.0)) * (0.5 + collapse) * 1.8;

    // Outburst ring at the end.
    float ringR = 0.2 + uProgress * 0.7;
    float ring = saturate(1.0 - abs(r - ringR) * 15.0) * smoothstep(0.5, 0.9, uProgress) * 0.9;

    float3 col = uColorAccent.rgb * arms * 0.9 + uColorCore.rgb * core + uColorGlow.rgb * ring + uColorEdge.rgb * saturate(1.0 - r * 1.6) * (1.0 - uProgress) * 0.4;

    float alpha = saturate((arms * 0.9 + core * 0.9 + ring * 0.8)
        * uIntensity * saturate(1.0 - uProgress * 0.8));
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
