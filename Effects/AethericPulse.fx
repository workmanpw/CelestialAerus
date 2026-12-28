sampler uImage0 : register(s0);
sampler uImage1 : register(s1);
float3 uColor;
float3 uSecondaryColor;
float uOpacity;
float uSaturation;
float uRotation;
float uTime;
float4 uSourceRect;
float2 uWorldPosition;
float uDirection;
float3 uLightSource;
float2 uImageSize0;
float2 uImageSize1;
matrix uWorldViewProjection;
float4 uShaderSpecificData;

float Time;
float PulseIntensity;
float PulseCount;
float4 PulseColor;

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
    float2 coords = input.TextureCoordinates;
    float4 texColor = tex2D(uImage0, coords);

    float2 centered = coords - 0.5;
    float dist = length(centered) * 2.0;
    float edge = saturate(dist);
    float falloff = pow(saturate(1.0 - edge), 2.0);

    float count = clamp(PulseCount, 0.0, 8.0);
    float strength = max(PulseIntensity, 0.0) * saturate(count);

    // Eased wavefront radius, breathing slowly so the rings shimmer
    // instead of marching outward at a dead-constant speed.
    float radius = saturate((1.0 - exp(-Time * 0.25)) * count)
        - sin(dist * 12.0 - Time * 6.0) * 0.04;

    // Crisp ringfront with a thin bright crest and a soft trough behind it.
    float band = frac(radius * 2.0 - dist);
    float ringF = abs(band * 2.0 - 1.0);
    float wave = pow(saturate(1.0 - ringF), 2.0);
    float shock = exp(-pow((dist - radius) / 0.18, 2.0));
    float energy = (wave + shock * 0.7) * falloff * strength;

    float4 finalColor;
    finalColor.rgb = texColor.rgb + PulseColor.rgb * energy;
    // Imprinted crest on alpha too, so the pulse survives additive draws.
    finalColor.a = max(texColor.a, energy * 0.5) * (1.0 - edge * edge);

    return finalColor * color;
}

technique Technique1
{
    pass CelestialPass
    {
        VertexShader = compile vs_2_0 VertexShaderFunction();
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
