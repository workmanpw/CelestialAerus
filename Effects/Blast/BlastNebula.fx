// CelestialAerus — BlastNebula
// ps_3_0. Gas-shatter burst: angular shard sectors + pink/purple noise
// gas + soft implosion glow. Drawn as a single scaled quad.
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
    p = frac(p * float2(234.34, 435.345) + uSeed * 0.0191);
    p += dot(p, p + 34.23);
    return frac(p.x * p.y);
}

float4 PixelShaderFunction(VertexShaderOutput input) : COLOR0
{
    float4 color = input.Color;
    float2 uv = input.TextureCoordinates;
    float2 p = uv - 0.5;
    float r = length(p) * 2.0;
    float ang = atan2(p.y, p.x) / 6.2831 + 0.5;
    float t = uTime * 0.7 + uSeed * 0.43;

    // Angular shards: 9 sectors, each with its own brightness/radius.
    float sector = floor(ang * 9.0);
    float h = hash21(float2(sector, uSeed));
    float sectorAng = abs(frac(ang * 9.0) - 0.5) * 2.0;
    float shard = step(h * 0.55, 1.0 - sectorAng)           // sector wedge
                * step(0.35 + h * 0.5, r)                  // radial extent
                * saturate(1.0 - r * 0.9);
    shard *= 0.5 + 0.5 * sin(t * 3.0 + h * 20.0);

    // Pink/purple gas noise.
    float2 gn = uv * 2.2 + float2(t * 0.2, -t * 0.15) + uSeed * 0.07;
    float gas = tex2D(uImage1, gn).r * 0.6 + tex2D(uImage1, gn * 2.1 + 0.29).r * 0.4;
    gas = saturate(gas * 1.5 - 0.25) * saturate(1.0 - r * 1.3) * (1.0 - uProgress * 0.5);

    // Hot core.
    float core = exp(-r * 6.5) * pow(1.0 - uProgress, 2.0) * 1.5;

    float3 col = uColorEdge.rgb * gas * 0.8 + uColorAccent.rgb * shard * 1.1 + uColorCore.rgb * core;

    float alpha = saturate((gas * 0.8 + shard * 0.85 + core * 0.8)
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
