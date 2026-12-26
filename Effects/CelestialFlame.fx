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
float FlameIntensity;
float FlameDistortion;
float4 FlameCoreColor;
float4 FlameEdgeColor;
float FlameSpeed;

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
    float4 texColor = tex2D(uImage0, input.TextureCoordinates);
    float t = Time * FlameSpeed;
    float u = saturate(input.TextureCoordinates.y);
    float v = input.TextureCoordinates.x;
    float reach = saturate(1.0 - u);

    // Flame roar: one sine warped by a second, out-of-phase sine. The
    // warp scales into the tongue's phase, so tongues split and lick
    // without a per-pixel time term of their own.
    float warp = sin(v * 15.0 + t);
    float tongue = sin(v * 10.0 + u * 4.0 + warp * FlameDistortion + t * 0.5);

    // A tip narrower than the base, pushed sideways by the tongue, then
    // squeezed by a slow asymmetric term so the edges never mirror.
    float x = clamp((v - 0.5) * 2.0, -1.0, 1.0) * (1.0 - reach * 0.6)
        + tongue * FlameDistortion * 0.12;
    float body = (1.0 - x * x) * reach;
    body *= 1.0 - reach * 0.18 * (1.0 + warp);

    float4 flameColor = lerp(FlameEdgeColor, FlameCoreColor, saturate(body));
    flameColor = lerp(flameColor, float4(1.0, 1.0, 0.96, 1.0), body * body * 0.6);
    flameColor.rgb *= max(FlameIntensity, 0.0);

    // Replace the sprite where the flame is solid; the rest passes through
    // untouched (same alpha behaviour as before).
    float4 finalColor = lerp(texColor, flameColor, saturate(body));
    finalColor.rgb += flameColor.rgb * 0.1 * (body + 1.0);

    return finalColor * input.Color;
}

technique Technique1
{
    pass CelestialPass
    {
        VertexShader = compile vs_2_0 VertexShaderFunction();
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
