// CelestialAerus — BlastArk
// ps_3_0. Radiant halo burst: expanding golden ring + orbiting motes +
// warm core. Drawn as a single scaled quad.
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
    p = frac(p * float2(234.34, 435.345) + uSeed * 0.0173);
    p += dot(p, p + 34.23);
    return frac(p.x * p.y);
}

float4 PixelShaderFunction(VertexShaderOutput input) : COLOR0
{
    float4 color = input.Color;
    float2 uv = input.TextureCoordinates;
    float2 p = uv - 0.5;
    float r = length(p) * 2.0;
    float t = uTime;

    // Primary expanding ring, crisp edge.
    float ringR = uProgress * 0.85;
    float ring = saturate(1.0 - abs(r - ringR) * 16.0) * (1.0 - uProgress) * 1.3;

    // Secondary inner ring, delayed.
    float ring2R = max(uProgress * 0.85 - 0.18, 0.0);
    float ring2 = saturate(1.0 - abs(r - ring2R) * 18.0) * saturate(1.0 - uProgress * 1.2) * 0.7;

    // Orbiting motes: hash cells on a polar grid.
    float2 cell = floor(uv * 28.0);
    float h = hash21(cell);
    float orbit = frac(h + t * (0.15 + h * 0.25));
    float2 cp = frac(uv * 28.0) - 0.5;
    float cd = length(cp);
    float mote = step(0.88, h) * step(cd, 0.09) * step(orbit, 0.18) * saturate(1.0 - r);

    // Warm core that flares then settles.
    float core = exp(-r * 6.0) * (0.4 + 0.6 * pow(saturate(1.0 - uProgress), 1.5));
    float halo = saturate(1.0 - r * 2.2) * (1.0 - uProgress) * 0.45;

    float3 col = uColorCore.rgb * core + uColorAccent.rgb * ring + uColorAccent.rgb * ring2 * 0.8 + uColorGlow.rgb * mote * 2.2 + uColorGlow.rgb * halo;

    float alpha = saturate((ring + ring2 * 0.8 + mote * 0.9 + core * 0.7 + halo * 0.5)
        * uIntensity);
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
