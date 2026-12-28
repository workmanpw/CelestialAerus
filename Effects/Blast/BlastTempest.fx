// CelestialAerus — BlastTempest
// ps_3_0. Storm burst: jagged lightning arcs + electric ring + cool core.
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

float4 PixelShaderFunction(VertexShaderOutput input) : COLOR0
{
    float4 color = input.Color;
    float2 uv = input.TextureCoordinates;
    float2 p = uv - 0.5;
    float r = length(p) * 2.0;
    float ang = atan2(p.y, p.x);
    float t = uTime * 6.0 + uSeed * 0.91;

    // Ridged noise → lightning filaments.
    float2 ln = float2(frac(ang / 6.2831 * 14.0 + uSeed * 0.03), r * 2.0 - t * 0.35);
    float n = tex2D(uImage1, ln).r;
    float ridge = 1.0 - abs(n * 2.0 - 1.0);
    float bolt = pow(ridge, 24.0) * saturate(1.0 - r * 1.2) * (1.0 - uProgress * 0.6);

    // Second finer bolt layer, different seed offset.
    float n2 = tex2D(uImage1, ln * 2.7 + float2(0.31, 0.17)).r;
    float ridge2 = 1.0 - abs(n2 * 2.0 - 1.0);
    float bolt2 = pow(ridge2, 32.0) * saturate(1.0 - r) * (1.0 - uProgress * 0.5) * 0.8;

    // Expanding electric ring.
    float ringR = uProgress * 0.8;
    float ring = saturate(1.0 - abs(r - ringR) * 12.0) * (1.0 - uProgress) * 0.9;

    // Storm core.
    float core = exp(-r * 8.0) * pow(saturate(1.0 - uProgress), 2.5) * 1.8;
    float haze = saturate(1.0 - r * 2.0) * (1.0 - uProgress) * 0.4;

    float3 col = uColorAccent.rgb * (bolt * 2.0 + bolt2 * 1.6) + uColorGlow.rgb * ring + uColorCore.rgb * core + uColorEdge.rgb * haze;

    float alpha = saturate((bolt * 0.9 + bolt2 * 0.8 + ring * 0.7 + core * 0.7 + haze * 0.5)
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
