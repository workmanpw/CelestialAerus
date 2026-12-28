// CelestialAerus — BlastCelestialAerus
// ps_3_0. Supernova: blinding core flash, thin expanding shell, radial
// streaks, violet afterglow. Drawn as a single scaled quad.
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
    float t = uTime * 2.0 + uSeed * 0.53;

    // Core flash — violent at ignition, gone by ~40%.
    float flash = (1.0 - uProgress) * (1.0 - uProgress) * (1.0 - uProgress);
    float core = exp(-r * 9.0) * flash * 2.2;

    // Expanding thin shell.
    float shellR = 0.1 + uProgress * 0.8;
    float shell = saturate(1.0 - abs(r - shellR) * 22.0) * (1.0 - uProgress) * 1.1;

    // Radial streaks: noise sampled along angle, stretched outward.
    float streakN = tex2D(uImage1, float2(frac(ang / 6.2831 + 0.5) * 3.0 + uSeed * 0.07,
        r * 1.5 - t * 0.8)).r;
    float streaks = streakN * streakN * streakN * saturate(1.0 - r * 1.3) * (1.0 - uProgress * 0.7);

    // Inner fireball body early on.
    float body = saturate(1.0 - r * (1.6 - uProgress * 0.8)) * flash;

    float3 col = uColorCore.rgb * core + uColorEdge.rgb * body * 1.2 + uColorAccent.rgb * streaks * 1.4 + uColorAccent.rgb * shell;

    float alpha = saturate((core * 0.9 + body + streaks * 0.8 + shell * 0.9)
        * uIntensity * saturate(1.0 - uProgress * 0.9));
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
