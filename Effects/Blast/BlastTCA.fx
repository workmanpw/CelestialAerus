// CelestialAerus — BlastTCA
// ps_3_0. Thrown Celestial Aerus stick blast: violet-gold cosmic fire —
// flame body + dark-violet core + gold ring. Drawn as a single quad.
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
    p = frac(p * float2(234.34, 435.345) + uSeed * 0.0113);
    p += dot(p, p + 34.23);
    return frac(p.x * p.y);
}

float4 PixelShaderFunction(VertexShaderOutput input) : COLOR0
{
    float4 color = input.Color;
    float2 uv = input.TextureCoordinates;
    float2 p = uv - 0.5;
    float r = length(p) * 2.0;
    float ang = atan2(p.y, p.x);
    float t = uTime * 2.2 + uSeed * 0.59;

    // Cosmic flame: noise-eroded body, violet-tinted edges.
    float2 w = uv * 3.2 + float2(t * 0.35, -t * 0.65) + uSeed * 0.23;
    float n = tex2D(uImage1, w).r * 0.6 + tex2D(uImage1, w * 2.2 + 0.41).r * 0.4;
    float body = saturate(1.0 - r * 1.15 + (n - 0.5) * 0.85 - p.y * 0.55 - uProgress * 0.5);
    body = pow(saturate(body), 1.45);

    // Swirling violet accretion arcs inside the flame.
    float swirl = abs(sin(ang * 2.0 + log(r + 0.12) * 5.0 - t * 1.8));
    swirl = pow(1.0 - swirl, 7.0) * saturate(1.0 - r) * (1.0 - uProgress * 0.6) * 0.8;

    // Gold ring at the expanding front.
    float ringR = 0.15 + uProgress * 0.8;
    float ring = saturate(1.0 - abs(r - ringR) * 16.0) * (1.0 - uProgress) * 1.0;

    // Star motes.
    float2 cell = floor(uv * 22.0);
    float h = hash21(cell);
    float mote = step(0.975, h) * saturate(1.0 - r * 1.2)
        * (0.5 + 0.5 * sin(t * 8.0 + h * 40.0));

    float3 col = lerp(uColorEdge.rgb, uColorCore.rgb, saturate(body * 1.35)) + uColorGlow.rgb * swirl + uColorAccent.rgb * ring + uColorAccent.rgb * mote * 1.6 + uColorCore.rgb * exp(-r * 6.0) * (1.0 - uProgress) * 0.9;

    float alpha = saturate((body * 1.1 + swirl * 0.7 + ring * 0.9 + mote * 0.7)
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
