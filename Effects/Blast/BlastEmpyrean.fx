// CelestialAerus — BlastEmpyrean
// ps_3_0. Rainbow shard burst: hue-cycling angular shards + white-hot
// core + prismatic ring. Drawn as a single scaled quad.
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

float3 hsv2rgb(float3 c)
{
    float4 K = float4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
    float3 p = abs(frac(c.xxx + K.xyz) * 6.0 - K.www);
    return c.z * lerp(K.xxx, saturate(p - K.xxx), c.y);
}

float4 PixelShaderFunction(VertexShaderOutput input) : COLOR0
{
    float4 color = input.Color;
    float2 uv = input.TextureCoordinates;
    float2 p = uv - 0.5;
    float r = length(p) * 2.0;
    float ang = atan2(p.y, p.x) / 6.2831 + 0.5;
    float t = uTime * 0.8 + uSeed * 0.41;

    // 12 prismatic shards, hue shifts with angle + time + radius.
    float sector = floor(ang * 12.0);
    float sectorAng = abs(frac(ang * 12.0) - 0.5) * 2.0;
    float shardW = 0.35 + 0.3 * sin(sector * 1.7 + uSeed);
    float shard = step(sectorAng, shardW) * step(r, 0.4 + 0.5 * frac(sector * 0.37 + uSeed));
    shard *= saturate(1.0 - uProgress * 0.7);

    float hue = frac(ang + r * 0.8 - t * 0.25 + uSeed * 0.1);
    float3 shardCol = hsv2rgb(float3(hue, 0.85, 1.4));

    // White-hot core.
    float core = exp(-r * 7.0) * (0.5 + 0.5 * pow(1.0 - uProgress, 2.0)) * 1.7;

    // Iridescent ring.
    float ringR = 0.15 + uProgress * 0.75;
    float ring = saturate(1.0 - abs(r - ringR) * 14.0) * (1.0 - uProgress) * 0.8;
    float3 ringCol = hsv2rgb(float3(frac(t * 0.5 + r), 0.8, 1.3));

    float3 col = shardCol * shard * 1.3 + uColorCore.rgb * core + ringCol * ring;

    float alpha = saturate((shard * 0.9 + core * 0.8 + ring * 0.6)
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
