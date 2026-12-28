// CelestialAerus — BlastFirstlight
// ps_3_0. Beacon starburst: warm core + diffraction cross flare + short
// radial rays. Drawn as a single scaled quad.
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
    float t = uTime + uSeed * 0.61;

    // Diffraction cross: thin horizontal/vertical flares + diagonals.
    float cross = exp(-abs(p.x) * 26.0) + exp(-abs(p.y) * 26.0);
    float2 pd = p * float2(0.7071, -0.7071);
    cross += (exp(-abs(pd.x) * 30.0) + exp(-abs(pd.y) * 30.0)) * 0.6;
    cross *= saturate(1.0 - r * 0.9) * (1.0 - uProgress * 0.75);

    // Radial rays: angular hash picks a few bright spokes.
    float spoke = abs(sin(ang * 6.0 + uSeed));
    float rays = pow(1.0 - spoke, 8.0) * saturate(1.0 - r) * (1.0 - uProgress);

    // Warm core + soft bloom.
    float core = exp(-r * 7.0) * (0.6 + 0.4 * pow(1.0 - uProgress, 2.0));
    float bloom = saturate(1.0 - r * 2.4) * (1.0 - uProgress) * 0.5;

    float3 col = uColorCore.rgb * (core * 1.6 + bloom) + uColorAccent.rgb * cross * 1.4 + uColorAccent.rgb * rays * 0.7 + uColorGlow.rgb * bloom * 0.6;

    float alpha = saturate((core + cross * 0.9 + rays * 0.6 + bloom * 0.6)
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
